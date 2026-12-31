"""Summarize measured power hierarchy and ICG activity without double-counting groups."""
import csv
import json
import re
import sys
from collections import Counter
from pathlib import Path


def scalar(path,pattern):
    if not path.is_file():return None
    m=re.search(pattern,path.read_text(errors='replace'),re.M)
    return float(m[1]) if m else None


def main(out):
    rows=[];groups=[]
    for p in sorted((out/'power').glob('*/*/*/power_summary.rpt')):
        scope,variant,scene=p.relative_to(out/'power').parts[:3]
        root=p.parent
        if not (root/'pt.log').is_file() or not re.search(r'V21_POWER_COMPLETE|THERMO5_V16_POWER_COMPLETE',(root/'pt.log').read_text()):continue
        actual=p.read_text();clock=re.search(r'^clock_network\s+([\deE.+-]+)\s+([\deE.+-]+)\s+([\deE.+-]+)\s+([\deE.+-]+)',actual,re.M)
        row=dict(scope=scope,variant=variant,scene=scene,clock_network_W=float(clock[4]) if clock else None,clock_network_excluding_register_pin_W=scalar(root/'clock_network_without_register_pin.rpt',r'^clock_network\s+[\deE.+-]+\s+[\deE.+-]+\s+[\deE.+-]+\s+([\deE.+-]+)'),out_of_range_ramps=scalar(root/'check_power.rpt',r'There are (\d+) out_of_range ramps'),evidence=str(root.relative_to(out)))
        if row['clock_network_W'] is not None and row['clock_network_excluding_register_pin_W'] is not None:row['register_clock_pin_W']=row['clock_network_W']-row['clock_network_excluding_register_pin_W']
        icg=root/'clock_activity.rpt'
        if icg.is_file():
            rates=[(m[1],float(m[2])) for m in re.finditer(r'^"([^\"]+)"\s+([\deE.+-]+)\s+\w+',icg.read_text(),re.M)]
            row.update(icg_count=len(rates),icg_toggling=sum(r>0 for _,r in rates),dpd_icg_count=sum('u_dpd' in name for name,_ in rates),dpd_icg_toggling=sum('u_dpd' in name and r>0 for name,r in rates))
        ramp_root=root
        ramp_activity=ramp_root/'ramp_affected_activity.rpt'
        if not ramp_activity.is_file() and (scope,variant,scene)==('top','G8','active_256qam'):
            ramp_root=out/'power_diagnostics/top_G8_active_ramp_power';ramp_activity=ramp_root/'ramp_affected_activity.rpt'
        if ramp_activity.is_file():
            pin_rates=[(m[1],float(m[2]),m[3]) for m in re.finditer(r'^"([^\"]+)"\s+([\deE.+-]+)\s+(\w+)',ramp_activity.read_text(),re.M)]
            row.update(ramp_resolved_pins=len(pin_rates),ramp_nonzero_toggle_pins=sum(rate>0 for _,rate,_ in pin_rates),ramp_pin_classes=json.dumps(Counter(name.rsplit('/',1)[-1] for name,_,_ in pin_rates),sort_keys=True),ramp_activity_sources=json.dumps(Counter(source for _,_,source in pin_rates),sort_keys=True),ramp_affected_cell_total_W=scalar(ramp_root/'ramp_affected_cell_power.rpt',r'^Totals \(\d+ cells\)\s+[\deE.+-]+\s+[\deE.+-]+\s+[\deE.+-]+\s+([\deE.+-]+)'),ramp_evidence=str(ramp_activity.relative_to(out)))
        rows.append(row)
        hierarchy=root/'power_hierarchy.rpt'
        if hierarchy.is_file():
            for line in hierarchy.open():
                m=re.match(r'^(\s*)([\w.\[\]/]+)\s+\([^)]*\)\s+([\deE.+-]+)\s+([\deE.+-]+)\s+([\deE.+-]+)\s+([\deE.+-]+)\s+([\d.]+)',line)
                if m and any(token in m[2] for token in ('g_memory_dpd','g_tidsm_product','g_interp1_centered','g_interp2_centered','u_cdc','u_cfg','u_rf_word_boundary','g_branch_')):
                    groups.append(dict(scope=scope,variant=variant,scene=scene,hierarchy_depth=len(m[1])//2,instance=m[2],internal_W=float(m[3]),switching_W=float(m[4]),leakage_W=float(m[5]),total_W=float(m[6]),percent=float(m[7]),evidence=str(hierarchy.relative_to(out))))
    for name,data in (('power_breakdown.csv',rows),('power_hierarchy_groups.csv',groups)):
        if data:
            keys=sorted(set().union(*(r.keys() for r in data)))
            with (out/name).open('w') as f:w=csv.DictWriter(f,keys);w.writeheader();w.writerows(data)


if __name__=='__main__':main(Path(sys.argv[1]).resolve())
