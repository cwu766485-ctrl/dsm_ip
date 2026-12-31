"""Analyze a completed physical checkpoint without modifying its design library."""
import os
import sys
from pathlib import Path
from run import ROOT, execute
from physical import CORNERS


def main(d,mapped):
    pdk=Path('/home/ray/pdk/TSMC28/standard_cell_rvt')
    top=(mapped/'top.txt').read_text().strip()
    os.environ.update(V21_POST_TOP=top,V21_POST_NETLIST=str(d/'postroute.v'),V21_POST_SDC=str(d/'postroute.sdc'),V21_POST_REF=str(mapped/'netlist/design.v'))
    errors=[]
    for corner in CORNERS:
        try:
            q=d/'postroute_pt'/corner;q.mkdir(parents=True)
            spef=list(d.glob(f'postroute_{corner}.*.spef'))
            if len(spef)!=1:raise RuntimeError('No unique extracted SPEF')
            db=next(pdk.rglob(f'tcbn28hpcplusbwp7t40p140{corner}.db'))
            os.environ.update(V21_POST_OUT=str(q),V21_POST_DB=str(db),V21_POST_SPEF=str(spef[0]))
            execute(['pt_shell','-f',ROOT/'asic/v21/postroute_pt.tcl'],q,q/'pt.log')
            if 'V21_POSTROUTE_PT_COMPLETE' not in (q/'pt.log').read_text():raise RuntimeError('PT completion marker missing')
        except Exception as error:errors.append(f'{corner}: {error}')
    try:
        fm=d/'postroute_fm';fm.mkdir();db=next(pdk.rglob('tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db'))
        svf=d/'apr.svf'
        if not svf.is_file():svf=next(d.glob('default*.svf'))
        os.environ.update(V21_POST_FM_OUT=str(fm),V21_POST_DB=str(db),V21_APR_SVF=str(svf))
        execute(['fm_shell','-f',ROOT/'asic/v21/postroute_fm.tcl'],fm,fm/'fm.log')
        if 'V21_POSTROUTE_FM_PASS' not in (fm/'fm.log').read_text():raise RuntimeError('Gate-to-gate LEC marker missing')
    except Exception as error:errors.append(str(error))
    (d/'diagnostic_errors.txt').write_text('\n'.join(errors)+'\n')
    if errors:raise RuntimeError(errors)


if __name__=='__main__':main(Path(sys.argv[1]).resolve(),Path(sys.argv[2]).resolve())
