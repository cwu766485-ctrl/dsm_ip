"""Follow completed project-SDC analyses and run independent fanout ECOs."""
import csv
import subprocess
import sys
import time
from pathlib import Path
from run import ROOT, VARIANTS
sys.path.insert(0,str(ROOT/'asic/v21'))
from fanout import measured_violations


def main(out,project_pid):
    ledger=out/'eco_status.csv'
    with ledger.open('x') as f:csv.writer(f).writerow(['scope','variant','stage','exit','evidence'])
    pending={(s,v) for s in ('four','top') for v in VARIANTS}
    def record(scope,variant,stage,command):
        log=out/f'eco_{scope}_{variant}_{stage}.log'
        with log.open('w') as f:rc=subprocess.run([str(x) for x in command],cwd=ROOT,stdout=f,stderr=subprocess.STDOUT).returncode
        with ledger.open('a') as f:csv.writer(f).writerow([scope,variant,stage,rc,str(log)])
        return rc
    while pending:
        for scope,variant in sorted(pending):
            reports=list((out/'pt_project_sdc'/scope/variant).glob('*/products.json'))
            if len(reports)!=5:continue
            pending.remove((scope,variant))
            if not measured_violations(out,scope,variant):
                with ledger.open('a') as f:csv.writer(f).writerow([scope,variant,'no_fanout_violations',0,'Five current project SDC corners'])
                continue
            if record(scope,variant,'repair',[sys.executable,ROOT/'asic/v21/fanout.py',out,scope,variant]):continue
            repaired=variant+'_eco'
            for stage in ('sta','sta_project','lec'):
                record(scope,repaired,stage,[sys.executable,ROOT/'asic/v21/flow.py',stage,out,scope,repaired])
            if (out/'fm'/scope/repaired/'products.json').is_file():
                gls=record(scope,repaired,'gls',[sys.executable,ROOT/'asic/v21/gls.py',out,scope,repaired])
                if not gls or (out/'gls'/scope/repaired/'functional_products.json').is_file():
                    record(scope,repaired,'power',[sys.executable,ROOT/'asic/v21/power.py',out,scope,repaired])
                    if scope=='four' and (out/'power'/scope/repaired/'products.json').is_file():
                        record(scope,repaired,'sensitivity',[sys.executable,ROOT/'asic/v21/power_sensitivity.py',out,repaired])
        if not Path(f'/proc/{project_pid}').exists():break
        if pending:time.sleep(30)
    with ledger.open('a') as f:
        for scope,variant in sorted(pending):csv.writer(f).writerow([scope,variant,'BLOCKED','NA','Five-corner project SDC incomplete'])


if __name__=='__main__':main(Path(sys.argv[1]).resolve(),int(sys.argv[2]))
