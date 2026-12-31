import sys,json,csv,subprocess,re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[4];sys.path.insert(0,str(ROOT/'research/v2/round2/scripts'));from baseline import run_case,SIM,TOP
R2=ROOT/'runs/dsm_v20_round2/20261219-231112-e470bad-r2';CORE=ROOT/'research/v2/round2/sim/v20_prefix_core.sv'
def main(run,v):
 d=run/'uvm'/v;d.mkdir(parents=True);b=run/'bindings'/v
 rows=list(csv.DictReader((R2/'local_cases.csv').open()));priority=['R01','R02','R04','R11','R13','R15'];rows.sort(key=lambda r:priority.index(r['id']) if r['id'] in priority else 6+int(r['id'][1:]));builds={}
 for row in rows:
  mode=int(row['axil']);out=d/f'build{mode}'
  if mode not in builds:
   out.mkdir();cmd=['make','-C',str(SIM),'thermo5-vcs','THERMO5_CHECK_VECTORS=0','THERMO5_FIFO_IMPL=generic','THERMO5_CENTERED_CUBIC=1','THERMO5_LOW_POWER=0',f'THERMO5_OUT={out}',f'THERMO5_USE_AXIL={mode}','THERMO5_TIDSM_ORDER=1','THERMO5_STEP=7168','THERMO5_DPD_MAX_TAPS=1',f'THERMO5_TOP={TOP}',f'THERMO5_TOP_ARGS=-pvalue+{TOP}.DSM_ARCH=1',f'THERMO5_COV_HIER={SIM}/dsm_v13_product_dut_coverage.hier',f'THERMO5_FILELIST={b}/uvm.f',f'THERMO5_EXTRA_SRCS={CORE} {b}/probe.sv' if v!='A0' else f'THERMO5_EXTRA_SRCS={b}/probe.sv'];(out/'command.json').write_text(json.dumps(cmd))
   with (out/'build.log').open('w') as log:rc=subprocess.run(cmd,cwd=ROOT,stdout=log,stderr=subprocess.STDOUT).returncode
   assert rc==0,(v,mode,'compile');builds[mode]=out
  res=run_case(d,row,out,True,row['id'])
  if v!='A0':
   log=(d/row['id']/'sim.log').read_text();assert 'V21_SHADOW words=' in log and log.count('V21_CANDIDATE ')==4 and 'V21_DIFF' not in log
  assert res['status']=='PASS',(v,row['id'])
if __name__=='__main__':main(Path(sys.argv[1]),sys.argv[2])
