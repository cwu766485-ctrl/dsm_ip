"""Exercise invalid selectors plus the preserved EF2/MASH11 product paths."""
import sys,json,re
from pathlib import Path
from run import ROOT, execute, TOP

def main(out):
    p=out/'compatibility';p.mkdir()
    # Invalid builds must compile and fail at elaborated run time with the exact guard.
    results=[]
    for i in range(4):
        d=p/f'invalid_{i}';d.mkdir();fl=['-f','filelists/mash11_asic.f','-f','filelists/ef1_backend.f'] if i==3 else ['-f','filelists/ef1_asic.f']
        execute(['vcs','-full64','-sverilog',*fl,'verification/v21/invalid_config.sv','-top','invalid_config',f'-pvalue+invalid_config.CASE_ID={i}',f'-Mdir={d}/csrc','-o',d/'simv'],ROOT,d/'compile.log')
        # VCS may exit zero for $fatal; inspect actual elaboration guard.
        import subprocess
        with (d/'sim.log').open('w') as f:rc=subprocess.run([d/'simv'],cwd=d,stdout=f,stderr=subprocess.STDOUT).returncode
        text=(d/'sim.log').read_text();expected=['Invalid TIDSM_ORDER / EF1_IMPL configuration','Invalid TIDSM_ORDER / EF1_IMPL configuration','P2 requires a research build','EF1_IMPL requires the fixed EF1'][i]
        if expected not in text or 'INVALID_CONFIGURATION_SURVIVED' in text:raise RuntimeError(d)
        results.append({'case':i,'status':'DETECTED','exit':rc});print('invalid configuration',i,'DETECTED',flush=True)
    sys.path.insert(0,str(ROOT/'verification/regression'))
    from thermo5_regression_lib import vectors
    for name,arch,model in [('EF2',2,'tidsm'),('MASH11',3,'mash11')]:
        d=p/name;d.mkdir();vec,words,packet=vectors(d,'multi',130201,2,5120,model)
        execute(['make','-C',ROOT/'verification/uvm/sim','thermo5-vcs','THERMO5_CHECK_VECTORS=0','THERMO5_FIFO_IMPL=generic','THERMO5_CENTERED_CUBIC=1','THERMO5_LOW_POWER=0',f'THERMO5_OUT={d}','THERMO5_USE_AXIL=0','THERMO5_TIDSM_ORDER=2','THERMO5_STEP=5120','THERMO5_DPD_MAX_TAPS=1',f'THERMO5_TOP={TOP}',f'THERMO5_TOP_ARGS=-pvalue+{TOP}.DSM_ARCH={arch}',f'THERMO5_COV_HIER={ROOT}/verification/uvm/sim/dsm_v13_product_dut_coverage.hier'],ROOT,d/'build.log')
        execute([d/'simv','+UVM_TESTNAME=thermo5_sku_bittrue_test',f'+VEC_DIR={vec}','+ntb_random_seed=130201',f'+CORE_WORDS={words}','+STRESS_PA_READY'],d,d/'sim.log')
        text=(d/'sim.log').read_text();counts=[re.search(rf'^UVM_{k}\s*:\s*(\d+)\s*$',text,re.M) for k in ('ERROR','FATAL')]
        if not all(m and int(m[1])==0 for m in counts) or '_PASS' not in text:raise RuntimeError(d)
        results.append({'case':name,'status':'PASS'});print(name,'PASS',flush=True)
    (p/'results.json').write_text(json.dumps(results,indent=2))
if __name__=='__main__':main(Path(sys.argv[1]).resolve())
