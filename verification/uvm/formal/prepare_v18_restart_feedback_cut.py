#!/usr/bin/env python3
"""Generate proof-only copies with free inputs for all frontend feedback."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[3]
PORTS = """  input wire cut_ready,
  input wire [3:0] cut_valid,
  input wire cut_boundary,
"""
wrapper = (ROOT / "rtl/core/tid32_thermo5_axi_lite_axis_frontend_tx.sv").read_text()
harness = (ROOT / "verification/uvm/formal/thermo5_v18_restart_harness.sv").read_text()
start = "  tid32_thermo5_frontend_tx #("
assert wrapper.count(start) == 1
head, frontend = wrapper.split(start)
_, tail = frontend.split("\n  );", 1)
assert head.count(") (\n") == 1 and harness.count(") (\n") == 1
wrapper = head.replace(") (\n", ") (\n" + PORTS) + """  assign core_ready = cut_ready;
  assign pa_valid = cut_valid;
  assign dpd_config_boundary = cut_boundary;
  // PA data has no consumer in the restart harness or control wrapper.
  for (genvar plane=0; plane<4; plane++) assign pa_data[plane] = '0;
""" + tail
assert harness.count("  ) dut (\n") == 1
harness = harness.replace(") (\n", ") (\n" + PORTS).replace(
    "  ) dut (\n", "  ) dut (\n    .cut_ready, .cut_valid, .cut_boundary,\n")
options = set(sys.argv[2:])

def expose_feedback(signal):
    global wrapper, harness
    anchor = "  input wire cut_boundary,\n"
    wrapper = wrapper.replace(anchor, anchor + f"  input wire {signal},\n")
    harness = harness.replace(anchor, anchor + f"  input wire {signal},\n")
    harness = harness.replace(".cut_ready, .cut_valid, .cut_boundary,",
                              f".cut_ready, .cut_valid, .cut_boundary, .{signal},")


def replace_wrapper(pattern, replacement):
    global wrapper
    wrapper, count = re.subn(pattern, replacement, wrapper)
    if count != 1:
        raise ValueError(f"Expected one native wrapper match for {pattern}")


if options & {"--free-drain", "--guarded-drain", "--fifo-drain"}:
    predicate = "cut_drain"
    if "--guarded-drain" in options or "--fifo-drain" in options:
        predicate += " && ingress_closed_c3"
    if "--fifo-drain" in options:
        predicate += " && u_cdc.fifo_rd_empty"
    replace_wrapper(r"wire logic drain_complete = [^;]*;", f"wire logic drain_complete = {predicate};")
    expose_feedback("cut_drain")
if "--free-source-ready" in options:
    replace_wrapper(r"\.s_axis_tready\(cdc_s_ready\)", ".s_axis_tready()")
    replace_wrapper(r"logic cdc_s_ready,", "wire cdc_s_ready = cut_cdc_ready;\n  logic")
    expose_feedback("cut_cdc_ready")
if options:
    # The targets concern sampled control and storage state. Dropping the
    # AXIS stability assumption widens the model and drops payload history
    # retained only by that assumption.
    harness, count = re.subn(r"  as_stream_stable: assume property [^;]*;\n", "", harness)
    if count != 1:
        raise ValueError("Expected one native stream-stability assumption")
out = Path(sys.argv[1])
(out / "cut_wrapper.sv").write_text(wrapper)
(out / "cut_harness.sv").write_text(harness)
