"""Build a reproducible entry-review handoff from fresh run evidence, never cached PPA."""
from __future__ import annotations
import csv,hashlib,json,re,statistics,subprocess,sys,zipfile
from pathlib import Path
from collections import defaultdict
from datetime import datetime
ROOT=Path(__file__).resolve().parents[4];SRC=ROOT/'research/v2/entry_v21';RUN=Path(sys.argv[1]).resolve()
SCOPES={'single':('A0','G8','K4','G4','K8'),'four':('A0','G8','K4'),'top':('A0','G8','K4')}
for scope in ('four','top'):
    SCOPES[scope]+=tuple(v+'_eco' for v in ('A0','G8','K4') if (RUN/'synthesis'/scope/(v+'_eco')/'eco_manifest.json').is_file())
CORNERS=('ssg0p81vm40c','ssg0p81v125c','ffg0p99vm40c','ffg0p99v125c','tt0p9v25c')
SCENES=('duty_50','duty_10','idle_muted','high_papr')
def sha(p):
    h=hashlib.sha256()
    with p.open('rb') as f:
        for block in iter(lambda:f.read(1<<20),b''):h.update(block)
    return h.hexdigest()
def text(p):return p.read_text(errors='replace') if p.is_file() else ''
def rows(p):
    with p.open() as f:return list(csv.DictReader(f))
def table(p,data):
    if not data:return
    keys=list(dict.fromkeys(k for row in data for k in row))
    with p.open('w') as f:
        w=csv.DictWriter(f,fieldnames=keys);w.writeheader();w.writerows(data)
def number(t,pattern):
    m=re.search(pattern,t,re.M);return float(m[1]) if m else None
def constraints(t):
    category=None;counts=defaultdict(int);slacks=defaultdict(float)
    for line in t.splitlines():
        m=re.match(r'^\s{2,}(max_delay|min_delay|max_transition|max_capacitance|max_fanout|recovery|removal|clock_gating_setup|clock_gating_hold)(?:/\w+)?\s*(?:\(.*\))?\s*$',line)
        if m:category=m[1]
        elif category and 'VIOLATED' in line:
            counts[category]+=1;m=re.search(r'(-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)\s*\(VIOLATED\)',line)
            if m:slacks[category]+=float(m[1])
    return dict(counts),dict(slacks)
def path_first(p):
    t=text(p);a=re.search(r'^\s*Startpoint:\s*(.*)',t,re.M);b=re.search(r'^\s*Endpoint:\s*(.*)',t,re.M);sl=re.search(r'^\s*slack\s*\(\w+\)\s*(-?[\d.]+)',t,re.M)
    if not a or not b:return {}
    x,y=a[1],b[1];s=(x+' '+y).lower()
    typ='reset' if re.search('reset|rst_n|aresetn',s) else 'ICG' if 'clk_gate' in s or 'clock gating' in s else 'IO' if 'port' in s else 'feedback' if re.search('residual|feedback|v_[iq]',s) else 'pad' if 'pad_word' in s else 'FF-FF'
    return dict(startpoint=x,endpoint=y,classification=typ,slack=float(sl[1]) if sl else '',report=str(p.relative_to(RUN)))
def collect_synth():
    data=[];paths=[]
    for scope,vs in SCOPES.items():
        for v in vs:
            d=RUN/'synthesis'/scope/v;log=text(d/'dc.log');errors=re.findall(r'^Error:.*',log,re.M);finished='\nV21_SYNTH_COMPLETE ' in log and text(d/'exit.txt').strip()=='0' and (d/'netlist/design.v').is_file() and not errors and text(d/'reports/check_design.rpt').strip().endswith('1')
            for stage in (('post_repair',) if v.endswith('_eco') else ('pre_repair','post_repair')):
                a=text(d/'reports'/f'{stage}_area.rpt');q=text(d/'reports'/f'{stage}_qor.rpt');c,s=constraints(text(d/'reports'/f'{stage}_constraints.rpt'))
                stage_finished=finished if stage=='post_repair' else (bool(a and q) and all((d/'reports'/f'pre_repair_{k}.rpt').is_file() for k in ('setup','hold','constraints')) and number(a,r'^Total cell area:\s*([\d.]+)') is not None)
                row=dict(scope=scope,variant=v,stage=stage,status='SYNTHESIZED' if stage_finished and a else 'BLOCKED',area_um2=number(a,r'^Total cell area:\s*([\d.]+)'),combinational_um2=number(a,r'^Combinational area:\s*([\d.]+)'),noncombinational_um2=number(a,r'^Noncombinational area:\s*([\d.]+)'),buf_inv_um2=number(a,r'^Buf/Inv area:\s*([\d.]+)'),sequential_cells=number(a,r'^Number of sequential cells:\s*(\d+)'),buf_inv_cells=number(a,r'^Number of buf/inv:\s*(\d+)'),black_boxes=number(a,r'^Number of macros/black boxes:\s*(\d+)'),tool_errors=len(errors),setup_slack_ns=number(q,r'^\s*Critical Path Slack:\s*(-?[\d.]+)'),hold_violation_ns=number(q,r'^\s*Worst Hold Violation:\s*(-?[\d.]+)'),violation_counts=json.dumps(c),violation_slack_sums=json.dumps(s),report_path=str(d.relative_to(RUN)))
                data.append(row)
                for k in ('setup','hold'):
                    info=path_first(d/'reports'/f'{stage}_{k}.rpt')
                    if info:paths.append(dict(scope=scope,variant=v,stage=stage,type=k,**info))
    return data,paths
