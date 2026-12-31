"""Run actual targeted path reports with the original project-SDC analysis profile."""
import os
import sys
import json
from pathlib import Path
from run import ROOT, execute, digest


def main(out,scope,variant):
    mapped=out/'synthesis'/scope/variant
    lib=next(Path('/home/ray/pdk/TSMC28/standard_cell_rvt').rglob('tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db')).parent
    for corner in ('ssg0p81vm40c','ffg0p99vm40c'):
        d=out/'targeted'/scope/variant/corner
        sdc=ROOT/'asic/constraints/thermo5_asic_tx_top.sdc' if scope=='top' else mapped/'netlist/project_signoff.sdc'
        db=lib/f'tcbn28hpcplusbwp7t40p140{corner}.db'
        manifest=dict(netlist=digest(mapped/'netlist/design.v'),sdc=digest(sdc),db=digest(db),script=digest(ROOT/'asic/v21/targeted.tcl'))
        if d.exists():
            result=d/'products.json'
            if result.is_file() and json.loads((d/'source_manifest.json').read_text())==manifest and all((d/n).is_file() and digest(d/n)==h for n,h in json.loads(result.read_text()).items()):continue
            raise RuntimeError(f'Existing unverified targeted attempt: {d}')
        d.mkdir(parents=True);(d/'source_manifest.json').write_text(json.dumps(manifest,indent=2))
        os.environ.update(V21_TARGET_OUT=str(d),V21_TARGET_VARIANT=variant.removesuffix('_eco'),V21_TARGET_DB=str(db),V21_TARGET_TOP=(mapped/'top.txt').read_text().strip(),V21_TARGET_NETLIST=str(mapped/'netlist/design.v'),V21_TARGET_SDC=str(sdc))
        execute(['pt_shell','-f',ROOT/'asic/v21/targeted.tcl'],d,d/'pt.log')
        if 'V21_TARGET_COMPLETE' not in (d/'pt.log').read_text():raise RuntimeError(d)
        (d/'products.json').write_text(json.dumps({p.name:digest(p) for p in d.iterdir() if p.is_file() and p.suffix in ('.rpt','.log','.txt')},indent=2))


if __name__=='__main__':main(Path(sys.argv[1]).resolve(),sys.argv[2],sys.argv[3])
