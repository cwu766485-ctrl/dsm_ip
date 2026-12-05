#!/usr/bin/env python3
"""Run functional LEC, mode STA, or stuck-at ATPG on a bound scan export."""

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from release_inputs import ROOT, file_hash, resolve_inputs

from run_scan import CELL_PREFIX, CHAIN_COUNTS

HERE = Path(__file__).resolve().parent
CLOCKS = {"s_axil_aclk", "s_axis_aclk", "core_clk"}
CORNERS = ("ffg0p99vm40c", "ssg0p81vm40c")
STA_MODES = ("functional", "shift", "capture")
VALIDATION_PATTERNS = 8


def scan_chains(protocol: Path) -> list[dict]:
    """Read uncompressed scan-chain endpoints and clocks from STIL."""
    chains = []
    for name, body in re.findall(r'\bScanChain\s+"?([^"\s{]+)"?\s*\{([^{}]+)\}', protocol.read_text()):
        chain = {"name": name}
        for field in ("ScanIn", "ScanOut", "ScanLength", "ScanMasterClock"):
            values = re.findall(rf'\b{field}\s+"?([^";\s]+)"?\s*;', body)
            if len(values) != 1:
                raise ValueError(f"Expected one {field} for chain {name}, found {values}")
            chain[field] = values[0]
        chain["ScanLength"] = int(chain["ScanLength"])
        if chain["ScanMasterClock"] not in CLOCKS or chain["ScanLength"] <= 0:
            raise ValueError(f"Invalid scan clock or length for {name}")
        chains.append(chain)
    if any(not re.fullmatch(r"test_so[0-9]+", chain["ScanOut"]) for chain in chains):
        raise ValueError("The scan export must use dedicated test_so outputs")
    if not chains:
        raise ValueError(f"No uncompressed scan chains in {protocol}")
    for field in ("name", "ScanIn", "ScanOut"):
        if len({chain[field] for chain in chains}) != len(chains):
            raise ValueError(f"Duplicate {field} in {protocol}")
    return chains


def dc_evidence(scan_dir: Path, chains: list[dict]) -> dict:
    chain_report = (scan_dir / "scan_chains.rpt").read_text()
    rows = re.findall(r"^I\s+(\S+)\s+(\d+)\s+(\S+)\s+(\S+)\s+(\S+)\s+(\S+)\s+(\S+)",
                      chain_report, re.MULTILINE)
    reported = {(name, int(length), si, so, se, clock, slave)
                for name, length, si, so, se, clock, slave in rows}
    expected = {(c["name"], c["ScanLength"], c["ScanIn"], c["ScanOut"],
                 "scan_enable", c["ScanMasterClock"], "-") for c in chains}
    pre = (scan_dir / "pre_dft.rpt").read_text()
    post = (scan_dir / "post_dft.rpt").read_text()
    icgs = (scan_dir / "icg_test_enable.rpt").read_text()

    def report_value(text: str, pattern: str) -> int:
        match = re.search(pattern, text, re.MULTILINE)
        if match is None:
            raise ValueError(f"Missing DFT report field: {pattern}")
        return int(match[1])

    def cell_area(filename: str) -> float:
        text = (scan_dir / filename).read_text()
        area = re.search(r"^Total cell area:\s*(\d+\.\d+)", text, re.MULTILINE)
        if area is None:
            raise ValueError(f"Missing total cell area in {filename}")
        return float(area[1])

    raw_te_mismatches = report_value(icgs, r"^ICG_TE_SOURCE_MISMATCHES (\d+)")
    # Earlier insertion trials expected test_mode in the report, before DC
    # showed that the inherited ICG scan-control type selects test_se.
    verified_te_sources = re.findall(r"^\S+ TE sources: test_se$", icgs, re.MULTILINE)
    before = cell_area("input_area.rpt")
    after = cell_area("scan_area.rpt")
    checks = ("pre_dft.rpt", "post_dft.rpt", "scan_chains.rpt", "scan_cells.rpt",
              "icg_test_enable.rpt", "input_area.rpt", "scan_area.rpt")
    return {
        "pre_dft_violations": report_value(pre, r"^\s*Total violations:\s*(\d+)"),
        "post_dft_violations": report_value(post, r"^\s*Total violations:\s*(\d+)"),
        "post_dft_valid_scan_cells": report_value(post, r"(\d+) cells are valid scan cells"),
        "dc_spf_chain_inventory_matches": reported == expected and len(rows) == len(chains),
        "lockup_scan_links": len(re.findall(r"\(l\)\s*$", (scan_dir / "scan_cells.rpt").read_text(), re.MULTILINE)),
        "icg_count": report_value(icgs, r"^ICG_COUNT (\d+)"),
        "icg_te_source_mismatches": raw_te_mismatches - len(verified_te_sources),
        "input_cell_area_um2": before,
        "scan_cell_area_um2": after,
        "area_overhead_percent": 100 * (after - before) / before,
        "report_sha256": {name: file_hash(scan_dir / name) for name in checks},
    }