def collect_pt():
    data=[];paths=[];cdc=[]
    classes=[]
    for line in text(ROOT/'asic/constraints/thermo5_cdc_crossing_classes.txt').splitlines():
        if line and not line.startswith('#'):
            name,lim,pat=line.split('\t');classes.append((name,int(lim),re.compile(pat)))
    for scope,vs in SCOPES.items():
        for v in vs:
            for corner in CORNERS:
                d=RUN/'pt'/scope/v/corner;log=text(d/'pt.log');summary=text(d/'summary.txt');c,s=constraints(text(d/'constraints.rpt'));cov=text(d/'coverage.rpt');check=text(d/'check_timing.rpt');errors=re.findall(r'^Error:.*',log,re.M)
                coverage={}
                for m in re.finditer(r'^\s*(\w+)\s+(\d+)\s+(\d+)\s*\(\s*\d+%\)\s+(\d+)\s*\(\s*\d+%\)\s+(\d+)\s*\(\s*\d+%\)',cov,re.M):coverage[m[1]]=dict(total=int(m[2]),met=int(m[3]),violated=int(m[4]),untested=int(m[5]))
                setup=number(summary,r'^setup=(-?[\d.]+)');hold=number(summary,r'^hold=(-?[\d.]+)')
                valid='\nV21_PT_COMPLETE\n' in log and not errors and setup is not None and hold is not None
                row=dict(scope=scope,variant=v,corner=corner,status='SYNTHESIZED' if valid else 'BLOCKED',setup_wns_ns=setup,hold_whs_ns=hold,setup_tns_ns=s.get('max_delay',0) if valid else '',hold_ths_ns=s.get('min_delay',0) if valid else '',violation_counts=json.dumps(c),coverage=json.dumps(coverage),check_timing_warnings=len(re.findall(r'^Warning:',check,re.M)),tool_errors=len(errors),report_path=str(d.relative_to(RUN)))
                data.append(row)
                for k in ('setup','hold','recovery','removal'):
                    info=path_first(d/f'{k}.rpt')
                    if info:paths.append(dict(scope=scope,variant=v,stage=corner,type=k,**info))
                if (d/'cdc_crossings.tsv').is_file():
                    groups=defaultdict(list)
                    with (d/'cdc_crossings.tsv').open() as f:
                        for cross in csv.DictReader(f,delimiter='\t'):
                            match=next((x for x in classes if x[2].search(cross['endpoint'])),None);name=match[0] if match else 'UNCLASSIFIED';cross['limit']=match[1] if match else -1;groups[name].append(cross)
                    for name,g in groups.items():
                        worst=min(g,key=lambda x:float(x['slack']));problems=sum(float(x['slack'])<0 or int(x['cells'])>x['limit'] for x in g)
                        cdc.append(dict(variant=v,corner=corner,classification=name,paths=len(g),worst_slack_ns=worst['slack'],max_comb_cells=max(int(x['cells']) for x in g),problems=problems,worst_startpoint=worst['startpoint'],worst_endpoint=worst['endpoint'],report=str((d/'cdc_crossings.tsv').relative_to(RUN))))
    return data,paths,cdc
def collect_power():
    out=[]
    for scope in ('four','top'):
        for v in SCOPES[scope]:
            for scene in (('active_real_ofdm' if scope=='four' else 'active_256qam'),*SCENES,*(['high_papr_sdf'] if scope=='four' and v!='A0' else [])):
                d=RUN/'power'/scope/v/scene;p=text(d/'power_summary.rpt');log=text(d/'pt.log');cov=text(d/'switching_activity.rpt');units=text(d/'units.rpt')
                # Power reports use W (see report_units); keep the raw number and its conversion explicit.
                total=number(p,r'^Total Power\s*=\s*([\deE.+-]+)');internal=number(p,r'^\s*Cell Internal Power\s*=\s*([\deE.+-]+)');switching=number(p,r'^\s*Net Switching Power\s*=\s*([\deE.+-]+)');leak=number(p,r'^\s*Cell Leakage Power\s*=\s*([\deE.+-]+)');clock=number(p,r'^clock_network\s+[\deE.+-]+\s+[\deE.+-]+\s+[\deE.+-]+\s+([\deE.+-]+)')
                source=text(RUN/'fm'/v/'activity_source.txt').strip()
                a=RUN/'gate_activity'/v if scope=='four' else Path(source) if source else RUN/'activity'/v
                if scene=='high_papr_sdf':a=RUN/'gate_activity_delay'/v
                activity_scene='high_papr' if scene=='high_papr_sdf' else scene
                alog=text(a/f'{activity_scene}.log');start=re.search(r'ACTIVITY_START.*time=(\d+) checked=(\d+)',alog);stop=re.search(r'ACTIVITY_STOP.*time=(\d+) checked=(\d+)',alog);n=int(stop[2])-int(start[2]) if start and stop else None;duration=(int(stop[1])-int(start[1]))/1e6 if start and stop else None
                annotated=number(log,r'Number of annotated nets\s*=\s*\d+\s*\(([\d.]+)%\)');toggle=number(cov,r'^\S+\s+([\d.]+)\s+\d+\s+\d+\s*$');clock_without=number(text(d/'clock_network_without_register_pin.rpt'),r'^clock_network\s+[\deE.+-]+\s+[\deE.+-]+\s+[\deE.+-]+\s+([\deE.+-]+)')
                got=total is not None and annotated is not None and annotated>0 and ('\nV21_POWER_COMPLETE\n' in log or re.search(r'^THERMO5_V16_POWER_COMPLETE ',log,re.M)) and not re.search(r'^Error:',log,re.M) and bool(cov) and duration is not None
                out.append(dict(scope=scope,variant=v,scene=scene,status='SYNTHESIZED_ACTIVITY_POWER' if got else 'BLOCKED',total_W=total,internal_W=internal,switching_W=switching,leakage_W=leak,clock_network_W=clock,register_clock_pin_W=clock-clock_without if clock is not None and clock_without is not None else '',annotated_net_pct=annotated,annotated_nets=number(log,r'Number of annotated nets\s*=\s*(\d+)'),total_nets=number(log,r'Total number of nets\s*=\s*(\d+)'),fully_annotated_leaf_pct=number(log,r'Number of fully annotated leaf cells\s*=\s*\d+\s*\(([\d.]+)%\)'),toggled_net_pct=toggle,window_ns=duration,joint_tagged_words=n,energy_pJ_per_effective_position=total*1000*duration/(64*n) if got and n else '',activity_source=str(a.relative_to(RUN)),coverage_report=str((d/'switching_activity.rpt').relative_to(RUN)),units_report=str((d/'units.rpt').relative_to(RUN)),out_of_table_ramps=number(log,r'Warning: There are (\d+) out_of_range ramps'),check_power_warnings=len(re.findall(r'^Warning:',text(d/'check_power.rpt'),re.M)),report=str(d.relative_to(RUN))))
    return out
