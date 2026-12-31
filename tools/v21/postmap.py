"""Follow completed synthesis/LEC scopes and continue GLS, power and physical runs.

This driver monitors the specific existing implementation campaign. A failed
scope stays in the ledger and the other architectures continue independently.
"""
import csv,sys,time,subprocess,os,json
from pathlib import Path
from run import ROOT,VARIANTS

def main(out,pid):
    ledger=out/'postmap_status.csv'
    with ledger.open('w') as f:csv.writer(f).writerow(['stage','scope','variant','exit','evidence'])
    seen=set()
    def record(stage,scope,variant,cmd):
        log=out/f'postmap_{stage}_{scope}_{variant}.log'
        with log.open('w') as f:rc=subprocess.run([str(x) for x in cmd],cwd=ROOT,stdout=f,stderr=subprocess.STDOUT).returncode
        with ledger.open('a') as f:csv.writer(f).writerow([stage,scope,variant,rc,str(log)])
        print(stage,scope,variant,rc,flush=True);return rc
    while True:
        pending=False
        for v in VARIANTS:
            for scope in ('four','top'):
                key=(scope,v)
                if key in seen:continue
                p=out/'fm'/scope/v/'fm.log';status=out/'next_status.csv'
                rows={x[0]:int(x[1]) for x in csv.reader(status.open()) if len(x)==2} if status.exists() else {}
                name=f'lec_{scope}_{v}'
                if name not in rows:pending=True;continue
                seen.add(key)
                if rows[name] or not p.is_file() or 'V21_FM_PASS' not in p.read_text(errors='replace'):
                    with ledger.open('a') as f:csv.writer(f).writerow(['gls_power',scope,v,'BLOCKED','LEC has no passing marker'])
                    continue
                gls_rc=record('gls',scope,v,[sys.executable,ROOT/'asic/v21/gls.py',out,scope,v])
                # A failed timed GLS remains a hard gate; zero-delay activity is independently measurable.
                if not gls_rc or (out/'gls'/scope/v/'functional_products.json').is_file():
                    record('power',scope,v,[sys.executable,ROOT/'asic/v21/power.py',out,scope,v])
        if not pending:break
        if not Path(f'/proc/{pid}').exists():break
        time.sleep(30)
    # Physical probes and experiments require the current selected mapped top.
    for v in VARIANTS:
        p=out/'fm/top'/v/'fm.log'
        if p.is_file() and 'V21_FM_PASS' in p.read_text(errors='replace'):
            record('physical','top',v,[sys.executable,ROOT/'tools/v21/physical.py',out,v,'top'])
    record('report','all','all',[sys.executable,ROOT/'tools/v21/run.py','--phase','report','--out',out])
    record('pack','all','all',[sys.executable,ROOT/'tools/v21/run.py','--phase','pack','--out',out])

if __name__=='__main__':main(Path(sys.argv[1]).resolve(),int(sys.argv[2]))
