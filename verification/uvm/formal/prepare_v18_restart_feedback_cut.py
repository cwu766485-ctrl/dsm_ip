#!/usr/bin/env python3
"""Generate proof-only copies with free inputs for all frontend feedback."""
from pathlib import Path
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
out = Path(sys.argv[1])
(out / "cut_wrapper.sv").write_text(wrapper)
(out / "cut_harness.sv").write_text(harness)
