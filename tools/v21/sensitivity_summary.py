"""Compare independent gate-activity captures on the three frozen paired trajectories."""
import csv
import json
import re
import sys
from pathlib import Path


def main(out):
    rows=[];measurements={}
    for path in sorted((out/'power_sensitivity').glob('*/*/window.json')):
        variant,scene=path.relative_to(out/'power_sensitivity').parts[:2]
        window=json.loads(path.read_text());power=path.parent/'power_summary.rpt'
        if not power.is_file() or not (path.parent/'pt.log').is_file() or 'V21_POWER_COMPLETE' not in (path.parent/'pt.log').read_text():continue
        match=re.search(r'^Total Power\s*=\s*([\deE.+-]+)',power.read_text(),re.M)
        if not match:continue
        mw=float(match[1])*1000;n=window['payload_words'];energy=mw*window['duration_fs']/1e6/(64*n) if n else None
        measurements[variant,scene]=(window,mw,energy)
    for (variant,scene),(window,mw,energy) in measurements.items():
        baseline=measurements.get(('A0_eco',scene)) or measurements.get(('A0',scene));g8=measurements.get(('G8',scene))
        def same(other):return other and all(window[k]==other[0][k] for k in ('input_sha256','output_sha256','duration_fs','payload_words'))
        rows.append(dict(variant=variant,scene=scene,power_mW=mw,energy_pJ_position=energy,payload_words=window['payload_words'],duration_fs=window['duration_fs'],same_a0_window=bool(same(baseline)),same_g8_window=bool(same(g8)),improvement_vs_a0_pct=(100*(baseline[2]-energy)/baseline[2]) if same(baseline) and baseline[2] and energy is not None else None,g8_improvement_vs_this_pct=(100*(energy-g8[2])/energy) if same(g8) and energy and g8[2] is not None else None))
    if rows:
        with (out/'sensitivity_summary.csv').open('w') as f:w=csv.DictWriter(f,rows[0].keys());w.writeheader();w.writerows(rows)


if __name__=='__main__':main(Path(sys.argv[1]).resolve())
