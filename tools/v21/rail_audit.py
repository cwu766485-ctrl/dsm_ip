"""Check that every initially mapped cell exposes 0.10 um row-boundary PG rails."""
import collections
import json
import re
import sys
from pathlib import Path
from run import digest


def main(netlist, output):
    lef=next(Path('/home/ray/pdk/TSMC28/standard_cell_rvt').rglob('*.lef'))
    text=lef.read_text();net=netlist.read_text()
    used=set(re.findall(r'^\s+(\w+BWP7T40P140)\s+\S+\s*\(',net,re.M))
    found={}
    for macro in re.finditer(r'(?ms)^MACRO\s+(\S+)\s*\n(.*?)^END\s+\1\s*$',text):
        if macro[1] not in used:continue
        found[macro[1]]={}
        for pin,center in [('VDD',0.7),('VSS',0.0)]:
            shape=re.search(r'(?ms)^\s*PIN\s+'+pin+r'\s*\n(.*?)^\s*END\s+'+pin+r'\s*$',macro[2]);count=0
            if shape:
                for rect in re.finditer(r'RECT\s+(-?[\d.]+)\s+(-?[\d.]+)\s+(-?[\d.]+)\s+(-?[\d.]+)',shape[1]):
                    _,low,_,high=map(float,rect.groups())
                    if abs(high-low-0.1)<1e-6 and abs((high+low)/2-center)<1e-6:count+=1
            found[macro[1]][pin]=count
    missing=sorted(used-set(found)) + sorted(cell for cell,pins in found.items() if not all(pins.values()))
    output.write_text(json.dumps(dict(netlist_sha256=digest(netlist),lef_sha256=digest(lef),mapped_types=len(used),verified_types=len(used)-len(missing),rail_width_um=0.10,missing=missing),indent=2))
    if not used or missing:raise RuntimeError(f'Row boundary PG rails not verified: {missing}')


if __name__=='__main__':main(Path(sys.argv[1]),Path(sys.argv[2]))