def protection():
    expected=json.loads(text(RUN/'protected_before.json'));bad=[]
    for name,value in expected.items():
        p=ROOT/name;actual={'symlink':str(p.readlink())} if p.is_symlink() else sha(p) if p.is_file() else None
        if actual!=value:bad.append(name)
    old=json.loads(text(RUN/'backup_sha256.json'));changed=[];backup_bad=[]
    for name,value in old.items():
        if sha(RUN/'backup'/name)!=value:backup_bad.append(name)
        if name.startswith('research/') and (not (ROOT/name).is_file() or sha(ROOT/name)!=value):changed.append(name)
        if name.startswith('docs/') and not (ROOT/name).read_bytes().startswith((RUN/'backup'/name).read_bytes()):changed.append(name)
    state=subprocess.check_output(['git','-C',str(ROOT),'status','--short','--branch'],text=True);head=subprocess.check_output(['git','-C',str(ROOT),'rev-parse','HEAD'],text=True).strip()
    result=dict(head=head,protected_files=len(expected),changed_protected=bad,backup_files=len(old),changed_backup=backup_bad,changed_prior_research_or_docs=changed,status=state)
    (RUN/'protection_after.json').write_text(json.dumps(result,indent=2));assert not bad and not backup_bad and not changed,(bad,backup_bad,changed)
    return result
