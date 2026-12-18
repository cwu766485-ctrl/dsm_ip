"""Replay the new STOP-while-stalled ordering using the frozen Gate 2 BFM."""
import argparse
import subprocess
import sys
from pathlib import Path


p = argparse.ArgumentParser(description=__doc__)
p.add_argument("sku", choices=("ef1", "mash11"))
p.add_argument("out", type=Path)
p.add_argument("--vivado", required=True, type=Path)
a = p.parse_args()
here = Path(__file__).resolve().parent
gate2 = here.parent / "gate2"
out = a.out.resolve()
out.mkdir(parents=True, exist_ok=False)
subprocess.run([sys.executable, str(here.parent / "gate1a/golden.py"), a.sku, str(out)], check=True)
tb = (gate2 / "tb_gate2.sv").read_text()
old = """    if (stall) axwrite(BOARD,12'h018,1);
    // STOP takes effect at the staged descriptor's TLAST.
    axwrite(DSM,12'h000,0);"""
new = """      if (stall) repeat (100) @(posedge core_clk);
      axwrite(DSM,12'h000,0);
      if (stall) begin
        wait_reg(DSM,12'h004,32'h10,32'h10);
        repeat (100) @(posedge core_clk);
        axwrite(BOARD,12'h018,1);
      end"""
if tb.count(old) != 1:
    raise ValueError("Frozen BFM drain sequence changed")
bench = out / "tb_gate3_order.sv"
tail = '''    $fclose(fd);
    $display("GATE2_BFM_PASS SKU=%0d captured=%0d",ARCH,count);'''
underflow = '''    // A complete descriptor with RUN held beyond TLAST starves the core.
    packet(0,16'h4000);
    axwrite(BOARD,12'h018,1);
    axwrite(DSM,12'h000,1);
    wait_reg(BOARD,12'h004,32'h1,32'h1);
    axwrite(BOARD,12'h01c,1);
    wait_reg(BOARD,12'h014,32'h1,1);
    wait_reg(BOARD,12'h004,32'hffffffff,0);
    $fclose(fd);
    $display("GATE2_BFM_PASS SKU=%0d captured=%0d",ARCH,count);'''
if tb.count(tail) != 1:
    raise ValueError("Frozen BFM completion changed")
bench.write_text(tb.replace(old, new).replace(tail, underflow), encoding="utf-8")
project = (gate2 / "project.tcl").read_text().replace(
    'set here [file dirname [file normalize [info script]]]', f'set here {{{gate2.as_posix()}}}')
project = project.replace('[file join $here tb_gate2.sv]', '{'+bench.as_posix()+'}')
script = out / "project.tcl"
script.write_text(project, encoding="utf-8")
with (out / "runner.log").open("w") as log:
    subprocess.run([str(a.vivado), "-mode", "batch", "-nojournal", "-log", str(out / "vivado.log"),
                    "-source", str(script), "-tclargs", a.sku, "sim", str(out)], cwd=out,
                   stdout=log, stderr=subprocess.STDOUT, check=True)
sim = out / "project/gate2.sim/sim_1/behav/xsim"
if "GATE2_BFM_PASS" not in (sim / "simulate.log").read_text(errors="replace"):
    raise ValueError("New drain ordering did not pass the BFM")
subprocess.run([sys.executable, str(gate2 / "compare.py"), a.sku, str(out),
                str(sim / "soc_capture.csv")], check=True)
print("GATE3_OFFLINE_DRAIN_ORDER_PASS", a.sku)
