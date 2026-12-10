#!/usr/bin/env python3
"""Preserve native SpyGlass messages and build Round 9 path closure matrices."""
from __future__ import annotations

import argparse
import collections
import csv
import gzip
import hashlib
import json
import re
from pathlib import Path

ROW = re.compile(
    r'^\[([^]]+)\]\s+(\S+)\s+(.*?)\b(SynthesisWarning|Fatal|Error|Warning|Info)\s+'
    r'(\S+)\s+(\d+)\s+(\d+)\s+(.*)$'
)
SRC = re.compile(r"(?:from Flop|Source flop) '([^']+)'", re.I)
DST = re.compile(r"(?:to Flop|Destination flop) '([^']+)'", re.I)
RESET = re.compile(r"\(Reset: '([^']+)'\)")
CLOCK = re.compile(r"clocked by '([^']+)'", re.I)
BIT = re.compile(r"\[(?:\d+)(?::\d+)?\]")


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open('rb') as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b''):
            h.update(block)
    return h.hexdigest()


def classify(path: str, message: str) -> str:
    p = path.lower()
    m = message.lower()
    if 'dsm_async_fifo.sv' in p:
        return 'GENERIC_AFIFO_POINTER_MEMORY_OR_CONTROL'
    if 'dpd_memory_poly.v' in p:
        return 'DPD_PIPELINE'
    if 'dsm_frame_gain_vector.sv' in p:
        return 'FRAME_GAIN_ELASTIC'
    if 'thermo5_mash' in p or 'mash_backend' in p or 'mash11_core' in p:
        return 'MASH_BACKEND_FIFO_OR_CONTROL'
    if 'xpm_' in p:
        return 'FPGA_XPM_PATH_UNEXPECTED_IN_ASIC'
    if 'metadata' in p or 'meta_' in m:
        return 'FRONTEND_METADATA'
    if 'reset' in p or 'reset' in m:
        return 'RESET_SYNC_OR_RELEASE'
    return 'OTHER_PRODUCT_CONTROL_OR_DATAPATH'


def proof_context(root_family: str, severity: str) -> tuple[str, str, str, str]:
    if severity not in {'Fatal', 'Error', 'Warning'}:
        return ('NOT_APPLICABLE', 'NOT_APPLICABLE', 'NOT_APPLICABLE', 'NOT_APPLICABLE')
    context = {
        'DPD_PIPELINE': (
            'NONE_PATH_BOUND', 'Round8 DPD payload provenance Formal; Round9 shared-enable candidate',
            'OPEN_NO_NATIVE_PATH_BINDING',
            'Shared reset-isolation candidate retained all 60 block paths; local functional reset and sequencing NOT RUN'),
        'FRAME_GAIN_ELASTIC': (
            'NONE_PATH_BOUND', 'Round9 EF1/MASH reset-stall-replay UVM',
            'OPEN_NO_NATIVE_PATH_BINDING', 'No ECO promoted; UVM is transaction evidence only'),
        'GENERIC_AFIFO_POINTER_MEMORY_OR_CONTROL': (
            'NONE_PATH_BOUND', 'Round9 466x16 AFIFO VCS; Formal 4/7 assertions, setup FAIL',
            'OPEN_PARTIAL_FORMAL', 'Formal provenance/order/count properties inconclusive; ASIC SRAM mapping NOT RUN'),
        'MASH_BACKEND_FIFO_OR_CONTROL': (
            'NONE_PATH_BOUND', 'Round9 MASH reset-credit-replay UVM',
            'OPEN_NO_NATIVE_PATH_BINDING', 'No ECO promoted; no path-specific internal proof'),
        'FRONTEND_METADATA': (
            'NONE_PATH_BOUND', 'Round9 EF1/MASH metadata/config replay UVM',
            'OPEN_NO_NATIVE_PATH_BINDING', 'No ECO promoted; no reset-atomicity proof bound to this native path'),
        'RESET_SYNC_OR_RELEASE': (
            'NONE_PATH_BOUND', 'Round9 route recovery/removal reports; product reset UVM',
            'OPEN_NO_NATIVE_PATH_BINDING', 'No per-path release/metastability proof or narrow disposition'),
        'FPGA_XPM_PATH_UNEXPECTED_IN_ASIC': (
            'NOT_APPLICABLE', 'Unexpected target contamination', 'FAIL', 'XPM must not enter ASIC Generic elaboration'),
    }
    return context.get(root_family, (
        'NONE_PATH_BOUND', 'No path-bound assertion/proof registered',
        'OPEN_NO_PATH_BOUND_PROOF', 'No ECO or narrow disposition established'))