def tester_protocol(source: Path, output: Path) -> str:
    """Place the capture strobe before the pulse and the shift strobe after it."""
    text = source.read_text()
    edge_events = re.findall(r"'(\d+)ns' [UD];", text)
    if "45" not in edge_events or "55" not in edge_events:
        raise ValueError(f"Unexpected scan-clock pulse positions in {source}")
    comparison = r"'(40|90)ns' ([XHLT]);"
    sections = re.split(r'(WaveformTable "([^"]+)" \{)', text)
    if len(sections) < 4:
        raise ValueError(f"Missing waveform tables in {source}")
    normalized = sections[0]
    for offset in range(1, len(sections), 3):
        header, name, body = sections[offset:offset + 3]
        events = set(re.findall(comparison, body))
        if {event for _, event in events} != set("XHLT"):
            raise ValueError(f"Incomplete output comparison waveforms for {name} in {source}")
        strobe = 90 if name == "_default_WFT_" else 40
        normalized += header + re.sub(comparison, lambda event: f"'{strobe}ns' {event[2]};", body)
    if '"test_se" In;' not in text or '"test_reset_disable" In;' not in text:
        raise ValueError(f"Missing dedicated ICG/set-reset test controls in {source}")
    reset = re.compile(r'^([ \t]*)"test_reset_disable" = 1;', re.MULTILINE)
    normalized, count = reset.subn(
        r'\g<0>\n\1"test_se" = 1;\n\1"scan_enable" = 0;', normalized
    )
    capture_reset = re.compile(r'(^[ \t]*F \{\n)([ \t]*)"test_reset_disable" = 1;',
                               re.MULTILINE)
    normalized, captures = capture_reset.subn(
        r'\g<0>\n\2"core_aresetn" = 1;\n\2"s_axil_aresetn" = 1;\n\2"s_axis_aresetn" = 1;',
        normalized,
    )
    if count < 2 or captures < 1 or '"test_se" = 1;' not in text:
        raise ValueError(f"Missing expected shift/capture control statements in {source}")
    pre_shift = re.search(r'("Internal_scan_pre_shift" : V \{)([^{}]+)(\})', normalized)
    if pre_shift is None:
        raise ValueError(f"Missing pre-shift vector in {source}")
    outputs = [chain["ScanOut"] for chain in scan_chains(source)]
    measured = set(re.findall(r'"(test_so[0-9]+)"\s*=\s*#;', pre_shift[2]))
    if not measured:
        # A post-pulse shift strobe requires the initial unload value from
        # each tail to be sampled in the preceding non-pulsing vector.
        compare_tail = "".join(f'\n            "{port}" = #;' for port in outputs)
        prefix_end = pre_shift.end(1)
        normalized = normalized[:prefix_end] + compare_tail + normalized[prefix_end:]
    elif measured != set(outputs):
        raise ValueError(f"Pre-shift vector measures only part of the chain inventory in {source}")
    output.write_text(normalized)
    return file_hash(output)


