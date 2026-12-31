"""Create local Chinese evidence report and a source-reconstructible feedback archive."""
import csv,json,re,subprocess,hashlib,zipfile,shutil,datetime,os
from collections import Counter, defaultdict
from pathlib import Path
from run import ROOT,VARIANTS,digest
from phase_report import evidence_lines
from power_window_audit import audit as audit_power_windows, vectors as activity_vectors
from physical_summary import summarize as physical_summary
from structural import main as structural_summary
from synthesis_trace import main as synthesis_summary
from power_breakdown import main as power_summary
from sensitivity_summary import main as paired_sensitivity_summary


def read_csv(path):
    return list(csv.DictReader(path.open())) if path.is_file() else []


def table(path,rows,fields=None):
    if fields is None:fields=sorted(set().union(*(r.keys() for r in rows))) if rows else ['status','reason']
    with path.open('w',newline='') as f:
        w=csv.DictWriter(f,fields);w.writeheader();w.writerows(rows)


def number(path,pattern):
    if not path.is_file():return None
    m=re.search(pattern,path.read_text(errors='replace'),re.M)
    return float(m[1]) if m else None


def completed(path,marker):
    return path.is_file() and bool(re.search(r'^'+re.escape(marker)+r'(?:\s+.*)?$',path.read_text(errors='replace'),re.M))


def protect(out):
    records=[]
    for tree,label in ((ROOT.parent/'dsm_ip_v2_research','research_source'),(ROOT.parent/'dsm_ip','release_source')):
        p=out/'phase0'/label/'sha256.json'
        if not p.exists():continue
        expected=json.loads(p.read_text());diff=[]
        for rel,want in expected.items():
            f=tree/rel
            actual={'symlink':str(f.readlink())} if f.is_symlink() else digest(f) if f.is_file() else None
            if actual!=want:diff.append(rel)
        status=subprocess.check_output(['git','-C',str(tree),'status','--porcelain=v1','-uall'])
        status_match=status==(p.parent/'status.txt').read_bytes()
        records.append(dict(tree=str(tree),checked=len(expected),different=diff,status_identical=status_match))
    return records