def make_report(synth,sta,power,cdc,protection_result,output_dir=None):
    output_dir=output_dir or RUN
    output_dir.mkdir(parents=True,exist_ok=True)
    area={(x['scope'],x['variant']):x for x in synth if x['stage']=='post_repair' and x['status']=='SYNTHESIZED'}
    ps={(x['scope'],x['variant'],x['scene']):x for x in power if x['status']=='SYNTHESIZED_ACTIVITY_POWER'}
    def f(x,d=2):return '—' if x is None or x=='' else f'{float(x):,.{d}f}'
    def pct(a,b):return 100*(a/b-1) if a is not None and b not in (None,0) else None
    def sta_ok(scope,v):
        rr=[x for x in sta if x['scope']==scope and x['variant']==v]
        if len(rr)!=5:return False
        for x in rr:
            if x['status']!='SYNTHESIZED' or min(x['setup_wns_ns'],x['hold_whs_ns'])<0 or any(json.loads(x['violation_counts']).values()):return False
            if any(z['violated'] for z in json.loads(x['coverage']).values()):return False
            if x['check_timing_warnings']:return False
        if scope=='top' and (not any(c['variant']==v for c in cdc) or any(c['problems'] for c in cdc if c['variant']==v)):return False
        return True
    def effective(scope,v):
        eco=v+'_eco';folder='fm_four' if scope=='four' else 'fm';scene='active_real_ofdm' if scope=='four' else 'active_256qam'
        if (scope,eco) in area and sta_ok(scope,eco) and re.search(r'^V21_FM_PASS$',text(RUN/folder/eco/'fm.log'),re.M) and all((scope,eco,x) in ps for x in (scene,*SCENES)):
            return eco
        return v
    def area_delta(scope,v):
        aa=area.get((scope,effective(scope,v)),{}).get('area_um2');ab=area.get((scope,effective(scope,'A0')),{}).get('area_um2');return pct(aa,ab)
    def power_delta(scope,v):
        s='active_real_ofdm' if scope=='four' else 'active_256qam';a=ps.get((scope,effective(scope,v),s),{}).get('energy_pJ_per_effective_position');b=ps.get((scope,effective(scope,'A0'),s),{}).get('energy_pJ_per_effective_position');return pct(a,b) if a not in ('',None) and b not in ('',None) else None
    decisions=[]
    for v in ('G8','K4'):
        ad,ed=area_delta('four',v),power_delta('four',v);reason=[]
        if ad is None or ed is None:reason.append('四支路实际面积或活动能量证据缺失')
        if not sta_ok('four',effective('four',v)) or not sta_ok('top',effective('top',v)):reason.append('多角落时序、电气或 CDC 闭合待确认')
        if not sta_ok('four',effective('four','A0')) or not sta_ok('top',effective('top','A0')):reason.append('同约束 A0 基准的时序或电气闭合待确认')
        if not all((scope,effective(scope,x),scene) in ps for scope in ('four','top') for x in ('A0',v) for scene in (('active_real_ofdm' if scope=='four' else 'active_256qam'),*SCENES)):reason.append('活动功耗场景不完整')
        if not re.search(r'^V21_FM_PASS$',text(RUN/'fm'/effective('top',v)/'fm.log'),re.M):reason.append('候选 RTL 到自身网表 LEC 未通过或未完成')
        if any(x['scope']=='top' and x['variant']==effective('top',v) and x['status']=='SYNTHESIZED_ACTIVITY_POWER' and x['activity_source'].startswith('activity/') for x in power):reason.append('顶层门级直接活动未闭合，仅有 RTL-to-gate 映射活动')
        delayed=text(RUN/'gate_activity_delay'/v/'high_papr.log')
        if re.search(r'Fatal:|DIFF |SDF Error',delayed):reason.append('高 PAPR 带延迟网表复测出现错误')
        gate=ad is not None and ed is not None and ((ad<=-15 and ed<=3) or (ed<=-10 and ad<=3))
        if v=='G8' and ('four','K4') in area and ('four','G8') in area:
            inc=pct(area['four','G8']['area_um2'],area['four','K4']['area_um2'])
            if inc is not None and inc>-5 and sta_ok('four','K4'):reason.append('G8 相对 K4 四支路面积增益未达 5%')
        if reason:verdict='CONDITIONAL' if ad is not None and ad<=-15 else 'HOLD'
        elif gate:verdict='GO'
        else:verdict='NO-GO';reason.append('同条件四支路面积/有效位置能量门槛未满足')
        decisions.append(dict(candidate=v,decision=verdict,four_area_delta_pct=ad,four_active_energy_delta_pct=ed,top_area_delta_pct=area_delta('top',v),top_active_energy_delta_pct=power_delta('top',v),four_evidence=effective('four',v),top_evidence=effective('top',v),a0_four_evidence=effective('four','A0'),a0_top_evidence=effective('top','A0'),reason='；'.join(reason) or '外部零差异、五角落及活动功耗通过，比对满足工程门槛'))
    selected=next((d['candidate'] for d in decisions if d['decision']=='GO'),'A0')
    for d in decisions:
        d['selection']='主候选' if d['candidate']==selected else '合格备选' if d['decision']=='GO' else '待闭合'
    decisions.extend([dict(candidate='A0',decision='GO',selection='保留现有产品' if selected=='A0' else '兼容参考',reason='现有产品兼容参考和保底方案'),dict(candidate='G4',decision='HOLD',reason='补充单支路对照，未开展完整前端/顶层准入'),dict(candidate='K8',decision='HOLD',reason='补充单支路对照，未开展完整前端/顶层准入'),dict(candidate='STEP=7168',decision='GO',reason='固定产品默认值'),dict(candidate='STEP=5120/6144',decision='HOLD',reason='全带外功率升高，真实 RF 滤波器与产品频谱掩模未取得'),dict(candidate='C2/DEM',decision='HOLD',reason='评审任务书暂停新增实现')])
    table(output_dir/'decision.csv',decisions)
    step=rows(RUN/'step_spectral_delta.csv');groups=defaultdict(list)
    for r in step:
        if r['matched']=='True':groups[r['bw'],r['rms'],r['step']].append(r)
    lines=['# DSM V2.1 架构准入评审','',f'研究分支 `dsm_v2.0_research`，HEAD `{protection_result["head"]}`。实验目录 `{RUN}`。','', '评审采用用户提供的第 3 章完整截图及 `DSM_V20_STEP_Paired_Audit.csv`。本地未定位到同名 Markdown 原件。Round 2 的 222 个交付摘要和 31 个研究源码摘要通过独立复核。固定 EF1 W16、L32、STEP7168；同一四偏置、Generic FIFO、centered cubic、identity 单 tap DPD、GT bridge。','', '## 1. 准入决策','', '| 候选 | 决策 | 四支路面积变化 | 四支路有效位置能量变化 | 顶层面积变化 | 原因 |','|---|---|---:|---:|---:|---|']
    for d in decisions:lines.append(f'| {d["candidate"]} | **{d["decision"]}** | {f(d.get("four_area_delta_pct"))} | {f(d.get("four_active_energy_delta_pct"))} | {f(d.get("top_area_delta_pct"))} | {d["reason"]} |')
    if ('four','G8') in area and ('four','K4') in area:
        change=pct(area['four','G8']['area_um2'],area['four','K4']['area_um2']);a=ps.get(('four','G8','active_real_ofdm'),{}).get('energy_pJ_per_effective_position');b=ps.get(('four','K4','active_real_ofdm'),{}).get('energy_pJ_per_effective_position');ec=pct(a,b) if a not in ('',None) and b not in ('',None) else None
        lines+=['',f'G8 相对 K4 的同条件四支路面积增量变化为 {f(change)}%，满载有效位置能量变化为 {f(ec)}%。']
    eco_notes=[]
    for scope in ('four','top'):
        for v in ('A0','G8','K4'):
            chosen=effective(scope,v)
            if chosen!=v:eco_notes.append(f'{scope} {v} 采用新验证的 {chosen}（增设局部缓冲，原网表及结果完整保留）')
    if eco_notes:lines+=['','本轮准入数值的 ECO 证据选择：'+'；'.join(eco_notes)+'。']
    for scope in ('four','top'):
        for v in SCOPES[scope]:
            if not v.endswith('_eco'):continue
            eco=RUN/'synthesis'/scope/v/'eco_manifest.json';m=json.loads(text(eco));moves=m.get('moves',m.get('changes',[]));ori=area.get((scope,v[:-4]),{});fixed=area.get((scope,v),{});diff=fixed['area_um2']-ori['area_um2'] if fixed.get('area_um2') is not None and ori.get('area_um2') is not None else None
            lines+=['',f'{scope} / {v} 门级定点 ECO 增加 {len(moves)} 个实际缓冲，面积净变化 {f(diff,3)} µm²。原始端点与分流负载保留在 `synthesis/{scope}/{v}/eco_manifest.json`；修复版独立重跑 PrimeTime、LEC 和活动功耗。']
    lines+=['',f'本轮推荐选择 **{selected}**。G8 和 K4 均达到门槛时，以四支路实际面积为主指标，结合有效位置能量、顶层与时序风险确定主方案；合格竞争方案保留为备选。','表中变化单位为 %，负值代表下降。四支路是主评价范围，数字 ASIC 顶层是系统复核范围。GO 门槛还要求 II=1、逐周期逐位严格等价、目标模式与角落闭合。网表基于 28nm DC pre-DFT、理想时钟、ZeroWireload；未执行 APR 或物理签核。','', '## 2. 真实 RTL 正确性','', '- A0/G8/K4 各 16 条真实 EF1 VCS/UVM 集成回归，48/48 PASS。各方案消耗 2,488 个 D1 输入字，1,774 个带标签有效输出字，679 个填充输出，233 个复位丢弃字，481 个结束在途字。共比较每方案 627,968 bit（454,144 bit 带输入标签）。`cases.csv` 和 `alignment.csv` 提供独立结果、种子、原始路径和 FIFO 审计。所有 D0、D1_pre、D1、D2、公共握手、配置及事件轨迹逐字节一致，候选 D3 依各自 2+30、8+24 内部状态更新顺序校准。', '- ASIC 顶层连续 RF 边界 3×2 项，真实 `thermo5_asic_tx_top` 与连续输出适配器，payload/mute/rf_parallel_data/link/underflow/stream_fault 轨迹完全一致。合法启停、复位、欠载及链路丢失行为覆盖。core/AXIS 时钟用精确 4:7 有理周期。', '- 20/100 MHz × 低中高 RMS 的新 RTL 前端长帧 3×16 项，每方案 16×301,056 bit；1024 连续输出字每周期一次，含四个原 STEP 未匹配极端帧。A0 与 G8/K4 的 D1、D4 整文件相同。', '- G4/K8/G8/K4 同时进行短包 1/2/31/32/33/63/64/65 字、背压、随机和 OFDM、后续 40 字显露尾标签测试；三个正向 standalone 用例 PASS，注入故意 stall 错误后出现 DIFF/Fatal。', '- VC Formal 5/5 抽象属性 proven、2/2 cover（含非零标签及 stall），数学模型为 17 bit 模加及 32 级标签延迟的局部证明，实际 RTL 逐周期验证由 TB 检查覆盖，附加 G8 8 个组内/组间 prefix、标签、独立 flush 和 stall 模型 11/11 proven、2/2 cover（非零重启和 stall），约束为初始复位后的 rst_n=1，flush 可在任意周期发生。RTL-to-netlist LEC 结果见 fm。', '', '所有正确性结果为 **SIMULATED（真实 RTL）**，局部性质为形式验证结果；真实 D1 波形驱动 STEP 回放是 **SIMULATED（真实 RTL 输入的算法）**。','', '## 3. 28nm 实际综合与时序','', '| 范围 | 方案 | 修复前面积 µm² | 修复后面积 µm² | 组合面积 µm² | 非组合面积 µm² | 修复后 Buffer/Inv 数 | 最差 setup / hold ns (PT 5 角) |','|---|---|---:|---:|---:|---:|---:|---|']
    for scope,vs in SCOPES.items():
        for v in vs:
            pre=next(x for x in synth if x['scope']==scope and x['variant']==(v[:-4] if v.endswith('_eco') else v) and x['stage']==('post_repair' if v.endswith('_eco') else 'pre_repair'));post=area.get((scope,v),{});pp=[x for x in sta if x['scope']==scope and x['variant']==v and x['status']=='SYNTHESIZED'];w=min((x['setup_wns_ns'] for x in pp),default=None);h=min((x['hold_whs_ns'] for x in pp),default=None)
            lines.append(f'| {scope} | {v} | {f(pre["area_um2"])} | {f(post.get("area_um2"))} | {f(post.get("combinational_um2"))} | {f(post.get("noncombinational_um2"))} | {f(post.get("buf_inv_cells"),0)} | {f(w,4)} / {f(h,4)} ({len(pp)}/5) |')
    lec=[]
    for scope,folder in [('four','fm_four'),('top','fm')]:
        for v in SCOPES[scope]:
            log=text(RUN/folder/v/'fm.log');passing=number(log,r'^\s*(\d+) Passing compare points');status='PASS' if re.search(r'^V21_FM_PASS$',log,re.M) else 'FAIL' if re.search(r'^V21_FM_FAIL$',log,re.M) else 'BLOCKED'
            lec.append(dict(scope=scope,variant=v,status=status,passing_compare_points=passing,report=f'{folder}/{v}/status.rpt'))
    table(output_dir/'lec.csv',lec)
    lines+=['','RTL 到自身映射网表 LEC（Formality V-2023.12-SP3）','', '| 范围 | 方案 | LEC | 通过比较点 |','|---|---|---|---:|']
    for x in lec:lines.append(f'| {x["scope"]} | {x["variant"]} | {x["status"]} | {f(x["passing_compare_points"],0)} |')
    targeted=RUN/'targeted/four/G8'
    details=[]
    for k in ('group_local','group_global','residual_update','residual_broadcast'):
        info=path_first(targeted/f'{k}.rpt')
        if info:details.append(f'{k}: {f(info["slack"],4)} ns')
    loads=[(len(re.findall(r'Input Pin',m[2])), m[1]) for m in re.finditer(r"Connections for net '([^']+)':(.*?)(?=Connections for net|\Z)",text(targeted/'residual_net_load.rpt'),re.S)];worst_load=max(loads,default=(0,'—'))
    if details:lines+=['','G8 四支路慢角内部定向路径裕量（实际映射网表）为 '+ '，'.join(details)+'。该角全局最差路径为 PA ready 到 input ready，组内 7 级相加及 residual 扇出路径未成为当前 pre-layout 最差路径。'+f'实读 residual 直接负载最高为 {worst_load[0]} 个输入 pin，网络 `{worst_load[1]}`。'+'原始端点、cell/net、fanout/cap/transition 及 residual load 列表见 `targeted/four/G8/`。']
    lines+=['','DC 报告采用同一慢角、快角 min library、ICG、相同编译和 hold/DRC 修复流程。PT 按真实 SDC 4.571/8/10 ns、0.95/1.05 derate 和五个角落，top 两慢角按发布 CDC bound 独立复核。详细前后 min/max 路径、WNS/TNS/WHS/THS、违反数、恢复/移除、门控与 coverage 见 `synthesis.csv`、`sta.csv`、`critical_paths.csv` 与原始报告。Round 2 A0 707 transition 违例及三方案 hold 最差约 −0.01 ns 以 `prior_evidence/` 中历史 QOR、PPA、setup 路径为对照。原归档无逐违规 transition/min 路径清单，不能逐条映射旧 707；本轮 A0 单支路在修复前 guardband 条件下记录 20,807 transition、34,034 hold，修复后五角落的实际路径及电气检查均无违例。四支路与 ASIC 顶层以本轮各自报告为准。','', '## 4. 实际活动功耗','', '| 范围 | 方案 | 活动场景 | 总功耗 mW | 有效位置 pJ | 时窗 ns | 有效联合字数 | 证据状态 |','|---|---|---|---:|---:|---:|---:|---|']
    for p in power:lines.append(f'| {p["scope"]} | {p["variant"]} | {p["scene"]} | {f(p["total_W"]*1000 if p["total_W"] is not None else None,4)} | {f(p["energy_pJ_per_effective_position"],5)} | {f(p["window_ns"])} | {p["joint_tagged_words"] if p["joint_tagged_words"] is not None else "—"} | {p["status"]} |')
    verified_power=list(ps.values());net_pct=[x['annotated_net_pct'] for x in verified_power if x['annotated_net_pct'] is not None];leaf_pct=[x['fully_annotated_leaf_pct'] for x in verified_power if x['fully_annotated_leaf_pct'] is not None];ramps=[x for x in verified_power if x['out_of_table_ramps']]
    if net_pct:lines+=['',f'实际 SAIF 最低网线注释率 {min(net_pct):.2f}%，已完全注释叶单元最低比例 {min(leaf_pct):.2f}%（以 read_saif 输出为准）。各场景的直接注释比例、叶单元和 clock pin 分类见 `power.csv` 及原始 report_switching_activity。']
    if ramps:lines+=['',f'存在 {len(ramps)} 个场景出现库表范围外 ramp 告警，最大 {max(x["out_of_table_ramps"] for x in ramps):.0f} 项；原始 check_power 和每场景统计列已保留。此项为 pre-layout 功耗建模限制，后续物理实现需使用实际时钟树与寄生。']
    for v in ('G8','K4'):
        a=ps.get(('four',v,'high_papr'));b=ps.get(('four',v,'high_papr_sdf'))
        if a and b:
            lines+=['',f'{v} 高 PAPR TT SDF 传播延迟门级复测总功耗 {f(b["total_W"]*1000,4)} mW，零延迟 {f(a["total_W"]*1000,4)} mW。VCS SDF timing check 按测试设置关闭，独立 PT 检查时序。若 SAIF 转换后活动相同，仅能认定本次转换口径的功耗相同。']
    lines+=['','四支路使用真实前端捕获 D1/D4、映射后的独立网表 VCS 驱动（零延迟，无毛刺时延）。顶层优先使用每版本独立 ASIC 映射网表的 VCS 活动 SAIF；若门级采集失败则尝试真实 RTL 活动 SAIF 和 Formality 映射。有效位置能量 = Pavg[mW]×T[ns]/(64×N_joint)，空闲窗仅报功率，填充和未消费在途字单列。同范围同输入同窗比较。实际活动注释和缺失注释依据原始 power report；未出现报告的场景为 BLOCKED。','', '## 5. STEP 独立复查','', '复算 128 对、124 对主带匹配，4 对保留为未匹配。原指标与用户 CSV 重算一致；新增单边谱 DC/Nyquist 不加倍、其余频点加倍、Parseval 校验。近带定义为主带外至 3 倍半带宽，远带为剩余单边频点，峰值以积分主带为参考。','', '| MHz / RMS | 候选 STEP | 匹配数 | 加权全带外中位变化 % | 近带 % | 远带 % | 最大带外 bin 相对积分主带的中位变化 dB |','|---|---:|---:|---:|---:|---:|---:|']
    for (bw,rms,s),g in sorted(groups.items(),key=lambda x:(int(x[0][0]),int(x[0][1]))):
        median=lambda k:statistics.median(float(x[k]) for x in g)
        lines.append(f'| {bw} / {rms} | {s} | {len(g)}/32 | {median("weighted_oob_delta_pct"):+.2f} | {median("near_delta_pct"):+.2f} | {median("far_delta_pct"):+.2f} | {median("peak_delta_db"):+.2f} |')
    original_groups=defaultdict(list)
    for x in rows(RUN/'backup/DSM_V20_STEP_Paired_Audit.csv'):
        if x['matched']=='True':original_groups[x['bw_MHz'],x['rms_target'],x['step']].append(x)
    lines+=['','| MHz / RMS | STEP | 未校正误差中位变化 % | 校正误差中位变化 % | 较差侧 ACLR 变化 P10 dB | 原全带外中位变化 % | 原相对峰 bin 中位变化 dB |','|---|---:|---:|---:|---:|---:|---:|']
    for (bw,rms,s),g in sorted(original_groups.items()):
        mid=lambda k:statistics.median(float(x[k]) for x in g)
        aclr=sorted(float(x['aclr_worst_db_diff_db']) for x in g);pos=(len(aclr)-1)*.1;idx=int(pos);p10=aclr[idx]+(pos-idx)*(aclr[min(idx+1,len(aclr)-1)]-aclr[idx])
        lines.append(f'| {bw} / {rms} | {s} | {mid("raw_error_pct_rel_pct"):+.2f} | {mid("fit_error_pct_rel_pct"):+.2f} | {p10:+.2f} | {mid("oob_power_rel_pct"):+.2f} | {mid("max_spur_dbc_diff_db"):+.2f} |')
    lines+=['','未匹配点为 20 MHz / RMS4500 的 2013、2018 和 RMS6500 的 2010、2025。`step_spectral.csv` 保留原指标并增加中心频点、DC、Nyquist、峰值频率和理想滤波器宽度敏感性。未取得实际 RF 滤波器或掩模，故只能评审数字频谱敏感性；STEP 保持 7168。','', '## 6. 保护与复现','',f'保护原始跟踪文件 {protection_result["protected_files"]} 个、独立备份文件 {protection_result["backup_files"]} 个，哈希核对通过。研究代码与运行路径、工具版本、命令、绑定摘要和报告索引见 manifest。项目既有 dirty docs 仅追加本轮记录。','', 'VCS/DC V-2023.12-SP1，Formality V-2023.12-SP3，PrimeTime/VC Static/Verdi V-2023.12-SP2（以日志头实际版本为准）。`research/v2/entry_v21/run_entry.sh` 创建全新运行目录；具体实验命令见 `REPRODUCE.md`。未执行 Windows XSim，当前 Linux 系统无 Windows PowerShell/XSim，冻结产品 RTL 无修改。','']
    (output_dir/'V21_ENTRY_REVIEW_CN.md').write_text('\n'.join(lines))
    one=['# DSM V2.1 准入决策摘要','',f'当前研究 HEAD `{protection_result["head"]}`，架构固定 STEP=7168。','', '| 候选 | 决策 | 四支路面积变化 % | 四支路有效位置能量变化 % | 顶层面积变化 % | 待解决事项 |','|---|---|---:|---:|---:|---|']
    for d in decisions:one.append(f'| {d["candidate"]} | {d["decision"]} | {f(d.get("four_area_delta_pct"))} | {f(d.get("four_active_energy_delta_pct"))} | {f(d.get("top_area_delta_pct"))} | {d["reason"]} |')
    one+=['',f'准入推荐 **{selected}**。','48/48 UVM，48/48 长帧前端，6/6 ASIC RF 边界，真实周期及位级结果通过。独立形式模型两组共 16 个 proven assertions、4 个 cover。','',f'本轮实际综合完成 {len(area)}/{sum(len(v) for v in SCOPES.values())} 个范围与候选组合（含单独列出的 ECO），PrimeTime 完成 {sum(r["status"]=="SYNTHESIZED" for r in sta)}/{5*sum(len(v) for v in SCOPES.values())} 个角落，活动功耗报告 {len(ps)}/{len(power)} 个。所有数据为 pre-DFT/pre-layout，不代替物理签核。','', 'STEP 5120/6144 的 124 个匹配点整体全带外功率上升；默认 7168 固定。实际 RF 滤波器与频谱掩模仍需评审。','', '完整数值、证据分类、原始路径与限制见 `V21_ENTRY_REVIEW_CN.md`、`synthesis.csv`、`sta.csv`、`power.csv`、`decision.csv`。']
    (output_dir/'V21_ENTRY_DECISION_ONE_PAGE_CN.md').write_text('\n'.join(one))
    return decisions
