"""Analyze each final map under the original project signoff SDC separately."""
import csv,subprocess,sys,time
from pathlib import Path
from run import ROOT,VARIANTS

def main(out,pid):
    seen={('single','A0'),('single','G8')};ledger=out/'project_all_status.csv'
    with ledger.open('w') as f:csv.writer(f).writerow(['scope','variant','exit','log'])
    while True:
        status=out/'next_status.csv';rows={x[0]:int(x[1]) for x in csv.reader(status.open()) if len(x)==2} if status.exists() else {};pending=False
        for v in VARIANTS:
            for scope in ('single','four','top'):
                key=(scope,v)
                if key in seen:continue
                mark=f'synth_{scope}_{v}'
                if mark not in rows:pending=True;continue
                seen.add(key)
                if rows[mark]:continue
                log=out/f'project_sta_{scope}_{v}.log'
                with log.open('w') as f:rc=subprocess.run([sys.executable,str(ROOT/'asic/v21/flow.py'),'sta_project',str(out),scope,v],cwd=ROOT,stdout=f,stderr=subprocess.STDOUT).returncode
                with ledger.open('a') as f:csv.writer(f).writerow([scope,v,rc,str(log)])
                print(scope,v,rc,flush=True)
        if not pending or not Path(f'/proc/{pid}').exists():break
        time.sleep(30)
if __name__=='__main__':main(Path(sys.argv[1]).resolve(),int(sys.argv[2]))
