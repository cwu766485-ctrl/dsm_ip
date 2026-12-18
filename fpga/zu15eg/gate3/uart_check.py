"""Check the UART transcript against the frozen model and report timer-based throughput."""
import argparse
import hashlib
import json
import re
from pathlib import Path


def check(text, oracle):
    begins = re.findall(r"^G3_BEGIN sku=(\w+) tick_hz=(\d+)\s*$", text, re.M)
    if len(begins) != 1 or begins[0][0] != oracle["sku"] or int(begins[0][1]) <= 0:
        raise ValueError("Missing/incorrect SKU or timer identity")
    if len(re.findall(r"^G3_COMPLETE\s*$", text, re.M)) != 1 or "G3_FAIL" in text:
        raise ValueError("The diagnostic application failed or did not finish")
    cases = oracle["cases"]
    counts = re.findall(r"^G3_CASE (\w+) beats=(\d+) words=(\d+) capture=(\d+)\s*$", text, re.M)
    if [r[0] for r in counts] != list(cases):
        raise ValueError("Case sequence is missing, duplicated or unexpected")
    captured = {name: [] for name in cases}
    pa_rows = re.findall(r"^G3_PA (\w+) (\d+) ([0-9a-fA-F]{64})\s*$", text, re.M)
    if len(pa_rows) != sum(line.startswith("G3_PA") for line in text.splitlines()):
        raise ValueError("Malformed PA capture record")
    for name, index, word in pa_rows:
        if name not in cases or int(index) != len(captured[name]):
            raise ValueError(f"Unexpected capture {name}[{index}]")
        captured[name].append(word.lower())
    for name, beats, words, count in counts:
        expected = cases[name]
        if (int(beats), int(words), int(count)) != (expected["beats"], expected["words"], len(expected["capture"])):
            raise ValueError(f"Wrong packet/capture count for {name}")
        if captured[name] != expected["capture"]:
            raise ValueError(f"PA mismatch or incomplete capture for {name}")
    faults = re.findall(r"^G3_FAULT dma status=([0-9a-fA-F]{8}) board=([0-9a-fA-F]{8})\s*$", text, re.M)
    under = re.findall(r"^G3_FAULT underflow board=([0-9a-fA-F]{8})\s*$", text, re.M)
    if len(faults) != 1 or not int(faults[0][0],16)&0x70 or not int(faults[0][1],16)&0x10 or len(under)!=1 or not int(under[0],16)&1:
        raise ValueError("Missing expected DMA or underflow fault evidence")
    metrics = re.findall(r"^G3_METRIC beats=(\d+) words=(\d+) packets=(\d+) fill_ticks=(\d+) run_ticks=(\d+) e2e_ticks=(\d+)\s*$", text, re.M)
    if len(metrics) != 1:
        raise ValueError("Missing/duplicate measurement")
    beats, words, packets, fill, run, e2e = map(int, metrics[0])
    if (beats, words, packets) != (32768, 57344, 8) or min(fill, run, e2e) <= 0 or fill+run > e2e:
        raise ValueError("Invalid timer or traffic counts")
    hz = int(begins[0][1])
    return {"sku": oracle["sku"], "cases": len(cases), "golden_words": sum(map(len,captured.values())),
            "timer_hz": hz, "packets": packets, "timed_fill_transport_bytes_per_s": beats*64*hz/fill,
            "timed_burst_iq_bytes_per_s": beats*56*hz/run, "timed_e2e_iq_bytes_per_s": beats*56*hz/e2e,
            "timed_e2e_pa_bytes_per_s": words*32*hz/e2e, "e2e_seconds": e2e/hz,
            "theoretical_bytes_per_s": {"hp0": 1600000000, "axis_transport": 4000000000,
                                         "iq": 3500000000, "pa": 3500000000}}


def smoke(text):
    counts = re.findall(r"Gate 2 input beats (\d+), output words (\d+)", text)
    if counts != [("1024", "1792")]*2 or "tx_run failed" in text or "current faults" in text:
        raise ValueError("Gate 2 application did not report two complete packets")
    if not re.search(r"tx_basic: thermo5_get_faults\(dev, &faults\) -> OK\s*$", text.strip()):
        raise ValueError("Missing final fault check")
    return {"packets": 2, "input_beats": 2048, "pa_words": 3584}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("uart", type=Path)
    p.add_argument("--oracle", type=Path)
    p.add_argument("--session", type=Path, help="Deployment record from deploy.py; absent means offline fixture")
    p.add_argument("--output", type=Path, required=True)
    args = p.parse_args()
    raw = args.uart.read_bytes()
    text = raw.decode("utf-8", errors="strict").replace("\r", "")
    oracle = json.loads(args.oracle.read_text()) if args.oracle else None
    report = check(text, oracle) if oracle else smoke(text)
    report["uart_sha256"] = hashlib.sha256(raw).hexdigest()
    report["classification"] = "OFFLINE_FIXTURE"
    if args.session:
        session = json.loads(args.session.read_text())
        mode = "board_test" if oracle else "gate2"
        if session.get("status") != "RUN_ISSUED" or session.get("mode") != mode or (oracle and session.get("sku") != oracle["sku"]):
            raise ValueError("Deployment record does not match this transcript")
        if oracle and hashlib.sha256(args.oracle.read_bytes()).hexdigest() != session.get("oracle_sha256"):
            raise ValueError("Golden model file differs from the deployment identity")
        jtag = args.session.parent / "jtag.log"
        if hashlib.sha256(jtag.read_bytes()).hexdigest() != session.get("jtag_log_sha256"):
            raise ValueError("Deployment transcript identity mismatch")
        report["classification"] = "BOARD_CANDIDATE_REQUIRES_REVIEW"
        report["session_sha256"] = hashlib.sha256(args.session.read_bytes()).hexdigest()
    args.output.write_text(json.dumps(report, indent=2)+"\n", encoding="utf-8")
    print(report["classification"], "UART_CHECK_PASS")


if __name__ == "__main__":
    main()
