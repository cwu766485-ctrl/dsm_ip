"""Measure an exported contiguous ILA capture interval, never label it sustained throughput."""
import argparse
import csv
import json
from pathlib import Path


def accepted(row, domain, column, radix, split=False, ready_column=None):
    value = int(row[column], radix)
    if split:
        if value not in (0, 1):
            raise ValueError("Expected a single-bit ILA signal")
        if domain == "core":
            return bool(value)
        ready = int(row[ready_column], radix)
        if ready not in (0, 1):
            raise ValueError("Expected a single-bit ready signal")
        return bool(value and ready)
    if not 0 <= value < (8 if domain == "core" else 32):
        raise ValueError("Wrong packed probe width")
    return bool(value & 4) if domain == "core" else (value & 24) == 24


def measure(path, domain, column, radix, split=False, ready_column=None):
    with path.open(newline="", encoding="utf-8-sig") as stream:
        reader = csv.DictReader(stream)
        if column not in reader.fieldnames or "Sample in Buffer" not in reader.fieldnames or (ready_column and ready_column not in reader.fieldnames):
            raise ValueError("Specify the actual exported probe columns and Sample in Buffer")
        interval = []
        for row in reader:
            if row["Sample in Buffer"].strip().lower() == "radix":
                continue
            index = int(row["Sample in Buffer"])
            if interval and index != interval[-1][0] + 1:
                raise ValueError("Capture must be contiguous without skipped samples")
            interval.append((index, accepted(row, domain, column, radix, split, ready_column)))
    if not interval:
        raise ValueError("Empty capture")
    if domain == "core":
        freq, width = 109375000, 32
    else:
        freq, width = 62500000, 56
    transfers = sum(v for _, v in interval)
    return {"classification": "CAPTURE_INTERVAL_ONLY", "domain": domain, "samples": len(interval),
            "transfers": transfers, "configured_clock_hz": freq, "bytes_per_s": transfers*width*freq/len(interval),
            "payload_bytes_per_transfer": width}


def compare_window(path, fire_column, word_column, radix, oracle, split=False):
    expected = oracle["ila_runtime_commit"]["capture"]
    transfers = []
    with path.open(newline="", encoding="utf-8-sig") as stream:
        reader = csv.DictReader(stream)
        if word_column not in reader.fieldnames:
            raise ValueError("Select the actual 256-bit PA word column")
        for row in reader:
            if row["Sample in Buffer"].strip().lower() == "radix":
                continue
            if accepted(row, "core", fire_column, radix, split):
                word = int(row[word_column], 16)
                if not 0 <= word < 2**256:
                    raise ValueError("PA word width mismatch")
                transfers.append(f"{word:064x}")
    matches = sum(transfers[i:i+len(expected)] == expected for i in range(len(transfers)-len(expected)+1))
    if matches != 1:
        raise ValueError("Expected one exact runtime-COMMIT window in the transferred PA words")
    return {"runtime_commit_window_words": len(expected), "golden_comparison": "MATCH_REQUIRES_BOARD_REVIEW"}


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("csv", type=Path)
    p.add_argument("--domain", choices=("source", "core"), required=True)
    p.add_argument("--column", help="Packed probe column")
    p.add_argument("--fire-column", help="Individual core pa_fire column")
    p.add_argument("--valid-column", help="Individual source stream_valid column")
    p.add_argument("--ready-column", help="Individual source stream_ready column")
    p.add_argument("--radix", type=int, choices=(2, 10, 16), default=16)
    p.add_argument("--oracle", type=Path, help="Optional runtime-COMMIT golden ILA window")
    p.add_argument("--word-column", help="256-bit PA word column exported in hexadecimal")
    a = p.parse_args()
    if a.column and not any((a.fire_column, a.valid_column, a.ready_column)):
        column, split = a.column, False
    elif not a.column and a.domain == "core" and a.fire_column and not (a.valid_column or a.ready_column):
        column, split = a.fire_column, True
    elif not a.column and a.domain == "source" and a.valid_column and a.ready_column and not a.fire_column:
        column, split = a.valid_column, True
    else:
        p.error("Select a packed column, core fire column, or source valid/ready pair")
    result = measure(a.csv, a.domain, column, a.radix, split, a.ready_column)
    if a.oracle or a.word_column:
        if a.domain != "core" or not a.oracle or not a.word_column:
            p.error("Golden ILA comparison requires core, oracle and word-column")
        result.update(compare_window(a.csv, column, a.word_column, a.radix, json.loads(a.oracle.read_text()), split))
    print(json.dumps(result, indent=2))