def parse_report(path: Path, run_id: str, arch: str, goal: str) -> list[dict[str, str]]:
    rows: list[dict[str, str]] = []
    for line in path.read_text(errors='replace').splitlines():
        match = ROW.match(line)
        if not match:
            continue
        ident, rule, _alias, severity, source_file, line_no, weight, message = match.groups()
        if severity == 'SynthesisWarning':
            severity = 'Warning'
        sources = ';'.join(SRC.findall(message))
        destinations = ';'.join(DST.findall(message))
        resets = RESET.findall(message)
        clock = ';'.join(CLOCK.findall(message))
        row = {
            'run_id': run_id,
            'architecture': arch,
            'goal': goal,
            'message_id': ident,
            'rule': rule,
            'severity': severity,
            'source_file': source_file,
            'line': line_no,
            'weight': weight,
            'source': sources,
            'destination': destinations,
            'source_reset': resets[0] if resets else '',
            'destination_reset': resets[1] if len(resets) > 1 else '',
            'clock': clock,
            'qualifier_or_reason': message.partition('Reason:')[2].strip() if 'Reason:' in message else '',
            'root_family': classify(source_file, message),
            'closure_status': 'OPEN' if severity in {'Fatal', 'Error', 'Warning'} else 'NOT_APPLICABLE',
            'assertion_id': '',
            'related_evidence': '',
            'proof_result': '',
            'eco_or_tool_limit': '',
            'native_message': message,
        }
        (row['assertion_id'], row['related_evidence'], row['proof_result'],
         row['eco_or_tool_limit']) = proof_context(row['root_family'], severity)
        rows.append(row)
    return rows