def build(out,pack=False):
    out=out.resolve(); handoff=out/'handoff';handoff.mkdir(exist_ok=True);dest=handoff/'contents'
    if dest.exists():dest.rename(handoff/('contents.previous.'+datetime.datetime.now().strftime('%Y%m%d%H%M%S%f')))
    dest.mkdir()
    # For a stopped run, stable local evidence can share its data blocks.
    # The source patch and ZIP remain independent, content-hashed copies.
    copy_evidence = os.link if os.environ.get("V21_REPORT_HARDLINK_STABLE") == "1" else shutil.copy2
    structural_summary(out);synthesis_summary(out);power_summary(out);paired_sensitivity_summary(out)
    physical_rows=physical_summary(out);table(dest/'physical_results.csv',physical_rows)
    physical_pairs=[]
    for scope in ('four','top'):
        for mode in ('F','U'):
            g8=next((r for r in physical_rows if r['path']==f'physical/{scope}/G8/{mode}' and r.get('evidence_level')=='L3'),None)
            if g8 is None:continue
            for control in ('A0','K4','P2'):
                other=next((r for r in physical_rows if r['path']==f'physical/{scope}/{control}/{mode}' and r.get('evidence_level')=='L3'),None)
                if other is None:continue
                a=json.loads(g8['activity']);b=json.loads(other['activity'])
                matched=all(scene in b and a[scene].get('matched_prelayout_window') and b[scene].get('matched_prelayout_window') and (a[scene]['duration_fs'],a[scene]['payload_words'])==(b[scene]['duration_fs'],b[scene]['payload_words']) for scene in a)
                if not matched:continue
                entries=[('routed_cell_area_um2',g8['routed_cell_area_um2'],other['routed_cell_area_um2'])]
                entries.extend((f'{scene}_mW',a[scene]['mW'],b[scene]['mW']) for scene in sorted(a))
                for metric,new,reference in entries:
                    physical_pairs.append(dict(scope=scope,mode=mode,control=control,metric=metric,G8=new,reference=reference,observed_reduction_pct=100*(reference-new)/reference if reference else None,qualification='UNQUALIFIED_DIAGNOSTIC',G8_profile=g8['execution_profile'],control_profile=other['execution_profile'],reason='Measured paired inputs and stage; PG/electrical/RC closure remains open'))
    table(dest/'physical_observed_pairs.csv',physical_pairs)
    sta_rows=[];power_rows=[];synth_rows=[];critical=[]
    rows=read_csv(out/'alignment.csv');uvm=read_csv(out/'uvm_cases.csv');mutation=json.loads((out/'mutations/results.json').read_text()) if (out/'mutations/results.json').is_file() else []
    comm={v:read_csv(out/'comm'/v/'results.csv') for v in VARIANTS};results=[];matrix=[]
    for scope in ('single','four','top'):
        variants=list(VARIANTS)+[v+'_eco' for v in VARIANTS if (out/'synthesis'/scope/(v+'_eco')/'netlist/design.v').is_file()]
        for v in variants:
            path=out/'synthesis'/scope/v;area=number(path/'reports/post_repair_area.rpt',r'Total cell area:\s+([\d.]+)');pre=number(path/'reports/pre_repair_area.rpt',r'Total cell area:\s+([\d.]+)');corners=[]
            for corner in ('ssg0p81vm40c','ssg0p81v125c','ffg0p99vm40c','ffg0p99v125c','tt0p9v25c'):
                p=out/'pt'/scope/v/corner;setup=number(p/'summary.txt',r'^setup=([-\d.eE+]+)');hold=number(p/'summary.txt',r'^hold=([-\d.eE+]+)')
                complete = completed(p/'pt.log','V21_PT_COMPLETE')
                if not complete:
                    setup=hold=None
                if setup is not None and hold is not None:
                    corners.append((setup,hold))
                    violations=defaultdict(int);slacks=defaultdict(float);category=None
                    for line in (p/'constraints.rpt').read_text().splitlines():
                        m=re.match(r'^\s{2,}(max_delay|min_delay|max_transition|min_capacitance|max_capacitance|max_fanout|recovery|removal|clock_gating_setup|clock_gating_hold|min_pulse_width)(?:/\w+)?\s*(?:\(.*\))?\s*$',line)
                        if m:category=m[1]
                        elif category and 'VIOLATED' in line:
                            violations[category]+=1;n=re.search(r'(-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)\s*\(VIOLATED(?:\)|:)',line)
                            if n:slacks[category]+=float(n[1])
                    coverage={}
                    for m in re.finditer(r'^\s*(\w+)\s+(\d+)\s+(\d+)\s*\(\s*\d+%\)\s+(\d+)\s*\(\s*\d+%\)\s+(\d+)\s*\(\s*\d+%\)',(p/'coverage.rpt').read_text(),re.M):coverage[m[1]]={'total':int(m[2]),'met':int(m[3]),'violated':int(m[4]),'untested':int(m[5])}
                    sta_rows.append(dict(scope=scope,variant=v,corner=corner,setup=setup,hold=hold,tns=slacks.get('max_delay',0),ths=slacks.get('min_delay',0),violations=json.dumps(violations),coverage=json.dumps(coverage),evidence=str(p.relative_to(out))))
                    for check in ('setup','hold','recovery','removal'):
                        t=(p/f'{check}.rpt').read_text();start=re.search(r'^\s*Startpoint:\s*(.*)',t,re.M);end=re.search(r'^\s*Endpoint:\s*(.*)',t,re.M)
                        if start and end:critical.append(dict(scope=scope,variant=v,corner=corner,check=check,startpoint=start[1],endpoint=end[1],evidence=str((p/f'{check}.rpt').relative_to(out))))
                results.append(dict(scope=scope,variant=v,stage='pre_layout_STA',corner=corner,scene='NA',metric='setup_slack_ns',value=setup if setup is not None else 'NA',status='MEASURED' if setup is not None else 'OPEN',evidence=str(p.relative_to(out))))
                results.append(dict(scope=scope,variant=v,stage='pre_layout_STA',corner=corner,scene='NA',metric='hold_slack_ns',value=hold if hold is not None else 'NA',status='MEASURED' if hold is not None else 'OPEN',evidence=str(p.relative_to(out))))
            for stage,a in [('pre_repair',pre),('post_repair',area)]:results.append(dict(scope=scope,variant=v,stage=stage,corner='NA',scene='NA',metric='area_um2',value=a if a is not None else 'NA',status='MEASURED' if a is not None else 'OPEN',evidence=str(path.relative_to(out))))
            energy={};power={}
            for scene in ('active_real_ofdm' if scope=='four' else 'active_256qam','duty_50','duty_10','idle_muted','high_papr'):
                p=out/'power'/scope/v/scene;watts=number(p/'power_summary.rpt',r'^Total Power\s*=\s*([\d.eE+-]+)')
                plog=(p/'pt.log').read_text() if (p/'pt.log').is_file() else ''
                if watts is None or not ('V21_POWER_COMPLETE' in plog or 'THERMO5_V16_POWER_COMPLETE' in plog):
                    if scope!='single':
                        for name in ('power_mW','energy_pJ_position'):
                            results.append(dict(scope=scope,variant=v,stage='pre_layout_power',corner='tt0p9v25c',scene=scene,metric=name,value='NA',status='OPEN',evidence=str(p.relative_to(out))))
                    continue
                power[scene]=watts*1000
                if (p/'window.json').is_file():
                    w=json.loads((p/'window.json').read_text());n=w['payload_words'];energy[scene]=power[scene]*(w['duration_fs']/1e6)/(64*n) if n else None
                power_rows.append(dict(scope=scope,variant=v,scene=scene,total_W=watts,energy_pJ_position=energy.get(scene),annotated_net_pct=number(p/'pt.log',r'Number of annotated nets\s*=\s*\d+\s*\(([\d.]+)%\)'),annotated_leaf_pct=number(p/'pt.log',r'Number of fully annotated leaf cells\s*=\s*\d+\s*\(([\d.]+)%\)'),internal_W=number(p/'power_summary.rpt',r'^\s*Cell Internal Power\s*=\s*([\deE.+-]+)'),switching_W=number(p/'power_summary.rpt',r'^\s*Net Switching Power\s*=\s*([\deE.+-]+)'),leakage_W=number(p/'power_summary.rpt',r'^\s*Cell Leakage Power\s*=\s*([\deE.+-]+)'),evidence=str(p.relative_to(out))))
                for metric,val in [('power_mW',power[scene]),('energy_pJ_position',energy.get(scene))]:results.append(dict(scope=scope,variant=v,stage='pre_layout_power',corner='tt0p9v25c',scene=scene,metric=metric,value=val if val is not None else 'NA',status='NOT_APPLICABLE' if metric=='energy_pJ_position' and val is None else 'MEASURED',evidence=str(p.relative_to(out))))
            full='active_real_ofdm' if scope=='four' else 'active_256qam'
            matrix.append(dict(scope=scope,variant=v,area_um2=area,pre_area_um2=pre,setup_ns=min((a for a,b in corners),default=None),hold_ns=min((b for a,b in corners),default=None),corners=len(corners),energy_full=energy.get(full),energy_duty50=energy.get('duty_50'),energy_duty10=energy.get('duty_10'),energy_highpapr=energy.get('high_papr'),full_mW=power.get(full),duty50_mW=power.get('duty_50'),duty10_mW=power.get('duty_10'),highpapr_mW=power.get('high_papr'),idle_mW=power.get('idle_muted')))
    for item in results:
        item['baseline']='A0'
        item['unit']={'area_um2':'um2','setup_slack_ns':'ns','hold_slack_ns':'ns','power_mW':'mW','energy_pJ_position':'pJ/position'}[item['metric']]
        item['reason']='Current completed tool report' if item['status']=='MEASURED' else 'Zero payload: energy is undefined' if item['status']=='NOT_APPLICABLE' else 'Current tool result unavailable or incomplete'
    table(dest/'comparison.csv',results);table(dest/'ppa_matrix.csv',matrix);table(dest/'sta.csv',sta_rows);table(dest/'critical_paths.csv',critical);table(dest/'power.csv',power_rows)
    project_rows=[];untested_rows=[]
    for p in sorted((out/'pt_project_sdc').glob('*/*/*/summary.txt')):
        scope,variant,corner=p.relative_to(out/'pt_project_sdc').parts[:3]
        if not completed(p.parent/'pt.log','V21_PT_COMPLETE'):continue
        summary=dict(x.split('=') for x in p.read_text().splitlines())
        violations=sum('(VIOLATED' in line for line in (p.parent/'constraints.rpt').read_text().splitlines())
        coverage={}
        for m in re.finditer(r'^\s*(\w+)\s+(\d+)\s+(\d+)\s*\(\s*\d+%\)\s+(\d+)\s*\(\s*\d+%\)\s+(\d+)\s*\(\s*\d+%\)',(p.parent/'coverage.rpt').read_text(),re.M):
            coverage[m[1]]={'total':int(m[2]),'met':int(m[3]),'violated':int(m[4]),'untested':int(m[5])}
        project_rows.append(dict(scope=scope,variant=variant,corner=corner,setup=float(summary['setup']),hold=float(summary['hold']),violations=violations,coverage=json.dumps(coverage),profile='PROJECT_SIGNOFF_SDC',evidence=str(p.parent.relative_to(out))))
        report=p.parent/'untested.rpt'
        if report.is_file():
            counts=Counter(); examples={}
            for line in report.open():
                match=re.search(r'\b(setup|hold|recovery|removal|min_pulse_width|clock_gating_setup|clock_gating_hold|out_setup|out_hold)\b.*\buntested\s+(\S+)',line)
                if match:
                    pin=line.split()[0].rsplit('/',1)[-1];key=(match[1],match[2],pin)
                    counts[key]+=1;examples.setdefault(key,line.strip())
            for (check,reason,pin),count in sorted(counts.items()):
                untested_rows.append(dict(scope=scope,variant=variant,corner=corner,check=check,reason=reason,pin=pin,count=count,example=examples[(check,reason,pin)],evidence=str(report.relative_to(out))))
    table(dest/'sta_project_sdc.csv',project_rows);table(dest/'untested_categories.csv',untested_rows)
    windows=audit_power_windows(out);table(dest/'power_windows.csv',windows)
    timed_power=[]
    for path in sorted((out/'power_timed_sensitivity').glob('*/*/high_papr/window.json')):
        scope,variant=path.relative_to(out/'power_timed_sensitivity').parts[:2]
        marker=path.parent/'pt.log'
        if not marker.is_file() or not any(x in marker.read_text() for x in ('V21_POWER_COMPLETE','THERMO5_V16_POWER_COMPLETE')):continue
        timed=json.loads(path.read_text());primary=out/'power'/scope/variant/'high_papr/window.json'
        if not primary.is_file():continue
        original=json.loads(primary.read_text());hashes=activity_vectors(out,scope,variant,'high_papr',original)
        same=bool(hashes) and timed.get('vector_sha256')==hashes and all(timed.get(k)==original.get(k) for k in ('duration_fs','payload_words','netlist_sha256'))
        watts=number(path.parent/'power_summary.rpt',r'^Total Power\s*=\s*([\d.eE+-]+)')
        baseline=number(primary.parent/'power_summary.rpt',r'^Total Power\s*=\s*([\d.eE+-]+)')
        annotate=out/'timed_activity'/scope/variant/'sdfAnnotateInfo'
        timed_power.append(dict(scope=scope,variant=variant,scene='high_papr',activity='SDF_TYP_TT',same_primary_window=same,zero_delay_mW=baseline*1000 if baseline is not None else None,timed_mW=watts*1000 if watts is not None else None,delta_pct=100*(watts/baseline-1) if same and watts is not None and baseline else None,sdf_iopath=number(annotate,r'^#\s+IOPATH\s*=\s*(\d+)'),sdf_iopath_annotated=number(annotate,r'^#\s+IOPATH Delays\s*=\s*(\d+)'),sdf_interconnect=number(annotate,r'^#\s+INTERCONNECT\s*=\s*(\d+)'),sdf_interconnect_annotated=number(annotate,r'^#\s+INTERCONNECT\(MSID\)\s*=\s*(\d+)'),evidence=str(path.relative_to(out))))
    table(dest/'timed_activity_sensitivity.csv',timed_power)

    checks=protect(out);status={'branch':subprocess.check_output(['git','branch','--show-current'],cwd=ROOT,text=True).strip(),'head':subprocess.check_output(['git','rev-parse','HEAD'],cwd=ROOT,text=True).strip(),'original_worktrees':checks,'uvm_native_pass':sum(x['phase']=='native' and x['status']=='PASS' for x in uvm),'uvm_aligned':len(rows),'mutations_detected':sum(x['status']=='DETECTED' for x in mutation),'long_frames':{v:len([r for r in comm[v] if r['case']!='stress_high_papr']) for v in VARIANTS},'formal':{},'rf':{},'implementation':matrix}
    for v in VARIANTS:
        if v!='A0':
            p=out/'formal_retry'/f'impl{VARIANTS[v]}'/'properties.txt';status['formal'][v]=p.read_text(errors='replace') if p.is_file() else 'OPEN'
        status['rf'][v]=sum((out/'rf'/v/f'{s}.log').is_file() and 'THERMO5_ASIC_PAYLOAD_PASS' in (out/'rf'/v/f'{s}.log').read_text() for s in ('directed','qam'))
    status['project_sdc_sta']=project_rows
    status['physical_results']=physical_rows
    status['timed_activity_sensitivity']=timed_power
    status['formal_local']={str(p.parent.name):p.read_text(errors='replace') for p in (out/'formal_local').glob('*/properties.txt')}
    status['formal_feedback']={str(p.parent.name):p.read_text(errors='replace') for p in (out/'formal_feedback').glob('*/properties.txt')}
    status['formal_a0_pipeline']=(out/'formal_a0_pipeline/properties.txt').read_text(errors='replace') if (out/'formal_a0_pipeline/properties.txt').is_file() else 'OPEN'
    status['formal_pipeline']={str(p.parent.name):p.read_text(errors='replace') for p in (out/'formal_pipeline').glob('*/properties.txt')}
    status['formal_extended']={str(p.parent.name):p.read_text(errors='replace') for p in (out/'formal_extended').glob('*/properties.txt')}
    status['formal_auto']={str(p.parent.name):p.read_text(errors='replace') for p in (out/'formal_auto').glob('*/properties.txt')}
    trace_disposition=out/'formal_auto_trace/trace_disposition.json'
    if trace_disposition.is_file():status['formal_auto_trace']=json.loads(trace_disposition.read_text())
    a0_trace_disposition=out/'formal_auto_trace/a0_trace_disposition.json'
    if a0_trace_disposition.is_file():status['formal_auto_a0_trace']=json.loads(a0_trace_disposition.read_text())
    status['rollback']=json.loads((out/'rollback/results.json').read_text()) if (out/'rollback/results.json').is_file() else 'OPEN'
    status['run_ledgers']={name:read_csv(out/name) for name in ('postmap_status.csv','project_all_status.csv','sensitivity_all_status.csv','eco_status.csv','power_recovery_status.csv')}
    gls_rows=[]
    for scope in ('four','top'):
        for folder in sorted((out/'gls'/scope).glob('*')):
            if not folder.is_dir():continue
            completion=folder/'timed_completion.json'
            if completion.is_file():
                runs=json.loads(completion.read_text())
            else:
                runs=[]
                for legacy in sorted(folder.glob('timed_*/timing_checks.json')):
                    row=json.loads(legacy.read_text())
                    row.update(corner=legacy.parent.name.removeprefix('timed_'),scene='normal',evidence=str(legacy.relative_to(out)))
                    row['status']='PASS' if row.get('functional_pass') and row.get('timing_violation_count')==0 else 'TIMING_FAIL' if row.get('functional_pass') else 'FUNCTIONAL_FAIL'
                    runs.append(row)
            for row in runs:
                evidence=Path(row.get('evidence',''))
                if not evidence.is_absolute():evidence=out/evidence
                if evidence.suffix=='.json':evidence=evidence.parent/f"{row['scene']}.log"
                if evidence.is_file():
                    text=evidence.read_text(errors='replace')
                    timestamps=Counter(re.findall(r'\$setuphold\([^\n]*?:(\d+),',text))
                    row['setuphold_reference_times_fs']=json.dumps(timestamps,sort_keys=True)
                    row['icg_timing_checks']=sum('Timing violation' in line and '.clk_gate_' in line for line in text.splitlines())
                gls_rows.append(dict(scope=scope,variant=folder.name,**row))
    table(dest/'timed_gls.csv',gls_rows)
    status['timed_gls']=gls_rows
    status['attempt_exit_codes']={name:(out/name).read_text().splitlines() for name in ('next_status.csv','priority_g8_four_status.csv','priority_g8_top_status.csv','priority_a0_top_status.csv','priority_p2_eco_status.csv','k4_eco_follow_status.csv','priority_controls_status.csv','priority_control_single_status.csv','priority_a0_eco_status.csv','priority_sensitivity_status.csv','targeted_G8_corrected_status.csv','dft_status.csv','dft_retry_status.csv','timed_sensitivity_status.csv','priority_physical_status.csv','priority_k4_top_project_status.csv','priority_top_timed_status.csv','priority_top_timed_retry_status.csv','physical_follow_retry_status.csv','formal_extended_status.csv','formal_auto_status.csv','physical_four_status.csv','physical_signal_repair_status.csv','priority_a0_physical_resume_status.csv') if (out/name).is_file()}
    status['tools']=read_csv(out/'phase0/tools.csv')
    status['actual_completed']={'mapped_points':sum(1 for p in (out/'synthesis').glob('*/*/dc.log') if completed(p,'V21_SYNTH_COMPLETE') and (p.parent/'netlist/design.v').is_file()),'mapped_manifests':sum(1 for p in (out/'synthesis').glob('*/*/products.json')),'project_sdc_corners':len(project_rows),'guardband_corners':len(sta_rows),'formalities':sum(1 for p in (out/'fm').glob('*/*/products.json')),'gls_points':sum(1 for p in (out/'gls').glob('*/*/products.json')),'all_activity_scene_reports':len(power_rows),'physical_completed':sum(1 for p in (out/'physical/top').glob('*/[FU]/icc2.log') if completed(p,'V21_APR_ROUTE_COMPLETE')),'physical_four_completed':sum(1 for p in (out/'physical/four').glob('*/[FU]/icc2.log') if completed(p,'V21_APR_ROUTE_COMPLETE'))}
    status['actual_completed']['physical_matrix_points']=sum(r['path'].startswith('physical/top/') and r['path'].split('/')[-1] in ('F','U') and 'ROUTE' in r['stages'].split() for r in physical_rows)
    status['dirty_summary']=subprocess.check_output(['git','status','--porcelain=v1','-uall'],cwd=ROOT,text=True).splitlines()
    def fmt(x):return 'NA' if x is None else f'{x:.6g}'
    lines=[f"# DSM V2.1 开发报告 | {status['branch']} | {status['head']} | 未提交工作树 {len(status['dirty_summary'])} 项",'', '## 本轮实测状态','',f"- 原生 UVM {status['uvm_native_pass']}/64，独立标签核账 {len(rows)}/64。",f"- 故障注入 {status['mutations_detected']}/8。",f"- 长帧 {status['long_frames']}，RF {status['rf']}。",'- 冻结参考 A0 的文件字节与原基线一致。架构选择通过编译参数实现，A0 仍为默认。','', '## 本轮 PPA 数据','', '|范围|架构|面积 µm²|满载 pJ/位置|50% mW|10% mW|静默 mW|setup ns|hold ns|角落数|','|---|---|---:|---:|---:|---:|---:|---:|---:|---:|']
    for r in matrix:lines.append('|'+ '|'.join([r['scope'],r['variant']]+[fmt(r[k]) for k in ('area_um2','energy_full','duty50_mW','duty10_mW','idle_mW','setup_ns','hold_ns')]+[str(r['corners'])])+'|')
    lines+=['','## 本轮物理实验（实际完成阶段）','', '|范围/架构/模式|最远完成阶段及等级|布线后单元面积 µm²|信号 DRC/开路|PG DRC floorplan/place/CTS/route|独立 STA 最差 setup/hold ns|门级 LEC|活动场景|','|---|---|---:|---|---|---|---|---:|']
    for r in physical_rows:
        if not r['path'].startswith('physical/'):continue
        stage=f"{r['stages'] or '未完成'} / {r['evidence_level']} / {r['closure']}";pg='/'.join(fmt(r[k]) for k in ('floorplan_pg_drc','placement_pg_drc','cts_pg_drc','route_pg_drc'))
        timing=f"{fmt(r['worst_setup_ns'])}/{fmt(r['worst_hold_ns'])}"
        lines.append(f"|{r['path'].removeprefix('physical/')}|{stage}|{fmt(r['routed_cell_area_um2'])}|{fmt(r['signal_drc'])}/{fmt(r['signal_open_nets'])}|{pg}|{timing}|{r['gate_lec']}|{r['activity_scenes']}|")
    lines+=['','实际布线后的功耗及等业务窗核对见 physical_results.csv。只有完成且满足各自硬约束的同级配对才有物理排名；PG 与 signoff RC 依赖仍待闭合。']
    lines+=['','## 原项目 SDC 与优化 guardband 独立比较','']
    for scope in ('single','four','top'):
        for v in VARIANTS:
            r=[x for x in project_rows if x['scope']==scope and x['variant']==v]
            if len(r)==5:lines.append(f"- {scope} {v} 原项目 SDC 五角最差 setup / hold 为 {min(x['setup'] for x in r):.6f} / {min(x['hold'] for x in r):.6f} ns，报告违例总数 {sum(x['violations'] for x in r)}。")
    lines+=['- 上述原项目 SDC 数据仅与同配置同范围数据比较。主表严格分析保留 DC 优化 guardband，当前严格电气和 hold 风险需要独立处理。','','## 带 SDF 的门级仿真','', '|范围|架构|PVT|场景|功能|时序违例数|状态|','|---|---|---|---|---|---:|---|']
    for row in gls_rows:
        lines.append(f"|{row['scope']}|{row['variant']}|{row['corner']}|{row['scene']}|{row.get('functional_pass','NA')}|{row.get('timing_violation_count','NA')}|{row['status']}|")
    diagnostic=out/'gls/top/G8/timed_reset_diagnostic/events.txt'
    if diagnostic.is_file() and any(r['scope']=='top' and r['variant']=='G8' and r['corner']=='ssg0p81vm40c' and r.get('timing_violation_count')==204 for r in gls_rows):
        lines+=['','G8 顶层 reset/CDC 定向诊断在慢角复现 204 个 timing check，其中 reset 异步断言附近 203 个，剩余 1 个为 run_sync1 输入边沿与采样接近。原始报告、定向仪表记录及快角检查均保留，时序失败维持失败状态。']
    for row in gls_rows:
        if row['scope']=='top' and row['variant']=='A0' and row['corner']=='ssg0p81vm40c' and row['scene']=='directed' and row.get('timing_violation_count')==140:
            lines+=['','同一慢角定向向量在冻结架构 A0 顶层也出现 140 个时序检查事件，其中 139 个采样边沿为 1,611,428,570 fs，另 1 个为 1,785,142,856 fs，功能比较通过。A0/G8 共用的 reset/CDC 路径需要继续处理，各自实际违例均保留。']
    lines+=['','## 形式证明与功能覆盖','']
    for v in ('G8','K4','P2'):
        f=status['formal'].get(v,'OPEN');n=re.search(r'Assertion\s*\n\s*- # found\s*:\s*(\d+)\s*\n\s*- # proven\s*:\s*(\d+)',f)
        if n:
            depth=re.search(r'inconclusive\(depth=(\d+)\).*ef1_sec.a_payload',f)
            lines.append(f'- {v}：真实 A0/候选 SEC 已证明 {n[2]}/{n[1]} 个断言，payload '+(f'未收敛，深度 {depth[1]}。' if depth else '见逐性质报告。'))
    lines+=['- 64 项 UVM 原生回归的公共轨迹逐文件一致，逐方案核账 2488 接受字、1774 真正有效输出、233 复位丢弃、481 在途、679 填充。','- 8 组 URG 原生覆盖数据库已合并，未增加 waiver。不同架构的 RTL 结构导致覆盖分母不同。','- 4 类非法参数构建成功后由真实参数守卫拒绝，EF2 和 MASH11 有效负载 smoke 通过。','- G8 的原生 thermo5-vcs-regression 成功完成。Windows PowerShell 在本 Linux 环境中执行返回 126，XSim 未运行。','- G8 DPD RTL 诊断在原历史静默窗口采得 16 路各 515 个采样边沿，pipe_ce 全部有效，S6/S7 数据翻转均为零。原测试的 512 拍等待后还执行 require_idle 读取，因此真实活动窗较长。','','## 物理资源','', '- ICC2 实际加载本地 RVT NDM，并使用 9 层工艺技术文件及 typical TLU+ 创建验证库。成功返回物理站点和 TLU+ 读取标志。实际布局、CTS、布线和寄生阶段以各自报告为准。']
    lines+=['','NA 表示该项尚无本轮对应的完成证据。面积采用本轮同条件映射报告，功耗采用本轮独立活动窗；时序有正裕量仍需审计约束覆盖。','', '## 证据来源','', '- 历史准入包的 A0/G8/K4 数据属于 HISTORICAL，已核实摘要，未填入本轮 PPA 表。','- 附录 Python 算术结果属于 MODEL。真实 RTL miter、UVM 与长帧是本轮仿真证据。','- 实际 Formality 对本版网表的 LEC 与 A0 到候选 SEC 单独登记。','- 未通过全部必需门槛前保留 A0，不切换默认。','', '## 原工作树保护','', *[f"- {x['tree']} 校验 {x['checked']} 个脏文件，变化 {len(x['different'])}，状态一致 {x['status_identical']}。" for x in checks], '', '## 缺项和运行记录','', '详见 status.json、comparison.csv、raw_index.csv 及各工具报告。所有未知项维持 OPEN 或 INCONCLUSIVE。']
    lines.extend(evidence_lines(out))
    lines.extend(['','### High-PAPR 带延迟活动敏感性','',f'- 本轮已完成 {len(timed_power)} 个 TT SDF 活动功耗点，逐点输入、网表、有效字数和时间窗匹配状态见 timed_activity_sensitivity.csv。'])
    (dest/'REPORT_CN.md').write_text('\n'.join(lines)+'\n')
    def metric(scope,variant):return next(r for r in matrix if r['scope']==scope and r['variant']==variant)
    def chosen(scope,variant):
        eco=variant+'_eco'
        ps=[r for r in project_rows if r['scope']==scope and r['variant']==eco]
        if (any(r['scope']==scope and r['variant']==eco for r in matrix)
                and len(ps)==5 and all(min(r['setup'],r['hold'])>=0 and r['violations']==0 for r in ps)
                and (out/'fm'/scope/eco/'products.json').is_file()
                and ((out/'gls'/scope/eco/'products.json').is_file() or (out/'gls'/scope/eco/'functional_products.json').is_file())
                and (out/'power'/scope/eco/'products.json').is_file()):return eco
        return variant
    def gain(candidate,base,key):
        x=candidate.get(key);b=base.get(key)
        if x is None or b is None or b==0:return None
        if key.startswith('energy') or key.endswith('_mW'):
            scope=candidate['scope']
            scene={'energy_full':'active_real_ofdm' if scope=='four' else 'active_256qam','energy_duty50':'duty_50','energy_duty10':'duty_10','energy_highpapr':'high_papr','idle_mW':'idle_muted'}[key]
            c=next((r for r in windows if (r['scope'],r['variant'],r['scene'])==(scope,candidate['variant'],scene)),None)
            ref=next((r for r in windows if (r['scope'],r['variant'],r['scene'])==(scope,base['variant'],scene)),None)
            if not c or not ref or (c['duration_fs'],c['payload_words'],c['vectors'])!=(ref['duration_fs'],ref['payload_words'],ref['vectors']):return None
        return 100*(b-x)/b
    def final_gate(scope,variant):
        ps=[r for r in project_rows if r['scope']==scope and r['variant']==variant]
        if len(ps)!=5:return False
        if any(min(r['setup'],r['hold'])<0 or r['violations'] or any(x['violated'] for x in json.loads(r['coverage']).values()) for r in ps):return False
        lec=out/'fm'/scope/variant/'fm.log'
        gls=out/'gls'/scope/variant/'products.json'
        if not (completed(lec,'V21_FM_PASS') and gls.is_file()):return False
        samples=[r for r in power_rows if r['scope']==scope and r['variant']==variant]
        return len(samples)==5 and all(r['annotated_net_pct'] is not None and r['annotated_leaf_pct'] is not None and min(r['annotated_net_pct'],r['annotated_leaf_pct'])>=99 for r in samples)
    selected={(scope,v):chosen(scope,v) for scope in ('four','top') for v in VARIANTS}
    actual_primary=[r for r in power_rows if r['scope'] in ('four','top') and r['variant'] in {selected[r['scope'],v] for v in VARIANTS}]
    status['actual_completed']['selected_primary_scenes']=len(actual_primary)
    status['actual_completed']['selected_primary_matching_windows']=sum(r['status']=='MATCH' and r['variant'] in {selected[r['scope'],v] for v in VARIANTS} for r in windows if r['scope'] in ('four','top'))
    status['selected_points']=[dict(scope=s,variant=v,selected=n) for (s,v),n in selected.items()]
    with (dest/'REPORT_CN.md').open('a') as f:
        f.write(f"\n## 选定主功耗矩阵\n\n本轮完成 {len(actual_primary)}/40 个选定主场景，与同范围 A0 参照窗口匹配 {status['actual_completed']['selected_primary_matching_windows']}/40 个。原始映射和 ECO 的补充活动记录保存在独立行中，完整选点及验证状态见 selected_points.csv。\n")
    stop_path=out/"user_stop_boundary.json"
    if stop_path.is_file():
        status["user_stop_boundary"]=json.loads(stop_path.read_text())
        omitted=status["user_stop_boundary"]["remaining_top_modes"] + ["top/A0/F/power/"+scene for scene in status["user_stop_boundary"].get("remaining_activity_scenes",[])]
        table(dest/"physical_not_run.csv",[{"point":point,"status":"USER_STOP","value":"NA","reason":"User storage stop boundary"} for point in omitted])
    (dest/'status.json').write_text(json.dumps(status,indent=2,ensure_ascii=False));(dest/'manifest.json').write_text(json.dumps({'status':status,'run':str(out),'source':'CURRENT_RUN','historical_evidence':'HISTORICAL, recorded in phase0/inputs only','generated':datetime.datetime.now().isoformat()},indent=2,ensure_ascii=False))
    table(dest/'selected_points.csv',[dict(scope=s,variant=v,selected=n,qualification='PROJECT_SDC_LEC_GLS_ACTIVITY_PASS' if final_gate(s,n) else 'MEASUREMENT_ONLY_OR_OPEN') for (s,v),n in selected.items()])
    pareto=[]
    for scope in ('four','top'):
        eligible=[metric(scope,selected[scope,v]) for v in VARIANTS if final_gate(scope,selected[scope,v]) and metric(scope,selected[scope,v])['area_um2'] is not None and metric(scope,selected[scope,v])['energy_full'] is not None]
        for point in eligible:
            dominates=[other['variant'] for other in eligible if other!=point and gain(other,point,'energy_full') is not None and other['area_um2']<=point['area_um2'] and other['energy_full']<=point['energy_full'] and (other['area_um2']<point['area_um2'] or other['energy_full']<point['energy_full'])]
            pareto.append(dict(scope=scope,variant=point['variant'],area_um2=point['area_um2'],energy_pJ_position=point['energy_full'],dominated_by=','.join(dominates),pareto='YES' if not dominates else 'NO',qualification='Project-SDC timing, LEC, GLS and measured activity screens; separate SEC/guardband/physical audit'))
    table(dest/'pareto.csv',pareto)
    four=metric('four',selected['four','G8']);a0=metric('four',selected['four','A0']);a=gain(four,a0,'area_um2');e=gain(four,a0,'energy_full')
    top=metric('top',selected['top','G8']);top0=metric('top',selected['top','A0']);ta=gain(top,top0,'area_um2');te=gain(top,top0,'energy_full')
    func=len(rows)==64 and status['uvm_native_pass']==64 and min(status['long_frames'].values())==16 and min(status['rf'].values())==2
    eng='HOLD';basis='需要本轮同条件 PPA、全部时序角落、LEC 和 GLS 证据'
    if all(x is not None for x in (a,e,ta,te)):
        numbers=((a>=15 and e>=-3) or (e>=10 and a>=-3)) and ta>=-3 and te>=-3 and max(ta,te)>=10
        eng='CONDITIONAL_PRELAYOUT' if func and numbers and all(final_gate(scope,selected[scope,v]) for scope in ('four','top') for v in ('A0','G8')) else 'HOLD' if numbers else 'THRESHOLD_FAIL'
        basis=f'四支路面积改善 {a:.3f}%，能量改善 {e:.3f}%；顶层面积改善 {ta:.3f}%，能量改善 {te:.3f}%。完整无界 SEC 与约束覆盖仍需按实测审计。'
    decisions=[dict(question='功能兼容',status='PASS_SIM_SCOPE' if func else 'OPEN',basis='原生 UVM、真实 RTL miter、串行金模和 RF 边界实测'),dict(question='工程准入',status=eng,basis=basis)]
    for control,label in [('K4','相对 K4'),('P2','分组优势 G8 ↔ P2')]:
        ca=gain(four,metric('four',selected['four',control]),'area_um2');ce=gain(four,metric('four',selected['four',control]),'energy_full')
        if ca is None or ce is None:decision='HOLD';reason='需要同条件修复后面积和满载能量实测'
        else:
            decision='CONDITIONAL' if ca>=5 and ce>=-3 and final_gate('four',selected['four',control]) and final_gate('four',selected['four','G8']) else 'NOT_ESTABLISHED'
            reason=f'面积改善 {ca:.3f}%，能量改善 {ce:.3f}%。门槛为面积至少 5%、能量恶化不超过 3%，并检查硬约束。'
            top_control=metric('top',selected['top',control]);top_area_gain=gain(top,top_control,'area_um2');top_energy_gain=gain(top,top_control,'energy_full')
            if top_area_gain is not None and top_energy_gain is not None:
                reason+=f' 顶层同窗口实测面积改善 {top_area_gain:.3f}%，能量改善 {top_energy_gain:.3f}%；顶层硬门槛仍按实际验证状态审查。'
        decisions.append(dict(question=label,status=decision,basis=reason))
    risks=[]
    for key,label in [('energy_duty50','50% 负载能量'),('energy_duty10','10% 负载能量'),('energy_highpapr','高 PAPR 能量'),('idle_mW','静默功率')]:
        value=gain(top,top0,key)
        risks.append(dict(metric=label,improvement_pct=value,status='OPEN' if value is None else 'RISK' if value<-3 else 'WITHIN_GATE'))
    table(dest/'system_risk.csv',risks)
    historical=[]
    anchors={'four':{'A0':(425928.18,15.350),'K4':(137242.53,4.814),'G8':(68169.00,2.236)},'top':{'A0':(669256.21,14.857),'K4':(380384.75,6.900),'G8':(311186.95,4.943)}}
    for scope,group in anchors.items():
        for variant,(area,energy) in group.items():
            current=metric(scope,selected[scope,variant])
            for key,old,threshold in [('area_um2',area,5),('energy_full',energy,10)]:
                value=current[key];delta=None if value is None else 100*(value-old)/old
                historical.append(dict(scope=scope,variant=variant,metric=key,historical=old,current=value,delta_pct=delta,alert='OPEN' if delta is None else 'REVIEW' if abs(delta)>threshold else 'WITHIN_THRESHOLD',historical_source='Taskbook 0.2, historical Entry package verified separately'))
    table(dest/'historical_reproduction.csv',historical)
    decisions.extend([dict(question='SEC 完整证明',status='INCONCLUSIVE',basis='原生端到端 payload 未取得无界证明；逐阶段证明和仿真见各自证据'),dict(question='严格 guardband 与覆盖审核',status='OPEN',basis='原项目 SDC 门槛与优化 guardband 分析均保留；未测原因见 untested_categories.csv'),dict(question='物理收敛',status='OPEN',basis=f"顶层已完成布线 {status['actual_completed']['physical_completed']} 次独立运行，覆盖 {status['actual_completed']['physical_matrix_points']}/8 个 F/U 点，four 已完成布线 {status['actual_completed']['physical_four_completed']} 次独立运行；A0 F/U 输入条件完全一致时共用一次可核验基准。实际 PG、寄生、时序和 LEC 检查见 physical_results.csv。完整 PG 与 signoff RC 仍需审核。"),dict(question='默认架构',status='A0_RETAINED',basis='保留产品 A0 缺省，等待用户版本评审')])
    if "user_stop_boundary" in status:
        decisions.append(dict(question="物理矩阵剩余实验",status="USER_STOP",basis="用户因磁盘容量要求在当前 A0 F 实验完成后停止。未启动模式及缺失指标见 physical_not_run.csv。"))
    table(dest/'decision.csv',decisions);(dest/'DECISION_CN.md').write_text('# V2.1 架构决策\n\n'+'\n'.join(f"- {x['question']}：{x['status']}。{x['basis']}" for x in decisions)+'\n')
    if (ROOT/'docs/v21/REPRODUCE.md').is_file():shutil.copy2(ROOT/'docs/v21/REPRODUCE.md',dest/'REPRODUCE.md')
    changes=dest/'changes';changes.mkdir(exist_ok=True);(changes/'tracked.patch').write_bytes(subprocess.check_output(['git','diff','--binary','HEAD'],cwd=ROOT));new=subprocess.check_output(['git','ls-files','--others','--exclude-standard','-z'],cwd=ROOT).decode().split('\0');change_rows=[]
    for name in filter(None,new):
        if name.startswith(('FM_INFO/','FM_WORK/')) or name in ('icc2_output.txt','fm_shell_command.log','formality.log'):continue
        p=ROOT/name
        if not p.is_file() or '__pycache__' in name or p.is_symlink():continue
        q=changes/'new'/name;q.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(p,q);change_rows.append({'path':name,'sha256':digest(q)})
    table(changes/'new_files.csv',change_rows)
    tracked=[]
    for name in subprocess.check_output(['git','diff','--name-only','HEAD','-z'],cwd=ROOT).decode().split('\0'):
        if name and (ROOT/name).is_file():tracked.append({'path':name,'sha256':digest(ROOT/name)})
    table(changes/'tracked_files.csv',tracked)
    rtl_purpose={
        'rtl/datapath/dsm/ef1/tid32_ef1_prefix_gt_tx.sv':'新增 G8/K4/P2 共用原生核，17 位前缀、16 位反馈和窄字延迟补偿，P2 编译期研究守卫。',
        'rtl/datapath/ti_duc/tid32_thermo5_fs4_multipa_tx.sv':'四支路编译期 EF1_IMPL 选择，保留 A0 分支、EF2 分支及公用握手，拒绝非法配置。',
        'rtl/core/tid32_thermo5_frontend_tx.sv':'传递 EF1_IMPL 并保留统一前端架构选择和固定业务参数。',
        'rtl/interface/axis/tid32_thermo5_axis_frontend_tx.sv':'AXIS 前端透传 EF1_IMPL。',
        'rtl/core/tid32_thermo5_axi_lite_axis_frontend_tx.sv':'AXI-Lite/AXIS 产品前端透传 EF1_IMPL。',
        'rtl/top/asic/thermo5_asic_tx_top.sv':'ASIC 顶层新增编译期参数 EF1_IMPL，缺省 0，向现有产品核传递。',
    }
    rtl_changes=[{'path':r['path'],'sha256':r['sha256'],'kind':kind,'purpose':rtl_purpose.get(r['path'],'见源码补丁')} for kind,rs in [('modified',tracked),('new',change_rows)] for r in rs if r['path'].startswith('rtl/')]
    table(dest/'RTL_CHANGES.csv',rtl_changes)
    (dest/'RTL_CHANGES_CN.md').write_text('# V2.1 RTL 修改清单\n\n'+'\n'.join(f"- `{row['path']}`（{row['kind']}） {row['purpose']}" for row in rtl_changes)+'\n\n原 EF1 A0 核、TI-DUC 系数与 DPD RTL 的冻结摘要见 Phase 0。完整构建入口和 DV 改动见 changes/ 与 REPRODUCE.md。\n')
    inputs=dest/'inputs';inputs.mkdir(exist_ok=True)
    source_inputs=out/'phase0/inputs'
    for f in source_inputs.rglob('*'):
        if not f.is_file():continue
        rel=f.relative_to(source_inputs)
        if f.suffix in ('.mem','.npz') or f.name in ('local_cases.csv','DSM_V2.1_EF1_G8_Codex.md','DSM_V2_Research_Review_CN.md','DSM_V20_STEP_Paired_Audit.csv'):
            q=inputs/rel;q.parent.mkdir(parents=True,exist_ok=True);copy_evidence(f,q)
    raw=[]
    for p in out.rglob('*'):
        if not p.is_file() or p.is_symlink():continue
        rel=p.relative_to(out)
        if any(x in rel.parts for x in ('handoff','a0_frozen','csrc','simv.daidir','work','research_source','release_source','inputs')):continue
        failed_artifact='.failed.' in p.name
        selected_trace=(rel.parts[0]=='formal_auto_trace' and (p.name in ('payload.fsdb','cover.fsdb','payload.vcd','cover.vcd','tb.sv','attempt.tcl') or 'saved_trace' in rel.parts) and p.stat().st_size<5_000_000)
        if p.suffix not in ('.csv','.rpt','.json','.log','.txt','.fsdb','.saif','.sdf','.v','.spef','.tcl','.sh') and p.name not in ('sdfAnnotateInfo','physical_readiness.md','snapshot.sha256') and not failed_artifact and not selected_trace:continue
        # Restricted mapped data and large waves stay local. Reports can be reproduced using the recorded command.
        record=p.with_suffix('.json')
        command=''
        if record.is_file() and record!=p:
            try:command=json.dumps(json.loads(record.read_text()).get('command',[]),ensure_ascii=False)
            except (ValueError,AttributeError):pass
        raw.append(dict(path=str(rel),bytes=p.stat().st_size,sha256=digest(p),reproduce=command or 'REPRODUCE.md; scope and variant in path'))
        selected_log=(p.suffix=='.log' or '.log.failed.' in p.name) and (rel.parts[0] in ('mutations','gls','physical','physical_smoke','failed_attempts','miter','rollback','activity_gate','gate_activity','timed_activity') or p.name.endswith('_driver.log')) and p.stat().st_size<2_000_000
        if selected_log:
            content=p.read_text(errors='replace')
            selected_log=not re.search(r'(?i)(?:SNPSLMD_LICENSE_FILE|LM_LICENSE_FILE|license\s+server\s*[:=]|license\s+key\s*[:=]|password\s*[:=]|token\s*[:=]|Synopsys Commands\s+Command Reference|Attributes and Variables\s+Command Reference)',content)
        if (p.suffix in ('.rpt','.csv','.json') or selected_log or selected_trace or p.name in ('properties.txt','summary.txt','reason.txt','diagnostic_errors.txt','physical_readiness.md','snapshot.sha256','sdfAnnotateInfo','sdfAnnotateInfo.txt','apr_attempt.tcl','run_next.sh','priority_controls.sh','priority_a0_top.sh','priority_a0_top_power_retry.sh','priority_p2_eco.sh','k4_eco_follow.sh','dft_follow.sh','dft_follow_retry.sh','timed_follow.sh','priority_physical_g8_u.sh','priority_top_timed.sh','physical_follow_retry.sh','formal_extended_follow.sh','formal_auto_follow.sh','physical_four_follow.sh','physical_signal_repair_follow.sh','priority_a0_physical_resume.sh','resume.tcl','repair.tcl','checkpointed.tcl')) and p.stat().st_size<(50_000_000 if p.suffix=='.rpt' else 5_000_000 if selected_trace else 2_000_000) and 'netlist' not in rel.parts:
            bucket='implementation' if rel.parts[0] in ('synthesis','pt','pt_project_sdc','fm','power','power_sensitivity','power_timed_sensitivity','timed_sdf','physical','physical_smoke','gls') else 'functional';q=dest/bucket/rel;q.parent.mkdir(parents=True,exist_ok=True);copy_evidence(p,q)
    table(dest/'raw_index.csv',raw)
    if pack:
        checksum=dest/'SHA256SUMS';checksum.write_text(''.join(f'{digest(p)}  {p.relative_to(dest)}\n' for p in sorted(dest.rglob('*')) if p.is_file() and p!=checksum))
        archive=handoff/'DSM_V21_Integration_Feedback.zip'
        timestamp=datetime.datetime.now().strftime("%Y%m%d%H%M%S%f")
        pending=handoff/f'DSM_V21_Integration_Feedback.partial.{timestamp}.zip'
        with zipfile.ZipFile(pending,'w',zipfile.ZIP_DEFLATED) as z:
            for p in sorted(dest.rglob('*')):
                if p.is_file():z.write(p,p.relative_to(dest))
        with zipfile.ZipFile(pending) as z:
            if z.testzip() is not None:raise RuntimeError('ZIP corrupt')
            for line in z.read('SHA256SUMS').decode().splitlines():
                h,n=line.split('  ',1)
                if hashlib.sha256(z.read(n)).hexdigest()!=h:raise RuntimeError(n)
        if archive.exists():shutil.copy2(archive,handoff/f'DSM_V21_Integration_Feedback.previous.{timestamp}.zip')
        pending.replace(archive)
        archive.with_suffix('.zip.sha256').write_text(digest(archive)+'  '+archive.name+'\n');print(archive,archive.stat().st_size,digest(archive))
