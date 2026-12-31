"""Run the existing structural goals on native A0 and G8 DUT instances."""
import os,sys
from pathlib import Path
from run import ROOT, VARIANTS, execute

def main(out):
    for v in ('A0','G8','K4','P2'):
        d=out/'lint'/v;d.mkdir(parents=True)
        s=(ROOT/'rtl/top/asic/thermo5_asic_tx_top.sv').read_text();ports=s.split(') (',1)[1].split('\n);',1)[0]
        # The wrapper has identical pins and instantiates the original source, with no DUT replacement.
        (d/'top.sv').write_text(f'module v21_lint_top ({ports}\n);\n  thermo5_asic_tx_top #(.DSM_ARCH(1),.EF1_IMPL({VARIANTS[v]})) dut(.*);\nendmodule\n')
        (d/'clocks.sgdc').write_text((ROOT/'asic/constraints/thermo5_asic_tx_top_struct.sgdc').read_text().replace('current_design thermo5_asic_tx_top','current_design v21_lint_top'))
        os.environ.update(V21_ROOT=str(ROOT),V21_LINT_OUT=str(d))
        execute(['sg_shell','-tcl',ROOT/'asic/v21/lint.tcl'],d,d/'spyglass.log')
        if 'V21_LINT_COMPLETE' not in (d/'spyglass.log').read_text():raise RuntimeError(d)
if __name__=='__main__':main(Path(sys.argv[1]).resolve())
