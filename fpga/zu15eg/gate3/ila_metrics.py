"""Measure an exported contiguous ILA capture interval, never label it sustained throughput."""
import argparse
import csv
import json
from pathlib import Path


def measure(path, domain, column, radix):
    with path.open(newline="", encoding="utf-8-sig") as stream:
        reader = csv.DictReader(stream)
        if column not in reader.fieldnames or "Sample in Buffer" not in reader.fieldnames:
            raise ValueError("Specify the actual exported packed probe column and Sample in Buffer")
        interval = []
        for row in reader:
            if row["Sample in Buffer"].strip().lower() == "radix":
                continue
            index = int(row["Sample in Buffer"])
            value = int(row[column], radix)
            if interval and index != interval[-1][0] + 1:
                raise ValueError("Capture must be contiguous without skipped samples")
            if not 0 <= value < (8 if domain == "core" else 32):
                raise ValueError("Wrong packed probe width")
            interval.append((index, value))
    if not interval:
        raise ValueError("Empty capture")
    if domain == "core":
        transfers = sum(bool(v & 4) for _, v in interval)
        freq, width = 109375000, 32
    else:
        transfers = sum((v & 24) == 24 for _, v in interval)
        freq, width = 62500000, 56
    return {"classification": "CAPTURE_INTERVAL_ONLY", "domain": domain, "samples": len(interval),
            "transfers": transfers, "configured_clock_hz": freq, "bytes_per_s": transfers*width*freq/len(interval),
            "payload_bytes_per_transfer": width}


def compare_window(path, fire_column, word_column, radix, oracle):
    expected = oracle["ila_runtime_commit"]["capture"]
    transfers = []
    with path.open(newline="", encoding="utf-8-sig") as stream:
        reader = csv.DictReader(stream)
        if word_column not in reader.fieldnames:
            raise ValueError("Select the actual 256-bit PA word column")
        for row in reader:
            if row["Sample in Buffer"].strip().lower() == "radix":
                continue
            if int(row[fire_column], radix) & 4:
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
    p.add_argument("--column", required=True)
    p.add_argument("--radix", type=int, choices=(2, 10, 16), default=16)
    p.add_argument("--oracle", type=Path, help="Optional runtime-COMMIT golden ILA window")
    p.add_argument("--word-column", help="256-bit PA word column exported in hexadecimal")
    a = p.parse_args()
    result = measure(a.csv, a.domain, a.column, a.radix)
    if a.oracle or a.word_column:
        if a.domain != "core" or not a.oracle or not a.word_column:
            p.error("Golden ILA comparison requires core, oracle and word-column")
        result.update(compare_window(a.csv, a.column, a.word_column, a.radix, json.loads(a.oracle.read_text())))
    print(json.dumps(result, indent=2))
