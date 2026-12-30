"""Check extended physical closure evidence against the released oracle."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "gate3"))
from uart_check import check


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def require(condition, message):
    if not condition:
        raise ValueError(message)


def single(pattern, text):
    found = re.findall(pattern, text, re.M)
    require(len(found) == 1, f"Missing or duplicate evidence for {pattern}")
    return found[0]


def captured(text, case, expected):
    words = re.findall(rf"^G3_PA {case} (\d+) ([a-f0-9]{{64}})$", text, re.M)
    require(words == [(str(i), word) for i, word in enumerate(expected)],
            f"{case}: incomplete or mismatched PA readback")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bundle", type=Path)
    parser.add_argument("session", type=Path)
    parser.add_argument("uart", type=Path)
    parser.add_argument("mode", choices=("streaming", "full"))
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    session = json.loads(args.session.read_bytes())
    sku = session["sku"]
    require(session["status"] == "RUN_ISSUED" and session["mode"] == "board_test", "Missing A53 run session")
    require(digest(args.session.parent / "jtag.log") == session["jtag_log_sha256"], "Wrong JTAG log")
    require(digest(args.bundle / "manifest.json") == session["manifest_sha256"], "Wrong deployment bundle")
    require(digest(args.bundle / sku / "gate3_board_test.elf") == session["elf_sha256"], "Wrong diagnostic ELF")
    oracle_path = args.bundle / sku / "golden.json"
    require(digest(oracle_path) == session["oracle_sha256"], "Wrong SKU oracle")
    oracle = json.loads(oracle_path.read_bytes())
    text = args.uart.read_text(encoding="ascii").strip("\0\n")
    require("G3_FAIL" not in text and text.splitlines().count("G3_CLOSURE_COMPLETE") == 1,
            "Closure diagnostic failed or was truncated")
    identity, rate = single(r"^G3_BEGIN sku=(\w+) tick_hz=(\d+)$", text)
    require(identity == sku and int(rate) > 0, "Wrong UART SKU or timer")

    accepted, before, after = map(int, single(
        r"^G3_STREAM_RESET accepted=(\d+) epoch_before=(\d+) epoch_after=(\d+)$", text))
    require(0 < accepted < 4096 and after == ((before + 1) & 0xffffffff),
            "No recorded in-flight reset epoch")
    reset_case = single(r"^G3_CASE streaming_reset_recovery beats=(\d+) words=(\d+) capture=(\d+)$", text)
    require(reset_case == ("32", "56", "56"), "Wrong reset-recovery length")
    captured(text, "streaming_reset_recovery", oracle["cases"]["underflow_recovery"]["capture"])

    packets, beats, words, hz, ticks = map(int, single(
        r"^G3_STRESS packets=(\d+) beats=(\d+) words=(\d+) tick_hz=(\d+) elapsed_ticks=(\d+)$", text))
    require(hz == int(rate) and packets > 0 and ticks >= 60 * hz, "Incomplete stress duration")
    require(beats == packets * 4096 and words == packets * 7168, "Wrong stress packet totals")
    captured(text, "stress_prefix", oracle["cases"]["benchmark"]["capture"])

    report = {
        "sku": sku, "mode": args.mode, "streaming_reset_accepted_before_reset": accepted,
        "reset_epoch": [before, after], "streaming_reset_golden_words": 56,
        "stress_seconds": ticks / hz, "stress_packets": packets, "stress_beats": beats,
        "stress_pa_words": words, "stress_prefix_golden_words": 128,
        "uart_sha256": digest(args.uart), "session_sha256": digest(args.session),
    }
    if args.mode == "full":
        prefix, delimiter, _ = text.partition("G3_COMPLETE\n")
        require(delimiter, "Missing complete Gate 3 suite")
        report["gate3"] = check(prefix + delimiter, oracle)
        dma_status, board = single(r"^G3_FAULT dma status=([0-9a-fA-F]{8}) board=([0-9a-fA-F]{8})$", text)
        require(int(dma_status, 16) & 0x70 == 0x40 and int(board, 16) & 0x10,
                "Expected DMA DECERR and sticky board fault")
        report["dma_decerr_status"] = dma_status
    args.output.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
