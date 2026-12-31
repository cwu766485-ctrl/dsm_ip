"""Three frozen, independently captured four-plane activity sensitivity cases."""
import csv,json,os,re,sys,subprocess
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools/v21'))
from run import ROOT,execute,digest
CASES=('b20_r4500_s2013_g16384','b20_r6500_s2010_g16384','b100_r2800_s2001_g16384')

def main(out,variant):
    scope='four';a=out/'gate_activity'/variant;d=out/'synthesis'/scope/variant;result=out/'power'/scope/variant/'products.json';meta=json.loads(result.read_text())
    if digest(d/'netlist/design.v')!=meta['netlist_sha256']:raise RuntimeError('Gate activity mapping changed')
    lib=next(Path('/home/ray/pdk/TSMC28/standard_cell_rvt').rglob('tcbn28hpcplusbwp7t40p140tt0p9v25c.db'))
    for name in CASES:
        p=out/'power_sensitivity'/variant/name;p.mkdir(parents=True,exist_ok=True);src=out/'comm/A0'/name;dr=list(csv.DictReader((src/'d1_packed.csv').open()));pr=list(csv.DictReader((src/'d4_packed.csv').open()));vec=p/'vectors'
        for axis in ('i','q'):(p/f'vectors_{axis}.mem').write_text(''.join(r[axis]+'\n' for r in dr))
        (p/'vectors_p.mem').write_text(''.join(''.join(r[f'p{b}'] for b in reversed(range(4)))+'\n' for r in pr))
        fsdb=p/'activity.fsdb';saif=p/'activity.saif';log=p/'sim.log'
        retry_saif=p/'activity_retry.saif'
        complete=p/'window.json'
        if complete.is_file():
            record=json.loads(complete.read_text())
            if record['netlist_sha256']==meta['netlist_sha256'] and record['input_sha256']==digest(src/'d1_packed.csv') and record['output_sha256']==digest(src/'d4_packed.csv') and any(f.is_file() and digest(f)==record['saif_sha256'] for f in (saif,retry_saif)) and (p/'pt.log').is_file() and 'V21_POWER_COMPLETE' in (p/'pt.log').read_text():continue
            raise RuntimeError(f'Existing sensitivity manifest mismatch {p}')
        if retry_saif.is_file() and (p/'convert_retry.exit').read_text().strip()=='0' and log.is_file():
            saif=retry_saif
        else:
            if log.exists():
                sim_record=p/'sim.json'
                if not (sim_record.is_file() and fsdb.is_file() and fsdb.stat().st_size>0):raise RuntimeError(f'Existing incomplete activity attempt {p}')
                recorded=json.loads(sim_record.read_text())
                if recorded['exit']!=0 or recorded['log_sha256']!=digest(log) or str(a/'simv') not in recorded['command'] or f'+VEC={vec}' not in recorded['command']:raise RuntimeError(f'Unverified resumed FSDB {p}')
            else:execute([a/'simv',f'+WORDS={len(dr)}','+DUTY=100',f'+VEC={vec}',f'+FSDB={fsdb}'],p,log)
        s=log.read_text()
        if 'V21_GATE_PASS' not in s or 'Fatal:' in s:raise RuntimeError(log)
        start=re.search(r'V21_ACTIVITY_START time=(\d+) checked=(\d+)',s);end=re.search(r'V21_ACTIVITY_STOP time=(\d+) checked=(\d+)',s);begin,stop=int(start[1]),int(end[1]);count=int(end[2])-int(start[2]);
        if not saif.is_file():
            try:execute(['fsdb2saif',fsdb,'-bt',f'{begin}fs','-et',f'{stop}fs','-o',saif,'-logdir',p/'convert'],p,p/'convert.log')
            except (RuntimeError,subprocess.TimeoutExpired):
                saif=retry_saif;execute(['fsdb2saif',fsdb,'-bt',f'{begin}fs','-et',f'{stop}fs','-o',saif,'-logdir',p/'convert_retry'],p,p/'convert_retry.log');(p/'convert_retry.exit').write_text('0\n')
        if f'(DURATION {stop-begin})' not in saif.read_text():raise RuntimeError('SAIF window mismatch')
        os.environ.update(V21_PWR_TOP=(d/'top.txt').read_text().strip(),V21_PWR_NETLIST=str(d/'netlist/design.v'),V21_PWR_SDC=str(d/'netlist/design.sdc'),V21_PWR_DB=str(lib),V21_PWR_SAIF=str(saif),V21_PWR_OUT=str(p));execute(['pt_shell','-f',ROOT/'asic/v21/power_four.tcl'],p,p/'pt.log')
        if 'V21_POWER_COMPLETE' not in (p/'pt.log').read_text():raise RuntimeError(p)
        (p/'window.json').write_text(json.dumps({'input_sha256':digest(src/'d1_packed.csv'),'output_sha256':digest(src/'d4_packed.csv'),'duration_fs':stop-begin,'payload_words':count,'netlist_sha256':meta['netlist_sha256'],'saif_sha256':digest(saif)},indent=2));print(variant,name,'sensitivity complete',flush=True)
if __name__=='__main__':main(Path(sys.argv[1]).resolve(),sys.argv[2])