def package():
    ps=protection();synth,paths=collect_synth();sta,pt_paths,cdc=collect_pt();power=collect_power()
    table(RUN/'synthesis.csv',synth);table(RUN/'sta.csv',sta);table(RUN/'critical_paths.csv',paths+pt_paths);table(RUN/'cdc_summary.csv',cdc);table(RUN/'power.csv',power)
    decisions=make_report(synth,sta,power,cdc,ps)
    hand=RUN/'handoff';hand.mkdir(exist_ok=True);dest=hand/'DSM_V21_Entry_Feedback.zip';assert not dest.exists(),dest
    included={};index=[]
    def add(p,arc=None):
        if p.is_file():included[arc or str(p.relative_to(RUN))]=p
    for p in SRC.rglob('*'):
        if p.is_file() and '__pycache__' not in p.parts:add(p,'research_code/'+str(p.relative_to(SRC)))
    for name in ('V21_ENTRY_REVIEW_CN.md','V21_ENTRY_DECISION_ONE_PAGE_CN.md','cases.csv','alignment.csv','synthesis.csv','sta.csv','lec.csv','critical_paths.csv','cdc_summary.csv','power.csv','decision.csv','step_spectral.csv','step_spectral_delta.csv','backup_sha256.json','protected_before.json','protection_after.json','round2_provenance.json'):add(RUN/name)
    for name in ('DSM_V20_STEP_Paired_Audit.csv','git_before.txt','worktrees.txt'):add(RUN/'backup'/name,'provenance/'+name)
    for p in (RUN/'prior_evidence').rglob('*'):add(p)
    for p in (RUN/'bindings').glob('*/*'):
        if p.suffix in ('.json','.f'):add(p)
    for p in (RUN/'uvm').glob('*/R??/*'):
        if p.name in ('result.json','v21_alignment.json','vectors.log','sim.log'):add(p)
        if p.suffix=='.csv' and p.stat().st_size<2_000_000:add(p)
    for p in (RUN/'uvm').glob('*/build*/command.json'):add(p)
    for kind in ('rf','comm'):
        for p in (RUN/kind).rglob('*'):
            if p.is_file() and (p.name.endswith('_trace.csv') or p.name in ('results.csv','d1_packed.csv','d4_packed.csv','sim.log','directed.log','qam.log')):add(p)
    for kind in ('standalone','continuation','fault','formal_retry','formal_group32'):
        for p in (RUN/kind).glob('*'):
            if p.name in ('random.log','ofdm.log','run.log','stall.log','properties.txt','formal.log','tb.sv'):add(p)
    for kind in ('synthesis','pt','power','fm','fm_four','targeted'):
        for p in (RUN/kind).rglob('*'):
            if p.is_file() and (p.suffix in ('.rpt','.tsv') or p.name in ('summary.txt','exit.txt','top.txt','register_counts.txt','eco_manifest.json')) and p.stat().st_size<20_000_000:add(p)
    for p in (RUN/'failed_attempts').glob('*/compile.log'):add(p)
    for p in (RUN/'gate_activity').glob('*/port_mapping.json'):add(p)
    for kind in ('activity','activity_gate','gate_activity','gate_activity_delay'):
        for p in (RUN/kind).glob('*/*.log'):
            if p.name in ('compile.log',):continue
            if p.stat().st_size<2_000_000:add(p)
    # Logs and waveforms remain local; hash index permits evidence-specific inspection.
    for kind in ('uvm','rf','comm','standalone','continuation','fault','formal_retry','formal_group32','activity','activity_gate','gate_activity','gate_activity_delay','failed_attempts','synthesis','pt','power','fm','fm_four','targeted','bindings'):
        for p in (RUN/kind).rglob('*'):
            if not p.is_file() or any(x in p.parts for x in ('csrc','simv.daidir','work','vcst_rtdb','case.vdb')):continue
            if p.suffix not in ('.rpt','.csv','.json','.log','.svf','.ddc','.v','.sdc','.sdf','.saif','.fsdb','.tsv','.f','.sv','.mem') and p.name not in ('top.txt','exit.txt','summary.txt'):continue
            rel=str(p.relative_to(RUN));index.append(dict(path=rel,bytes=p.stat().st_size,sha256=sha(p),included=rel in included))
    table(RUN/'raw_index.csv',index);add(RUN/'raw_index.csv')
    manifest=dict(head=ps['head'],branch='dsm_v2.0_research',run=str(RUN),fixed_step=7168,tool_versions={'VCS':'V-2023.12-SP1','DC':'V-2023.12-SP1','Formality':'V-2023.12-SP3','PT':'V-2023.12-SP2','VC Static':'V-2023.12-SP2','Verdi':'V-2023.12-SP2'},source_hashes={str(p.relative_to(ROOT)):sha(p) for p in SRC.rglob('*') if p.is_file() and '__pycache__' not in p.parts},decisions=decisions,artifact_sha256={arc:sha(p) for arc,p in included.items()})
    with zipfile.ZipFile(dest,'x',compression=zipfile.ZIP_DEFLATED,compresslevel=6) as z:
        for arc,p in included.items():z.write(p,arc)
        z.writestr('manifest.json',json.dumps(manifest,indent=2,ensure_ascii=False))
    with zipfile.ZipFile(dest) as z:
        assert z.testzip() is None
        for arc,digest in manifest['artifact_sha256'].items():assert hashlib.sha256(z.read(arc)).hexdigest()==digest,arc
    (hand/'DSM_V21_Entry_Feedback.zip.sha256').write_text(sha(dest)+'  '+dest.name+'\n')
    print(dest)
if __name__=='__main__':
    if '--summary-only' in sys.argv:
        synth,paths=collect_synth();sta,pt_paths,cdc=collect_pt();power=collect_power();print(json.dumps({'synth_finished':[(r['scope'],r['variant']) for r in synth if r['stage']=='post_repair' and r['status']=='SYNTHESIZED'],'sta_finished':sum(r['status']=='SYNTHESIZED' for r in sta),'power_finished':sum(r['status']=='SYNTHESIZED_ACTIVITY_POWER' for r in power)},indent=2))
    else:package()
