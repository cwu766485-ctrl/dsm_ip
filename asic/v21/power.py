"""Mapped gate activity on fresh real D1 and product RF business workloads."""
import os,re,sys,json,subprocess,datetime,shutil
import fcntl
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools/v21'))
from run import ROOT,execute,digest

def main(out,scope,variant,postroute=None,timed_sensitivity=False):
    d=out/'synthesis'/scope/variant
    top=(d/'top.txt').read_text().strip()
    netlist=d/'netlist/design.v' if postroute is None else postroute/'postroute.v'
    sdc=d/'netlist/design.sdc' if postroute is None else postroute/'postroute.sdc'
    result_root=out/'power'/scope/variant if postroute is None else postroute/'power'
    if timed_sensitivity:
        if postroute is not None:raise ValueError('Timed sensitivity uses the pre-layout mapped SDF')
        result_root=out/'power_timed_sensitivity'/scope/variant
        sdf=out/'pt'/scope/variant/'tt0p9v25c/delay.sdf'
        if scope=='top' and not sdf.is_file():
            sdf=out/'timed_sdf/top'/variant/'delay.sdf'
            products=sdf.parent/'products.json'
            if not products.is_file() or not sdf.is_file() or json.loads(products.read_text()).get('delay.sdf')!=digest(sdf):raise RuntimeError('Independent TT SDF export is incomplete')
        if not sdf.is_file():raise RuntimeError('TT annotated SDF is unavailable')
    routed_inputs={}
    if postroute is not None:
        sdf=postroute/'postroute_pt/tt0p9v25c/postroute.sdf'
        spefs=list(postroute.glob('postroute_tt0p9v25c.*.spef'))
        if not sdf.is_file() or len(spefs)!=1:raise RuntimeError('Unique routed TT SDF and SPEF are required')
        routed_inputs={'activity_mode':'SDF_MAX_TT_ROUTED','sdf_sha256':digest(sdf),'spef_sha256':digest(spefs[0]),'sdc_sha256':digest(sdc)}
    result=result_root/'products.json'
    if result.is_file():
        record=json.loads(result.read_text())
        if timed_sensitivity and record.get('sdf_sha256')!=digest(sdf):raise RuntimeError('Existing timed activity uses different SDF')
        if routed_inputs and any(record.get(k)!=v for k,v in routed_inputs.items()):raise RuntimeError('Existing routed activity provenance differs')
        if record['netlist_sha256']==digest(netlist) and all((result_root/n).is_file() and digest(result_root/n)==h for n,h in record['artifacts'].items()) and all((out/n).is_file() and digest(out/n)==h for n,h in record.get('saif_files',{}).items()):print('VERIFIED_SAME_RUN_POWER_REUSE',scope,variant);return
        raise RuntimeError(f'Existing unverified activity result {result_root}')
    a=out/('gate_activity' if scope=='four' else 'activity_gate')/variant
    original_activity=a
    if timed_sensitivity:a=out/'timed_activity'/scope/variant
    if postroute is not None:
        a=postroute/'activity'
    lib=next(Path('/home/ray/pdk/TSMC28/standard_cell_rvt').rglob('tcbn28hpcplusbwp7t40p140tt0p9v25c.db'))
    cell=next(Path('/home/ray/pdk/TSMC28/standard_cell_rvt').rglob('tcbn28hpcplusbwp7t40p140.v'))
    if scope=='four':
        if timed_sensitivity or postroute is not None:
            a.mkdir(parents=True)
            names=['tb.sv','high_papr.words','high_papr_i.mem','high_papr_q.mem','high_papr_p.mem']
            if postroute is not None:names+=['normal.words','normal_i.mem','normal_q.mem','normal_p.mem']
            for name in names:
                shutil.copy2(original_activity/name,a/name)
        else:execute([sys.executable,ROOT/'asic/v21/four_gate.py',out,variant],ROOT,out/f'four_gate_{variant}.log')
        tb=a/'tb.sv';bench='tb_four_gate';scenes=['active_real_ofdm','duty_50','duty_10','idle_muted','high_papr'];extra=[]
    else:
        a.mkdir(parents=True);tb=a/'tb.sv';bench='tb_thermo5_asic_power';scenes=['active_256qam','duty_50','duty_10','idle_muted','high_papr'];extra=[ROOT/'integration/rf_stub/thermo5_rf_serializer_model.sv']
        s=(ROOT/'asic/power/tb_thermo5_asic_power.sv').read_text().replace('thermo5_asic_tx_top dut',f'{top} dut').replace('always #2285.714 core_clk = ~core_clk;', 'initial forever begin for(int k=0;k<7;k++) begin #(k<5?2285.714:2285.715) core_clk=~core_clk; end end').replace('checked == 16','checked == 64').replace('repeat (words - 16)','repeat (words - 64)').replace('repeat (9 * (words - 16))','repeat (9 * (words - 64))');tb.write_text(s)
        hp=out/'activity/high_papr';hp.parent.mkdir(exist_ok=True)
        if not hp.exists():
            import numpy as np
            sys.path.insert(0,str(ROOT/'verification/uvm/refmodel/python'))
            from dsm_refmodel.thermo5 import run_centered_cubic_frontend,write_vectors
            ref=np.load(out/'phase0/inputs/stress_high_papr/reference.npz');x=ref['source'];i=x[:,0].reshape(-1,8).tolist();q=x[:,1].reshape(-1,8).tolist();st=[1]+[0]*(len(i)-1);g=[16384]*len(i);result=run_centered_cubic_frontend(i,q,st,g,step=7168,tidsm_order=1);write_vectors(hp,i,q,st,g,result)
    timing=['+delay_mode_zero','+notimingcheck'] if postroute is None else ['+notimingcheck','+negdelay','+sdfverbose','-sdf',f'max:{bench}.dut:{postroute}/postroute_pt/tt0p9v25c/postroute.sdf']
    if timed_sensitivity:
        timing=['+notimingcheck','+negdelay','+sdfverbose','-sdf',f'typ:{bench}.dut:{sdf}']
        scenes=['high_papr']
    execute(['vcs','-full64','-sverilog','-kdb','-debug_access+all',*timing,cell,netlist,*extra,tb,'-top',bench,f'-Mdir={a}/csrc','-o',a/'simv'],a,a/'build.log')
    for scene in scenes:
        fsdb=a/f'{scene}.fsdb';saif=a/f'{scene}.saif';log=a/f'{scene}.log'
        if scope=='four':
            vec='high_papr' if scene=='high_papr' else 'normal';duty={'duty_50':50,'duty_10':10,'idle_muted':0}.get(scene,100);n=int((a/f'{vec}.words').read_text());args=[f'+WORDS={n}',f'+DUTY={duty}',f'+VEC={a/vec}',f'+FSDB={fsdb}'];marker='V21_GATE_PASS';prefix='V21_ACTIVITY_'
        else:
            vec=hp if scene=='high_papr' else out/'rf/vectors/qam';n=1176 if scene=='high_papr' else int((out/'rf/vectors/qam_words.log').read_text().strip());mode='active_256qam' if scene=='high_papr' else scene;args=[f'+WORDS={n}','+PACKETS=1',f'+VECTORS={vec}',f'+ACTIVITY_MODE={mode}',f'+FSDB_OUT={fsdb}'];marker='THERMO5_ASIC_IDLE_ACTIVITY_PASS' if scene=='idle_muted' else 'THERMO5_ASIC_PAYLOAD_PASS';prefix='THERMO5_ASIC_ACTIVITY_'
        execute([a/'simv',*args],a,log);text=log.read_text()
        if marker not in text or 'Fatal:' in text or 'DIFF ' in text:raise RuntimeError(log)
        start=re.search(prefix+r'START.*time=(\d+) checked=(\d+)',text);end=re.search(prefix+r'STOP.*time=(\d+) checked=(\d+)',text)
        if not start or not end:raise RuntimeError('activity window markers missing')
        begin,stop=int(start[1]),int(end[1]);count=int(end[2])-int(start[2]);
        if stop<=begin or (scene!='idle_muted' and count<=0):raise RuntimeError('bad activity window')
        convert_log=a/f'{scene}.convert.log'
        try:
            execute(['fsdb2saif',fsdb,'-bt',f'{begin}fs','-et',f'{stop}fs','-o',saif,'-logdir',a/f'{scene}.convert_workspace'],a,convert_log)
            if f'(DURATION {stop-begin})' not in saif.read_text():raise RuntimeError('SAIF duration mismatch')
        except (RuntimeError,subprocess.TimeoutExpired,OSError):
            stamp=datetime.datetime.now().strftime('%Y%m%d%H%M%S%f')
            for item in (saif,convert_log,convert_log.with_suffix('.json')):
                if item.exists():item.rename(item.with_name(item.name+'.failed.'+stamp))
            execute(['fsdb2saif',fsdb,'-bt',f'{begin}fs','-et',f'{stop}fs','-o',saif,'-logdir',a/f'{scene}.convert_retry_workspace'],a,a/f'{scene}.convert_retry.log')
            if f'(DURATION {stop-begin})' not in saif.read_text():raise RuntimeError('SAIF duration mismatch after retry')
        p=result_root/scene;p.mkdir(parents=True)
        record={'scene':scene,'start_fs':begin,'stop_fs':stop,'duration_fs':stop-begin,'payload_words':count,'netlist_sha256':digest(netlist),'saif_sha256':digest(saif)}
        if timed_sensitivity:record.update(activity_mode='SDF_TYP_TT',sdf_sha256=digest(sdf))
        record.update(routed_inputs)
        if scope=='four':record['vector_sha256']={f.name:digest(f) for f in a.glob(vec+'_*.mem')}
        else:record['vector_sha256']={f.name:digest(f) for f in vec.glob('*.mem')}
        (p/'window.json').write_text(json.dumps(record,indent=2))
        if scope=='four':
            os.environ.update(V21_PWR_TOP=top,V21_PWR_NETLIST=str(netlist),V21_PWR_SDC=str(sdc),V21_PWR_DB=str(lib),V21_PWR_SAIF=str(saif),V21_PWR_OUT=str(p));script=ROOT/'asic/v21/power_four.tcl';mark='V21_POWER_COMPLETE'
        else:
            os.environ.update(V21_PWR_TOP=top,DSM_PWR_SKU='ef1',DSM_PWR_CORNER='tt0p9v25c',DSM_PWR_NETLIST=str(netlist),DSM_PWR_SDC=str(sdc),DSM_PWR_LIB_DB=str(lib),DSM_PWR_NAME_MAP='',DSM_PWR_SCENARIO=scene,DSM_PWR_SAIF=str(saif),DSM_PWR_RUN_DIR=str(p));script=ROOT/'asic/v21/power_top.tcl';mark='THERMO5_V16_POWER_COMPLETE'
        if postroute is not None:
            os.environ.update(V21_POST_SPEF=str(spefs[0]),DSM_PWR_SKU='ef1',DSM_PWR_CORNER='tt0p9v25c',DSM_PWR_NETLIST=str(netlist),DSM_PWR_SDC=str(sdc),DSM_PWR_LIB_DB=str(lib),DSM_PWR_NAME_MAP='',DSM_PWR_SCENARIO=scene,DSM_PWR_SAIF=str(saif),DSM_PWR_RUN_DIR=str(p),DSM_PWR_STRIP_PATH=f'{bench}/dut')
            script=ROOT/'asic/v21/postroute_power.tcl';mark='THERMO5_V16_POWER_COMPLETE'
        execute(['pt_shell','-f',script],p,p/'pt.log')
        if mark not in (p/'pt.log').read_text():raise RuntimeError(p)
        print(scope,variant,scene,'POWER COMPLETE',flush=True)
    products={'netlist_sha256':digest(netlist),'artifacts':{str(p.relative_to(result_root)):digest(p) for p in result_root.rglob('*') if p.is_file() and p.suffix in ('.rpt','.json')},'saif_files':{str(p.relative_to(out)):digest(p) for p in a.glob('*.saif')}}
    if timed_sensitivity:products['sdf_sha256']=digest(sdf)
    products.update(routed_inputs)
    (result_root/'products.json').write_text(json.dumps(products,indent=2))
if __name__=='__main__':
    out=Path(sys.argv[1]).resolve()
    scope,variant=sys.argv[2:4]
    timed_sensitivity=len(sys.argv)>4 and sys.argv[4]=='--timed-sensitivity'
    postroute=Path(sys.argv[4]).resolve() if len(sys.argv)>4 and not timed_sensitivity else None
    locks=out/'.scope_locks';locks.mkdir(parents=True,exist_ok=True)
    suffix='.timed_sensitivity' if timed_sensitivity else f'.{postroute.name}' if postroute else ''
    with (locks/f'power.{scope}.{variant}{suffix}.lock').open('a') as lock:
        fcntl.flock(lock,fcntl.LOCK_EX)
        main(out,scope,variant,postroute,timed_sensitivity)
