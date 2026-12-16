"""Read Vivado reports and require the Gate 1B bitstream release criteria."""
import argparse
import json
import re
from decimal import Decimal
from pathlib import Path


REPORTS = (
    "status.tsv", "timing.rpt", "critical_setup.rpt", "critical_hold.rpt",
    "clock_interaction.rpt", "cdc.rpt", "drc.rpt", "utilization.rpt",
    "exceptions.rpt", "unconstrained.rpt", "route.rpt", "clocks.rpt",
)


def inspect(folder):
    reports = {}
    for name in REPORTS:
        content = (folder / name).read_text(encoding="utf-8", errors="replace")
        if not content.strip():
            raise ValueError(f"Empty report: {name}")
        reports[name] = content

    status = dict(line.split("\t", 1) for line in reports["status.tsv"].splitlines())
    summary = reports["timing.rpt"].split("| Design Timing Summary", 1)[1]
    row = re.search(r"(?m)^\s*(-?\d+\.\d+)\s+(-?\d+\.\d+)\s+(\d+)\s+\d+\s+"
                    r"(-?\d+\.\d+)\s+(-?\d+\.\d+)\s+(\d+)\s+\d+\s+"
                    r"(-?\d+\.\d+)\s+(-?\d+\.\d+)\s+(\d+)\s+\d+\s*$", summary)
    if row is None:
        raise ValueError("Missing design timing summary")
    wns, tns, setup, whs, ths, hold, wpws, tpws, pulse = map(Decimal, row.groups())
    if (Decimal(status["max"]), Decimal(status["min"])) != (wns, whs):
        raise ValueError("Timing summary differs from standalone setup/hold")
    result = {
        "wns_ns": float(wns), "tns_ns": float(tns), "setup_failing": int(setup),
        "whs_ns": float(whs), "ths_ns": float(ths), "hold_failing": int(hold),
        "wpws_ns": float(wpws), "tpws_ns": float(tpws), "pulse_failing": int(pulse),
        "drc_errors": int(status["drc_errors"]),
        "cdc_critical": sum(int(n) for n in re.findall(
            r"(?m)^CDC-\d+\s+Critical\s+(\d+)\b", reports["cdc.rpt"])),
    }
    for check in ("no_clock", "unconstrained_internal_endpoints",
                  "no_input_delay", "no_output_delay"):
        match = re.search(rf"checking {check} \((\d+)\)", reports["unconstrained.rpt"])
        if match is None:
            raise ValueError(f"Missing timing check: {check}")
        result[check] = int(match[1])

    route_counts = {}
    for label in ("routable nets", "fully routed nets", "nets with routing errors"):
        match = re.search(rf"# of {label}\.+\s*:\s*(\d+)", reports["route.rpt"])
        if match is None:
            raise ValueError(f"Missing routing check: {label}")
        route_counts[label] = int(match[1])
    result["fully_routed"] = (route_counts["routable nets"] > 0 and
                              route_counts["fully routed nets"] == route_counts["routable nets"] and
                              route_counts["nets with routing errors"] == 0)
    counters = ("drc_errors", "cdc_critical", "no_clock",
                "unconstrained_internal_endpoints", "no_input_delay", "no_output_delay")
    result["timing_gate"] = ("PASS" if result["fully_routed"] and
                             min(wns, whs, wpws) >= 0 and
                             not any((tns, ths, tpws, setup, hold, pulse)) and
                             not any(result[key] for key in counters) else "FAIL")
    return result


def check_image(folder):
    bit, probes, log = (folder / name for name in ("gate1b.bit", "gate1b.ltx", "image.log"))
    if not all(path.is_file() for path in (bit, probes, log)):
        return False
    with bit.open("rb") as stream:
        header = stream.read(65536)
    transcript = log.read_text(encoding="utf-8", errors="replace")
    return (len(header) == 65536 and b"\xaa\x99\x55\x66" in header
            and probes.stat().st_size > 0
            and ("Bitgen Completed Successfully" in transcript
                 or re.search(r"(?m)^GATE1B_IMAGE_COMPLETE\s*$", transcript))
            and not re.search(r"(?m)^ERROR:", transcript))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--image", action="store_true", help="Also require a complete image pair")
    args = parser.parse_args()
    result = inspect(args.directory)
    if args.image:
        result["image"] = "GENERATED" if check_image(args.directory) else "FAILED"
    print(json.dumps(result, indent=2))
    return 0 if result["timing_gate"] == "PASS" and result.get("image") != "FAILED" else 1


if __name__ == "__main__":
    raise SystemExit(main())
