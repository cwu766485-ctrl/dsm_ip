"""Apply the Gate 1B routed signoff threshold and require matching Gate 2 DV."""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from gate1b.qualify import inspect


def read_log(path):
    data = path.read_bytes()
    encoding = "utf-16" if data.startswith((b"\xff\xfe", b"\xfe\xff")) else "utf-8"
    return data.decode(encoding, errors="replace").replace("\r\n", "\n")


def inspect_skew(build):
    skew = (build / "bus_skew.rpt").read_text(encoding="utf-8", errors="replace")
    slacks = re.findall(r"(?m)^\s+(?:Slow|Fast)\s+\d+\.\d+\s+\d+\.\d+\s+(-?\d+\.\d+)\s*$", skew)
    if not slacks:
        raise ValueError("Missing bus-skew summary")
    return min(map(float, slacks))


def main():
    build, simulation, vip = map(Path, sys.argv[1:])
    profile = (build / "profile.tsv").read_text().split()
    if len(profile) != 3 or profile[1:] != ["half", "generic"]:
        raise ValueError("Expected a Generic half-rate build")
    if profile != (simulation / "profile.tsv").read_text().split():
        raise ValueError("Build and simulation profiles differ")
    sku = profile[0]
    golden = read_log(simulation / "golden_compare.log")
    cases = re.findall(rf"(?m)^GATE2_GOLDEN_PASS {sku} (\w+) words=\d+ planes=4$", golden)
    if set(cases) != {"backpressure", "restart", "reset", "runtime_commit"} or len(cases) != 4:
        raise ValueError("Missing Gate 2 bit-true cases")
    if profile != (vip / "profile.tsv").read_text().split():
        raise ValueError("Build and PS VIP profiles differ")
    vip_golden = read_log(vip / "golden_compare.log")
    vip_cases = re.findall(rf"(?m)^GATE2_GOLDEN_PASS {sku} (\w+) words=56 planes=4$", vip_golden)
    if set(vip_cases) != {"backpressure", "restart", "reset"} or len(vip_cases) != 3:
        raise ValueError("Missing Gate 2 PS VIP bit-true cases")
    status = inspect(build)
    if status["timing_gate"] != "PASS":
        raise ValueError(f"Gate 2 post-route gate failed. {status}")
    if inspect_skew(build) < 0:
        raise ValueError("Failing bus-skew summary")
    print(f"GATE2_ROUTE_PASS {sku} WNS={status['wns_ns']} WHS={status['whs_ns']}")


if __name__ == "__main__":
    main()
