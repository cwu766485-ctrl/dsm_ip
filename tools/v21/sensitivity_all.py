"""Follow the completed four-plane activity runs and capture paired sensitivity vectors."""
import csv
import subprocess
import sys
import time
from pathlib import Path
from run import ROOT, VARIANTS


def main(out, mapping_pid):
    ledger = out / 'sensitivity_all_status.csv'
    with ledger.open('x') as f:
        csv.writer(f).writerow(['variant', 'exit', 'evidence'])
    pending = set(VARIANTS)
    while pending:
        for variant in tuple(pending):
            result = out / 'power' / 'four' / variant / 'products.json'
            if not result.is_file():
                continue
            windows = list((out / 'power_sensitivity' / variant).glob('*/window.json'))
            log = out / f'sensitivity_all_{variant}.log'
            if len(windows) == 3:
                code = 0
                log.write_text('Three completed existing sensitivity windows.\n')
            else:
                with log.open('w') as f:
                    code = subprocess.run([sys.executable, str(ROOT / 'asic/v21/power_sensitivity.py'), str(out), variant], cwd=ROOT, stdout=f, stderr=subprocess.STDOUT).returncode
            with ledger.open('a') as f:
                csv.writer(f).writerow([variant, code, str(log)])
            pending.remove(variant)
        if not Path(f'/proc/{mapping_pid}').exists():
            break
        if pending:
            time.sleep(30)
    with ledger.open('a') as f:
        for variant in sorted(pending):
            csv.writer(f).writerow([variant, 'BLOCKED', 'No completed four-plane activity manifest'])


if __name__ == '__main__':
    main(Path(sys.argv[1]).resolve(), int(sys.argv[2]))
