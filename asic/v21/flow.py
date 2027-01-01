"""Run native mapped variants with the frozen, common synthesis constraints."""
import os
import re
import fcntl
from pathlib import Path
import sys
import json
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools/v21'))
from run import ROOT,VARIANTS,execute,digest
CORNERS=('ssg0p81vm40c','ssg0p81v125c','ffg0p99vm40c','ffg0p99v125c','tt0p9v25c')

def files(path):
    for line in path.read_text().splitlines():
        line=line.strip()
        if line.startswith('-f '):yield from files(ROOT/line.split()[1])
        elif line and not line.startswith('#'):yield line

def main(stage,out,scope,variant):
    impl=VARIANTS[variant.removesuffix('_eco')]; d=out/'synthesis'/scope/variant
    lib=next(Path(os.environ.get("V21_PDK_ROOT", Path.home() / "pdk/TSMC28/standard_cell_rvt")).rglob('tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db')).parent
    os.environ.update(V21_ROOT=str(ROOT),V21_SCOPE=scope,V21_VARIANT=variant,V21_IMPL=str(impl),V21_LIB=str(lib),V21_OUT=str(d))
    hold = os.environ.get('V22_DPD_IDLE_HOLD')
    if hold is not None and (scope != 'top' or hold not in ('0', '1')):
        raise ValueError('V22_DPD_IDLE_HOLD must be 0 or 1 for top scope')
    active = os.environ.get('V24_DPD_ACTIVE_POWER')
    if active is not None and (scope != 'top' or active not in tuple('01234567')):
        raise ValueError('V24_DPD_ACTIVE_POWER must be an integer 0 through 7 for top scope')
    if stage=='synth':
        if scope=='top': source_files=list(files(ROOT/'filelists/ef1_asic.f'))
        else:
            source_files=list(files(ROOT/'filelists/ef1_backend.f'))
            if scope=='single':source_files=[n for n in source_files if 'tid32_thermo5_fs4_multipa_tx' not in n]
        manifest={'scope':scope,'variant':variant,'EF1_IMPL':impl,'sources':{n:digest(ROOT/n) for n in source_files},'sdc':digest(ROOT/'asic/constraints/thermo5_asic_tx_top.sdc'),'tcl':digest(ROOT/'asic/v21/synth.tcl'),'library_sha256':{n:digest(lib/n) for n in ('tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db','tcbn28hpcplusbwp7t40p140ffg0p99vm40c.db')}}
        if hold is not None: manifest['DPD_IDLE_HOLD'] = int(hold)
        if active is not None: manifest['DPD_ACTIVE_POWER'] = int(active)
        if d.exists():
            check=d/'products.json';source_manifest=d/'source_manifest.json'
            if check.is_file() and source_manifest.is_file() and json.loads(source_manifest.read_text())==manifest and all((d/n).is_file() and digest(d/n)==h for n,h in json.loads(check.read_text()).items()) and 'V21_SYNTH_COMPLETE' in (d/'dc.log').read_text():
                print('VERIFIED_SAME_RUN_REUSE',scope,variant,flush=True);return
            raise RuntimeError(f'Existing unverified synthesis attempt: {d}')
        d.mkdir(parents=True);fl=d/'sources.f';fl.write_text('\n'.join(source_files)+'\n');os.environ['V21_FILELIST']=str(fl)
        (d/'source_manifest.json').write_text(json.dumps(manifest,indent=2))
        execute(['dc_shell','-f',ROOT/'asic/v21/synth.tcl'],d,d/'dc.log')
        if 'V21_SYNTH_COMPLETE' not in (d/'dc.log').read_text() or not (d/'netlist/design.v').is_file():raise RuntimeError(d)
        (d/'products.json').write_text(json.dumps({n:digest(d/n) for n in ('dc.log','netlist/design.v','netlist/design.sdc','netlist/design.svf','reports/post_repair_area.rpt','top.txt')},indent=2))
    elif stage in ('sta','sta_project'):
        profile='pt' if stage=='sta' else 'pt_project_sdc'
        sdc=d/'netlist/design.sdc'
        if stage=='sta_project':
            if scope=='top':sdc=ROOT/'asic/constraints/thermo5_asic_tx_top.sdc'
            else:
                # Preserve the exact mapped design's resolved port delays; restore the
                # historical boundary signoff values in a separate analysis profile.
                text=sdc.read_text()
                for old,new in ((r'set_max_fanout 24 ', 'set_max_fanout 32 '),(r'set_max_transition 0\.2 ', 'set_max_transition 0.25 '),(r'set_clock_uncertainty -setup 0\.45 ', 'set_clock_uncertainty -setup 0.15 '),(r'set_clock_uncertainty -hold 0\.08 ', 'set_clock_uncertainty -hold 0.05 ')):
                    text,n=re.subn(old,new,text)
                    if n!=1:raise RuntimeError(f'Historical profile anchor {old} found {n} times')
                sdc=d/'netlist/project_signoff.sdc';sdc.write_text(text)
        for corner in CORNERS:
            p=out/profile/scope/variant/corner;db=lib/f'tcbn28hpcplusbwp7t40p140{corner}.db'
            manifest={'netlist':digest(d/'netlist/design.v'),'sdc':digest(sdc),'db':digest(db),'tcl':digest(ROOT/'asic/v21/pt.tcl'),'profile':profile}
            if p.exists():
                result=p/'products.json';source=p/'source_manifest.json'
                if result.is_file() and source.is_file() and json.loads(source.read_text())==manifest and all((p/n).is_file() and digest(p/n)==h for n,h in json.loads(result.read_text()).items()) and 'V21_PT_COMPLETE' in (p/'pt.log').read_text():
                    print('VERIFIED_SAME_RUN_REUSE',scope,variant,corner,profile,flush=True);continue
                raise RuntimeError(f'Existing unverified STA attempt: {p}')
            p.mkdir(parents=True);(p/'source_manifest.json').write_text(json.dumps(manifest,indent=2))
            os.environ.update(V21_PT_NETLIST=str(d/'netlist/design.v'),V21_PT_TOP=(d/'top.txt').read_text().strip(),V21_PT_SDC=str(sdc),V21_PT_SCOPE=scope,V21_PT_VARIANT=variant,V21_PT_ROOT=str(ROOT),V21_PT_CORNER=corner,V21_PT_DB=str(db),V21_PT_OUT=str(p))
            execute(['pt_shell','-f',ROOT/'asic/v21/pt.tcl'],p,p/'pt.log')
            if 'V21_PT_COMPLETE' not in (p/'pt.log').read_text():raise RuntimeError(p)
            (p/'products.json').write_text(json.dumps({n:digest(p/n) for n in ('pt.log','summary.txt','constraints.rpt','coverage.rpt','setup.rpt','hold.rpt')},indent=2))
    elif stage=='lec':
        p=out/'fm'/scope/variant
        if scope=='four':ref='tid32_thermo5_fs4_multipa_tx';params=f'W=16,CHANNELS=32,STEP=7168,TIDSM_ORDER=1,EF1_IMPL={impl}';source_files=list(files(ROOT/'filelists/ef1_backend.f'))
        else:ref='thermo5_asic_tx_top';params=f'DSM_ARCH=1,EF1_IMPL={impl}';source_files=list(files(ROOT/'filelists/ef1_asic.f'))
        if hold is not None: params += f',DPD_IDLE_HOLD={hold}'
        if active is not None: params += f',DPD_ACTIVE_POWER={active}'
        manifest={'netlist':digest(d/'netlist/design.v'),'svf':digest(d/'netlist/design.svf'),'sources':{n:digest(ROOT/n) for n in source_files},'params':params,'tcl':digest(ROOT/'asic/v21/fm.tcl')}
        if p.exists():
            check=p/'products.json';sm=p/'source_manifest.json'
            if check.is_file() and sm.is_file() and json.loads(sm.read_text())==manifest and all((p/n).is_file() and digest(p/n)==h for n,h in json.loads(check.read_text()).items()) and 'V21_FM_PASS' in (p/'fm.log').read_text():
                print('VERIFIED_SAME_RUN_REUSE',scope,variant,flush=True);return
            raise RuntimeError(f'Existing unverified LEC attempt: {p}')
        p.mkdir(parents=True);fl=p/'sources.f';fl.write_text('\n'.join(source_files)+'\n');(p/'source_manifest.json').write_text(json.dumps(manifest,indent=2))
        os.environ.update(V21_FM_OUT=str(p),V21_FM_DB=str(lib/'tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db'),V21_FM_SVF=str(d/'netlist/design.svf'),V21_FM_NETLIST=str(d/'netlist/design.v'),V21_FILELIST=str(fl),V21_FM_REF_TOP=ref,V21_FM_IMPL_TOP=(d/'top.txt').read_text().strip(),V21_FM_PARAMS=params)
        execute(['fm_shell','-f',ROOT/'asic/v21/fm.tcl'],p,p/'fm.log')
        if 'V21_FM_PASS' not in (p/'fm.log').read_text():raise RuntimeError(p)
        (p/'products.json').write_text(json.dumps({n:digest(p/n) for n in ('fm.log','status.rpt','guidance.rpt','unmatched.rpt','failing.rpt','aborted.rpt')},indent=2))
    else:raise ValueError(stage)

if __name__=='__main__':
    stage,scope,variant=sys.argv[1],sys.argv[3],sys.argv[4]
    out=Path(sys.argv[2]).resolve()
    locks=out/'.scope_locks'
    locks.mkdir(parents=True,exist_ok=True)
    # The main and priority campaigns may reach the same map simultaneously.
    # Serialize only duplicate work; completed manifests still control reuse.
    with (locks/f'{stage}.{scope}.{variant}.lock').open('a') as lock:
        fcntl.flock(lock,fcntl.LOCK_EX)
        main(stage,out,scope,variant)
