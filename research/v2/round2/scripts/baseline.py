"""Run the pinned EF1 subset on the existing product UVM entry points."""
import argparse,csv,json,os,re,subprocess,sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[4]
SRC=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'verification/regression'))
from thermo5_regression_lib import vectors,digest,COVERAGE,SIM,TOP

def build(run,mode,probe,where=None):
    out=where or run/(f'build_probe{mode}' if probe else 'build_unprobed')
    if (out/'simv').exists(): return out
    out.mkdir(parents=True,exist_ok=True)
    cmd=['make','-C',str(SIM),'thermo5-vcs','THERMO5_CHECK_VECTORS=0','THERMO5_FIFO_IMPL=generic','THERMO5_CENTERED_CUBIC=1','THERMO5_LOW_POWER=0',f'THERMO5_OUT={out}',f'THERMO5_USE_AXIL={mode}','THERMO5_TIDSM_ORDER=1','THERMO5_STEP=7168','THERMO5_DPD_MAX_TAPS=1',f'THERMO5_TOP={TOP}',f'THERMO5_TOP_ARGS=-pvalue+{TOP}.DSM_ARCH=1',f'THERMO5_COV_HIER={SIM}/dsm_v13_product_dut_coverage.hier']
    if probe: cmd.append(f'THERMO5_EXTRA_SRCS={SRC}/rtl_probe/dsm_v20_probe.sv')
    (out/'build_command.json').write_text(json.dumps(cmd,indent=2))
    with (out/'build.log').open('w') as log: status=subprocess.run(cmd,cwd=ROOT,stdout=log,stderr=subprocess.STDOUT).returncode
    if status: raise RuntimeError(f'build {out}: {status}')
    return out

def run_case(run,row,build_dir,probe,folder):
    case=run/folder; case.mkdir(parents=True,exist_ok=False)
    data,words,packet=vectors(case,row['profile'],int(row['seed']),1,7168,'tidsm')
    args=[str(build_dir/'simv'),f"+UVM_TESTNAME={row['uvm_test']}",f'+VEC_DIR={data}',f"+ntb_random_seed={row['seed']}",f'+CORE_WORDS={words}']
    if row['profile'] in ('restart','drain','long','wide'):args.append(f'+PACKET_BEATS={packet}')
    args+=json.loads(row['extras_json'])+['-cm',COVERAGE,'-cm_dir',str(case/'case.vdb'),'-l',str(case/'sim.log')]
    if probe:args.append('+V20_CAPTURE')
    try:
        with (case/'console.log').open('w') as f: status=subprocess.run(args,cwd=case,stdout=f,stderr=subprocess.STDOUT,timeout=300).returncode
    except subprocess.TimeoutExpired: status=124
    log=(case/'sim.log').read_text(errors='replace') if (case/'sim.log').exists() else ''
    counts={kind:re.search(rf'^UVM_{kind}\s*:\s*(\d+)\s*$',log,re.M) for kind in ['ERROR','FATAL']}
    markers=sorted(set(re.findall(r'(?:THERMO5|DSM_V13)_[A-Z0-9_]+(?:PASS|OBSERVED)',log)))
    traces=list(case.glob('*.d1.csv'))
    ok=status==0 and all(v and int(v[1])==0 for v in counts.values()) and any(x.endswith('_PASS') for x in markers) and not re.search(r'^Error:|^Fatal:|DSM frame_start was not aligned',log,re.M) and (not probe or len(traces)==1 and traces[0].stat().st_size>300)
    record=dict(row,status='PASS' if ok else 'FAIL',exit=status,markers=markers,uvm_counts={k:int(v[1]) if v else None for k,v in counts.items()},vectors={p.name:digest(p) for p in sorted(data.glob('*.mem'))},command=args,case=str(case))
    (case/'result.json').write_text(json.dumps(record,indent=2)); print(row['id'],folder,record['status'],flush=True); return record

def main():
    p=argparse.ArgumentParser(); p.add_argument('run',type=Path);p.add_argument('--case');p.add_argument('--stage',choices=['unprobed','baseline','resume','replay'],default='baseline');p.add_argument('--suffix',default='');a=p.parse_args();run=a.run.resolve(); rows=list(csv.DictReader((run/'local_cases.csv').open()))
    if a.stage=='unprobed':run_case(run,rows[0],build(run,0,False),False,'R01_unprobed');return
    if a.stage=='baseline' and not (run/'R01_unprobed/result.json').exists():run_case(run,rows[0],build(run,0,False),False,'R01_unprobed')
    for row in rows:
        if a.case and row['id']!=a.case:continue
        name=row['id']+a.suffix
        if (run/name/'result.json').exists():continue
        if (run/name).exists():name+='-retry'
        try: b=build(run,int(row['axil']),True)
        except RuntimeError as e:print(e,flush=True);continue
        r=run_case(run,row,b,True,name)
        if row['id']=='R01' and a.stage=='baseline':
            base=json.loads((run/'R01_unprobed/result.json').read_text()); assert base['vectors']==r['vectors'] and base['status']==r['status']=='PASS',(base['status'],r['status']); assert base['markers']==r['markers']
if __name__=='__main__':main()
