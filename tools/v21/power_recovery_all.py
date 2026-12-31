"""Continue independent zero-delay activity when a timed GLS check remains open."""
import csv
import subprocess
import sys
import time
from pathlib import Path
from run import ROOT


def main(out,pid):
    ledger=out/'power_recovery_status.csv'
    with ledger.open('x') as f:csv.writer(f).writerow(['scope','variant','exit','evidence'])
    handled=set()
    while True:
        records=list(csv.DictReader((out/'postmap_status.csv').open()))
        for row in records:
            if row['stage']!='gls' or row['exit']=='0':continue
            scope,variant=row['scope'],row['variant'];key=(scope,variant)
            if key in handled:continue
            handled.add(key)
            if (out/'power'/scope/variant/'products.json').is_file():continue
            if not (out/'gls'/scope/variant/'functional_products.json').is_file():continue
            log=out/f'power_recovery_{scope}_{variant}.log'
            with log.open('w') as f:rc=subprocess.run([sys.executable,str(ROOT/'asic/v21/power.py'),str(out),scope,variant],cwd=ROOT,stdout=f,stderr=subprocess.STDOUT).returncode
            with ledger.open('a') as f:csv.writer(f).writerow([scope,variant,rc,str(log)])
        if not Path(f'/proc/{pid}').exists():break
        time.sleep(30)


if __name__=='__main__':main(Path(sys.argv[1]).resolve(),int(sys.argv[2]))