def write_csv(path: Path, rows: list[dict[str, str]], fields: list[str]) -> None:
    with gzip.open(path, 'wt', encoding='utf-8', newline='') as stream:
        writer = csv.DictWriter(stream, fieldnames=fields, extrasaction='ignore', lineterminator='\n')
        writer.writeheader()
        writer.writerows(rows)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--run-dir', type=Path, required=True)
    ap.add_argument('--out-dir', type=Path, required=True)
    args = ap.parse_args()
    run_dir = args.run_dir.resolve()
    out_dir = args.out_dir.resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    manifest = json.loads((run_dir / 'round9_asic_spyglass_manifest.json').read_text())
    all_rows: list[dict[str, str]] = []
    summary: dict[str, object] = {
        'target': 'ASIC Generic asynchronous FIFO; diagnostic baseline, no waivers',
        'native_runs': {},
        'root_family_counts': {},
        'closure_policy': 'Error and Warning rows remain OPEN; informational rows are NOT_APPLICABLE.',
    }
    for run_id, item in manifest['runs'].items():
        report = run_dir / item['native_report']
        rows = parse_report(report, run_id, item['architecture'], item['goal'].split('/')[0])
        counts = collections.Counter(row['severity'] for row in rows)
        families = collections.Counter(row['root_family'] for row in rows
                                        if row['severity'] in {'Fatal', 'Error', 'Warning'})
        summary['native_runs'][run_id] = {
            'architecture': item['architecture'], 'goal': item['goal'],
            'exit_status': item['exit_status'], 'native_report_sha256': sha256(report),
            'parsed_messages': len(rows), 'parsed_severity_counts': dict(counts),
            'root_family_path_message_counts': dict(families),
            'waived_messages': item.get('message_summary', {}).get('waived_messages', 0),
        }
        all_rows.extend(rows)
    fields = ['run_id', 'architecture', 'goal', 'message_id', 'rule', 'severity', 'source_file',
              'line', 'weight', 'source', 'destination', 'source_reset', 'destination_reset',
              'clock', 'qualifier_or_reason', 'root_family', 'closure_status', 'assertion_id',
              'related_evidence', 'proof_result', 'eco_or_tool_limit', 'native_message']
    write_csv(out_dir / 'asic_native_message_matrix.csv.gz', all_rows, fields)
    path_rows = [row for row in all_rows
                 if row['goal'] in {'cdc', 'rdc'} and row['severity'] in {'Fatal', 'Error', 'Warning'}]
    write_csv(out_dir / 'asic_path_closure_matrix.csv.gz', path_rows, fields)

    group_counts: collections.Counter[tuple[str, ...]] = collections.Counter()
    group_examples: dict[tuple[str, ...], dict[str, str]] = {}
    for row in path_rows:
        if not row['source'] and not row['destination']:
            continue
        src = BIT.sub('[*]', row['source'])
        dst = BIT.sub('[*]', row['destination'])
        key = (row['run_id'], row['goal'], row['rule'], row['severity'], row['root_family'],
               row['source_file'], src, dst, row['source_reset'], row['destination_reset'],
               row['qualifier_or_reason'])
        group_counts[key] += 1
        group_examples.setdefault(key, row)
    groups = []
    for key, count in group_counts.items():
        example = group_examples[key]
        names = ('run_id', 'goal', 'rule', 'severity', 'root_family', 'source_file', 'source',
                 'destination', 'source_reset', 'destination_reset', 'qualifier_or_reason')
        groups.append({**dict(zip(names, key)), 'count': count,
                       'example_message_id': example['message_id'],
                       'assertion_id': example['assertion_id'],
                       'related_evidence': example['related_evidence'],
                       'proof_result': example['proof_result'],
                       'eco_or_tool_limit': example['eco_or_tool_limit'],
                       'example_native_message': example['native_message'],
                       'closure_status': 'OPEN'})
    groups.sort(key=lambda row: (-row['count'], row['run_id'], row['root_family']))
    with gzip.open(out_dir / 'asic_root_cause_groups.csv.gz', 'wt', encoding='utf-8', newline='') as stream:
        group_fields = list(groups[0]) if groups else ['run_id', 'goal', 'rule', 'severity', 'root_family',
            'source_file', 'source', 'destination', 'source_reset', 'destination_reset',
            'qualifier_or_reason', 'count', 'example_message_id', 'example_native_message', 'closure_status']
        writer = csv.DictWriter(stream, fieldnames=group_fields, lineterminator='\n')
        writer.writeheader()
        writer.writerows(groups)
    summary['all_native_rows'] = len(all_rows)
    summary['path_error_warning_rows'] = len(path_rows)
    summary['path_root_groups'] = len(groups)
    summary['severity_counts_by_run'] = {
        run_id: details['parsed_severity_counts']
        for run_id, details in summary['native_runs'].items()
    }
    summary['classification_counts'] = dict(collections.Counter(row['root_family'] for row in path_rows))
    summary['xpm_rows_in_asic_native_messages'] = sum(
        row['root_family'] == 'FPGA_XPM_PATH_UNEXPECTED_IN_ASIC' for row in all_rows)
    summary_path = out_dir / 'asic_spyglass_matrix_summary.json'
    summary_path.write_text(json.dumps(summary, indent=2) + '\n')
    print(json.dumps({
        'native_rows': len(all_rows), 'error_warning_path_rows': len(path_rows),
        'root_groups': len(groups), 'runs': summary['native_runs'],
        'xpm_rows': summary['xpm_rows_in_asic_native_messages'],
    }, indent=2))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