def run(folder: Path, command: list[str], env: dict, marker: str = "") -> dict:
    folder.mkdir(parents=True)
    script = Path(command[-1])
    script_hash = None
    if script.parent == HERE and script.suffix == ".tcl":
        snapshot = folder / script.name
        snapshot.write_bytes(script.read_bytes())
        script_hash = file_hash(snapshot)
        command[-1] = str(snapshot)
    with (folder / "run.log").open("w") as log:
        proc = subprocess.run(command, cwd=folder, env=env, stdout=log,
                              stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL)
    log_text = (folder / "run.log").read_text(errors="replace")
    return {"command": command, "script_sha256": script_hash, "exit_code": proc.returncode,
            "tool_completed": proc.returncode == 0 and (not marker or f"\n{marker}\n" in log_text),
            "tool_errors": [line.strip() for line in log_text.splitlines()
                            if line.lstrip().startswith(("Error:", "Fatal:", "ERROR:"))][:20]}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sku", required=True, choices=CHAIN_COUNTS)
    parser.add_argument("--stage", required=True, choices=["audit", "lec", "sta", "atpg", "sim"])
    parser.add_argument("--scan-dir", required=True, type=Path)
    parser.add_argument("--out-dir", required=True, type=Path)
    parser.add_argument("--nldm-dir", default=os.environ.get("TSMC28_STD_NLDM"), type=Path)
    parser.add_argument("--cell-verilog", default=os.environ.get("TSMC28_STD_CELL_VERILOG"), type=Path)
    parser.add_argument("--patterns", type=Path)
    parser.add_argument("--atpg-abort-limit", type=int)
    parser.add_argument("--sta-mode", choices=STA_MODES)
    parser.add_argument("--sim-specify", action="store_true",
                        help="Keep cell specify timing enabled for comparison with Round 1")
    parser.add_argument("--sim-waveform", action="store_true", help="Save top-level VCD in the replay directory")
    args = parser.parse_args()
    if args.atpg_abort_limit is not None and (args.stage != "atpg" or args.atpg_abort_limit < 1):
        parser.error("--atpg-abort-limit requires the ATPG stage and a positive value")
    if args.sta_mode and args.stage != "sta":
        parser.error("--sta-mode requires the STA stage")
    sta_modes = (args.sta_mode,) if args.sta_mode else STA_MODES
    if (args.sim_specify or args.sim_waveform) and args.stage != "sim":
        parser.error("replay diagnostic options require the sim stage")
    scan_dir = args.scan_dir.resolve()
    out_dir = args.out_dir.resolve()
    if not out_dir.is_relative_to(ROOT / "runs") or out_dir.exists():
        parser.error("choose a new output directory under runs/")

    try:
        approved = resolve_inputs(args.sku)
        provenance = json.loads((scan_dir / "run.json").read_text())
        if provenance["sku"] != args.sku or not provenance["export_complete"]:
            raise ValueError("Scan export does not bind to the requested SKU")
        if provenance["input_sha256"] != {role: file_hash(path) for role, path in approved.items()}:
            raise ValueError("Scan export inputs differ from the current release inputs")
        for artifact, checksum in provenance["artifact_sha256"].items():
            if file_hash(scan_dir / artifact) != checksum:
                raise ValueError(f"Scan export changed: {artifact}")
        chains = scan_chains(scan_dir / "scan.spf")
        if len(chains) != provenance["requested_chains"]:
            raise ValueError(f"Expected {provenance['requested_chains']} chains, found {len(chains)}")
    except (OSError, ValueError, KeyError) as exc:
        parser.error(str(exc))

    out_dir.mkdir(parents=True)
    protocol = out_dir / "scan_tester.spf"
    try:
        protocol_hash = tester_protocol(scan_dir / "scan.spf", protocol)
    except (OSError, ValueError) as exc:
        parser.error(str(exc))
    functional_controls = "test_se test_reset_disable scan_enable"
    if '"test_mode" In;' in protocol.read_text():
        functional_controls += " test_mode"
    env = dict(
        os.environ,
        DSM_DFT_FUNCTIONAL_TEST_INPUTS=functional_controls,
        DSM_DFT_REFERENCE=str(approved["netlist"]),
        DSM_DFT_SCAN_NETLIST=str(scan_dir / "scan.v"),
        DSM_DFT_SCAN_SVF=str(scan_dir / "scan.svf"),
        DSM_DFT_SCAN_SPF=str(protocol),
        DSM_DFT_FUNCTIONAL_SDC=str(approved["sdc"]),
        DSM_DFT_SCAN_OUTPUTS=" ".join(chain["ScanOut"] for chain in chains),
        DSM_DFT_CHAIN_IO=" ".join(chain[field] for chain in chains
                                  for field in ("ScanIn", "ScanOut", "ScanMasterClock")),
    )
    results = {}
    if args.stage == "audit":
        try:
            evidence = dc_evidence(scan_dir, chains)
        except (OSError, ValueError) as exc:
            parser.error(str(exc))
        passed = (evidence["post_dft_violations"] == 0 and evidence["dc_spf_chain_inventory_matches"]
                  and evidence["icg_count"] > 0 and evidence["icg_te_source_mismatches"] == 0)
        results["audit"] = {"tool_completed": True, "tool_errors": [],
                            "acceptance_met": passed, **evidence}
    elif args.stage in ("atpg", "sim"):
        if args.cell_verilog is None or not args.cell_verilog.is_file():
            parser.error("provide a standard-cell simulation model with --cell-verilog")
        env["DSM_DFT_CELL_VERILOG"] = str(args.cell_verilog.resolve())
        if args.stage == "atpg":
            env.pop("DSM_DFT_ATPG_ABORT_LIMIT", None)
            if args.atpg_abort_limit is not None:
                env["DSM_DFT_ATPG_ABORT_LIMIT"] = str(args.atpg_abort_limit)
            tool = os.environ.get("TMAX", "tmax")
            folder = out_dir / "atpg"
            result = run(folder, [tool, "-shell", str(HERE / "stuck_at.tcl")],
                         env, "THERMO5_STUCK_AT_RUN_COMPLETE")
            log_text = (folder / "run.log").read_text(errors="replace")
            coverage = re.findall(r"^\s*test coverage\s+([0-9.]+)%", log_text, re.MULTILINE)
            simulation = re.search(r"Simulation completed: #patterns=(\d+)/\d+, #fail_pats=(\d+)", log_text)
            result.update(drc_pass="No violations occurred during DRC process." in log_text,
                          abort_limit_override=args.atpg_abort_limit,
                          test_coverage_percent=float(coverage[-1]) if coverage else None,
                          serial_model_patterns=int(simulation[1]) if simulation else None,
                          serial_model_failures=int(simulation[2]) if simulation else None,
                          cell_verilog_sha256=file_hash(args.cell_verilog),
                          pattern_sha256={file.name: file_hash(file) for file in folder.glob("*.stil")})
            result["acceptance_met"] = (
                result["drc_pass"] and bool(coverage) and float(coverage[-1]) >= 99.0
                and simulation is not None and int(simulation[1]) == VALIDATION_PATTERNS
                and int(simulation[2]) == 0
                and len(result["pattern_sha256"]) == 2
            )
            results["atpg"] = result
        else:
            if args.patterns is None or not args.patterns.is_file():
                parser.error("provide the serial STIL from the matching ATPG run via --patterns")
            try:
                atpg = json.loads((args.patterns.resolve().parent.parent / "verification.json").read_text())
                recorded = atpg["runs"]["atpg"]
                if (atpg["sku"] != args.sku or atpg["scan_export"] != provenance["artifact_sha256"]
                    or atpg["tester_protocol_sha256"] != protocol_hash
                    or recorded["cell_verilog_sha256"] != file_hash(args.cell_verilog)
                    or recorded["pattern_sha256"].get("serial_validation.stil") != file_hash(args.patterns)):
                    raise ValueError("Serial patterns do not bind to this SKU, scan export and cell model")
            except (OSError, ValueError, KeyError) as exc:
                parser.error(str(exc))
            tool = os.environ.get("STIL2VERILOG", "stil2verilog")
            testbench = out_dir / "convert" / "scan_tb.v"
            results["convert"] = run(
                testbench.parent,
                [tool, str(args.patterns.resolve()), testbench.stem, "-serial", "-ser_only",
                 "-tb_module_name", "thermo5_scan_tb", "-v_file", str(scan_dir / "scan.v"),
                 "-v_lib", env["DSM_DFT_CELL_VERILOG"]], env,
            )
            if results["convert"]["tool_completed"] and testbench.is_file():
                vcs = os.environ.get("VCS", "vcs")
                executable = testbench.parent / "simv"
                # Serial ATPG replay uses the cell logic at zero delay.
                # The V1.8 timing GLS flow applies the implementation SDF.
                vcs_options = [] if args.sim_specify else ["+nospecify"]
                if args.sim_waveform:
                    vcs_options.append("-debug_access+pp")
                    source = testbench.read_text()
                    last_module = source.rfind("endmodule")
                    if last_module < 0:
                        parser.error("generated replay testbench is missing endmodule")
                    dump = 'initial begin\n  $dumpfile("replay.vcd");\n  $dumpvars(1, dut);\nend\n'
                    testbench.write_text(source[:last_module] + dump + source[last_module:])
                results["compile"] = run(
                    out_dir / "compile",
                    [vcs, "-full64", "-sverilog", *vcs_options, str(testbench), str(scan_dir / "scan.v"),
                     "-v", env["DSM_DFT_CELL_VERILOG"], "-top", "thermo5_scan_tb",
                     "-o", str(executable)], env,
                )
                if results["compile"]["tool_completed"] and executable.is_file():
                    # The generated testbench reads its vector data from its working directory.
                    with (testbench.parent / "simulation.log").open("w") as log:
                        proc = subprocess.run([str(executable)],
                                              cwd=testbench.parent, env=env,
                                              stdout=log, stderr=subprocess.STDOUT,
                                              stdin=subprocess.DEVNULL)
                    log_text = (testbench.parent / "simulation.log").read_text(errors="replace")
                    summary = re.search(
                        r"XTB: Simulation of (\d+) patterns? completed with (\d+) mismatch", log_text
                    )
                    reported_mismatches = len(re.findall(r"(?m)^>>>\s+At T=", log_text))
                    complete = (proc.returncode == 0 and summary is not None
                                and int(summary[1]) == VALIDATION_PATTERNS)
                    results["sim"] = {"exit_code": proc.returncode,
                                      "tool_completed": complete,
                                      "tool_errors": [],
                                      "acceptance_met": complete and int(summary[2]) == 0
                                      and reported_mismatches == 0,
                                      "patterns_simulated": int(summary[1]) if summary else None,
                                      "mismatches": int(summary[2]) if summary else None,
                                      "observed_mismatch_messages": reported_mismatches,
                                      "patterns_sha256": file_hash(args.patterns),
                                      "log": "convert/simulation.log"}
                    if args.sim_waveform:
                        waveform = testbench.parent / "replay.vcd"
                        if waveform.is_file() and waveform.stat().st_size:
                            results["sim"]["waveform_sha256"] = file_hash(waveform)
                        else:
                            results["sim"]["tool_errors"].append("Requested replay waveform is missing")
            if "sim" not in results:
                results["sim"] = {"tool_completed": False, "tool_errors": ["No serial simulation result"]}
    else:
        if args.nldm_dir is None:
            parser.error("provide --nldm-dir or set TSMC28_STD_NLDM")
        corners = CORNERS if args.stage == "sta" else (CORNERS[1],)
        for corner in corners:
            db = args.nldm_dir / f"{CELL_PREFIX}{corner}.db"
            if not db.is_file():
                parser.error(f"missing timing library: {db}")
            if file_hash(db) != provenance["library_sha256"][db.name]:
                parser.error(f"timing library differs from the scan insertion input: {db.name}")
            env["DSM_DFT_DB"] = str(db.resolve())
            if args.stage == "lec":
                tool = os.environ.get("FM_SHELL", "fm_shell")
                results["lec"] = run(out_dir / "lec", [tool, "-f", str(HERE / "functional_lec.tcl")],
                                     env, "THERMO5_DFT_FUNCTIONAL_LEC_PASS")
            else:
                tool = os.environ.get("PT_SHELL", "pt_shell")
                for mode in sta_modes:
                    env["DSM_DFT_STA_MODE"] = mode
                    folder = out_dir / mode / corner
                    timing = run(folder, [tool, "-f", str(HERE / "scan_sta.tcl")],
                                 env, "THERMO5_DFT_STA_REPORTS_COMPLETE")
                    if timing["tool_completed"]:
                        for line in (folder / "timing_summary.txt").read_text().splitlines():
                            check, value = line.split()
                            timing[f"{check}_wns_ns"] = None if value == "NA" else float(value)
                        violations = (folder / "violations.rpt").read_text()
                        timing["reported_violation_rows"] = violations.count("(VIOLATED")
                        timing["acceptance_met"] = (
                            all(timing.get(f"{check}_wns_ns") is not None
                                and timing[f"{check}_wns_ns"] >= 0 for check in ("setup", "hold"))
                            and timing["reported_violation_rows"] == 0
                        )
                    results[f"{mode}/{corner}"] = timing

    (out_dir / "verification.json").write_text(json.dumps({
        "sku": args.sku, "scan_export": provenance["artifact_sha256"],
        "chains": chains, "tester_protocol_sha256": protocol_hash, "runs": results,
    }, indent=2) + "\n")
    passed = all(item["tool_completed"] and not item["tool_errors"]
                 and item.get("acceptance_met", True) for item in results.values())
    return 0 if passed else 1


if __name__ == "__main__":
    raise SystemExit(main())
