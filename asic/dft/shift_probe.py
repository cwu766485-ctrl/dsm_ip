#!/usr/bin/env python3
"""Generate a capture-free scan shift testbench from a verified DC export."""

import argparse
import re
from pathlib import Path

from verify_scan import CLOCKS, scan_chains

TEST_HIGH = {
    "core_aresetn", "s_axil_aresetn", "s_axis_aresetn",
    "scan_enable", "test_reset_disable", "test_se",
}
TOP = "thermo5_asic_tx_top"


def generate(scan_dir: Path) -> str:
    chains = scan_chains(scan_dir / "scan.spf")
    netlist = (scan_dir / "scan.v").read_text()
    top_match = re.search(rf"(?ms)^[ \t]*module {TOP}\b(.*?)^[ \t]*endmodule\b", netlist)
    if top_match is None:
        raise ValueError(f"Missing top module {TOP}")
    inputs = re.findall(r"(?m)^\s*input\s+(?:\[[\d:\s]+\]\s+)?([^;]+);", top_match[1])
    pins = {pin.strip() for declaration in inputs for pin in declaration.split(",")}
    required_inputs = CLOCKS | TEST_HIGH | {chain["ScanIn"] for chain in chains}
    if not required_inputs <= pins:
        raise ValueError(f"Missing probe inputs: {sorted(required_inputs - pins)}")
    connections = dict.fromkeys(sorted(pins), "'0")
    for pin in CLOCKS:
        connections[pin] = "clk"
    for pin in TEST_HIGH:
        connections[pin] = "1'b1"
    for index, chain in enumerate(chains):
        connections[chain["ScanIn"]] = f"si[{index}]"
        connections[chain["ScanOut"]] = f"so[{index}]"
    # DC omits ScanInversion for a noninverting chain.
    inversions = dict(re.findall(
        r'(?ms)^[ \t]*ScanChain\s+"?(\w+)"?\s*\{[^{}]*?\bScanInversion\s+(\d+)\s*;',
        (scan_dir / "scan.spf").read_text(),
    ))
    if any(value not in {"0", "1"} for value in inversions.values()):
        raise ValueError("ScanInversion must be zero or one")
    ports = ",\n    ".join(f".{pin}({value})" for pin, value in connections.items())
    lengths = ", ".join(str(chain["ScanLength"]) for chain in chains)
    chain_names = ", ".join(f'"{chain["name"]}"' for chain in chains)
    inverted = ", ".join(f"1'b{inversions.get(chain['name'], '0')}" for chain in chains)
    return f"""\x60timescale 1ns/1ps
module shift_tb;
  localparam int CHAINS = {len(chains)};
  localparam int LENGTHS [CHAINS] = '{{{lengths}}};
  localparam string NAMES [CHAINS] = '{{{chain_names}}};
  localparam bit INVERTED [CHAINS] = '{{{inverted}}};
  localparam int CYCLES = {2 * max(chain["ScanLength"] for chain in chains)};

  bit clk;
  bit [CHAINS-1:0] si;
  wire [CHAINS-1:0] so;
  bit [CHAINS-1:0] history [CYCLES];
  int unsigned random_state = 32'h0f2a0173;
  int checks, errors;
  int chain_errors [CHAINS];

  {TOP} dut (
    {ports}
  );

  initial begin
    $dumpfile("shift.vcd");
    $dumpvars(0, clk, si, so, dut.test_se, dut.scan_enable,
                 dut.test_reset_disable, dut.core_aresetn);
    for (int cycle = 0; cycle < CYCLES; cycle++) begin
      for (int i = 0; i < CHAINS; i++) begin
        random_state ^= random_state << 13;
        random_state ^= random_state >> 17;
        random_state ^= random_state << 5;
        si[i] = random_state[0];
      end
      history[cycle] = si;
      // Compare the tail after the preceding pulse and before this pulse.
      #40;
      for (int i = 0; i < CHAINS; i++) begin
        if (cycle >= LENGTHS[i]) begin
          bit expected;
          expected = history[cycle-LENGTHS[i]][i] ^ INVERTED[i];
          checks++;
          if (so[i] !== expected) begin
            if (chain_errors[i] == 0)
              $display("FIRST_CHAIN_ERROR %s cycle=%0d t=%0t expected=%b actual=%b",
                       NAMES[i], cycle, $time, expected, so[i]);
            chain_errors[i]++;
            errors++;
          end
        end
      end
      #5 clk = 1;
      #10 clk = 0;
      #45;
    end
    foreach (chain_errors[i]) $display("CHAIN_ERRORS %s %0d", NAMES[i], chain_errors[i]);
    $display("SHIFT_RESULT chains=%0d checks=%0d errors=%0d", CHAINS, checks, errors);
    if (errors) $fatal(1, "scan shift mismatch");
    $finish;
  end
endmodule
"""


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--scan-dir", required=True, type=Path)
    args = parser.parse_args()
    print(generate(args.scan_dir), end="")


if __name__ == "__main__":
    main()
