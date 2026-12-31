"""Export an independent TT activity SDF from the exact current top map."""
import json
import os
import sys
from pathlib import Path
from run import ROOT, digest, execute


def main(out,variant):
    mapped=out/'synthesis/top'/variant
    prior=out/'pt/top'/variant/'tt0p9v25c'
    source=prior/'source_manifest.json'
    if not (prior/'products.json').is_file():raise RuntimeError('Completed TT STA evidence is required')
    db=next(Path('/home/ray/pdk/TSMC28/standard_cell_rvt').rglob('tcbn28hpcplusbwp7t40p140tt0p9v25c.db'))
    netlist=mapped/'netlist/design.v';sdc=mapped/'netlist/design.sdc'
    actual={'netlist':digest(netlist),'sdc':digest(sdc),'db':digest(db)}
    previous=json.loads(source.read_text())
    if any(previous[k]!=v for k,v in actual.items()):raise RuntimeError('TT STA source differs')
    d=out/'timed_sdf/top'/variant;d.mkdir(parents=True)
    script=ROOT/'asic/v21/sdf_export.tcl'
    (d/'source_manifest.json').write_text(json.dumps(dict(**actual,script=digest(script),prior_summary_sha256=digest(prior/'summary.txt')),indent=2))
    os.environ.update(V21_SDF_OUT=str(d),V21_SDF_DB=str(db),V21_SDF_NETLIST=str(netlist),V21_SDF_SDC=str(sdc),V21_SDF_TOP=(mapped/'top.txt').read_text().strip())
    execute(['pt_shell','-f',script],d,d/'pt.log')
    if 'V21_SDF_READY' not in (d/'pt.log').read_text() or not (d/'delay.sdf').is_file():raise RuntimeError('SDF export did not complete')
    if (d/'summary.txt').read_bytes()!=(prior/'summary.txt').read_bytes():raise RuntimeError('TT export timing differs from the completed TT STA')
    (d/'products.json').write_text(json.dumps({n:digest(d/n) for n in ('delay.sdf','summary.txt','pt.log')},indent=2))


if __name__=='__main__':main(Path(sys.argv[1]).resolve(),sys.argv[2])
