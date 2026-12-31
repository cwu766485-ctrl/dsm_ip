"""Analyze routed designs with the original project SDC guard values, preserving resolved physical constraints."""
import json
import os
import re
import sys
from pathlib import Path
from run import ROOT, digest, execute

CORNERS=('ssg0p81vm40c','ssg0p81v125c','ffg0p99vm40c','ffg0p99v125c','tt0p9v25c')


def main(folder):
    source=folder/'postroute.sdc'
    text=source.read_text()
    original=json.loads((folder/'source_manifest.json').read_text())
    scope=original['scope']
    source_root=folder.parents[3]/'synthesis'/scope/original['implementation']
    project_source=(ROOT/'asic/constraints/thermo5_asic_tx_top.sdc' if scope=='top' else source_root/'netlist/project_signoff.sdc')
    # The fixed DC guardband is an independent analysis profile. Restore
    # only the original project values while preserving ICC2-resolved I/O,
    # clock propagation, case analysis and timing exceptions.
    substitutions=((r'(?m)^set_clock_uncertainty -setup 0\.45(?=\s+\[get_clocks \{?core_clk\}?\])','set_clock_uncertainty -setup 0.15',1),
                   (r'(?m)^set_clock_uncertainty -hold 0\.08(?=\s+\[get_clocks \{?(?:s_axil_aclk|s_axis_aclk|core_clk)\}?\])','set_clock_uncertainty -hold 0.05',3 if scope=='top' else 1),
                   (r'(?m)^set_max_transition 0\.2(?=\s+\[current_design\])','set_max_transition 0.25',1))
    for pattern,replacement,count in substitutions:
        text,actual=re.subn(pattern,replacement,text)
        if actual!=count:raise RuntimeError(f'Unexpected resolved SDC anchor count {actual}: {pattern}')
    d=folder/'postroute_project_pt';d.mkdir()
    sdc=d/'project.sdc';sdc.write_text(text)
    script=ROOT/'asic/v21/postroute_pt.tcl'
    (d/'source_manifest.json').write_text(json.dumps(dict(source_sdc=digest(source),project_sdc=digest(sdc),netlist=digest(folder/'postroute.v'),script=digest(script),project_source=digest(project_source),fanout=32),indent=2))
    # ICC2 may write leaf modules first; physical source manifest binds the
    # architecture, so use the exported mapped top name rather than module order.
    top_name=(source_root/'top.txt').read_text().strip()
    for corner in CORNERS:
        p=d/corner;p.mkdir()
        spefs=list(folder.glob(f'postroute_{corner}.*.spef'))
        if len(spefs)!=1:raise RuntimeError(f'No unique extracted SPEF for {corner}')
        db=next(Path('/home/ray/pdk/TSMC28/standard_cell_rvt').rglob(f'tcbn28hpcplusbwp7t40p140{corner}.db'))
        os.environ.update(V21_POST_OUT=str(p),V21_POST_DB=str(db),V21_POST_NETLIST=str(folder/'postroute.v'),V21_POST_TOP=top_name,V21_POST_SDC=str(sdc),V21_POST_SPEF=str(spefs[0]),V21_POST_FANOUT='32')
        execute(['pt_shell','-f',script],p,p/'pt.log')
        if not re.search(r'^V21_POSTROUTE_PT_COMPLETE$',(p/'pt.log').read_text(),re.M):raise RuntimeError(p)


if __name__=='__main__':main(Path(sys.argv[1]).resolve())
