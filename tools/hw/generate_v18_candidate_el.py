#!/usr/bin/env python3
"""Generate audited candidate or officially approved .el exclusion files (code + covergroup)."""

from __future__ import annotations

import argparse
from collections import Counter, defaultdict
import csv
import gzip
from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[2]


def _norm_expr(text: str) -> str:
    if "EXPRESSION " in text:
        text = text.split("EXPRESSION ", 1)[1]
    text = re.split(r"\s+-+\d+-+", text, maxsplit=1)[0]
    return re.sub(r"\s+", "", text)


def _branch_tokens(text: str) -> list[str]:
    return re.findall(r"default|\d+'[bhd][0-9a-fA-FxXzZ_]+|[A-Za-z_]\w*|[01]|-", text)


def _load_code_bins(
    closure_csv: Path,
    allowed_dispositions: set[str],
) -> dict[tuple[str, str], dict[tuple[str, str], list[dict[str, str]]]]:
    grouped: dict[tuple[str, str], dict[tuple[str, str], list[dict[str, str]]]] = defaultdict(lambda: defaultdict(list))
    with gzip.open(closure_csv, "rt", newline="", encoding="utf-8") as handle:
        for row in csv.DictReader(handle):
            if row["disposition"] not in allowed_dispositions:
                continue
            grouped[(row["sku"], row["mode"])][(row["instance"], row["metric"])].append(row)
    return grouped


def _load_functional_bins(
    func_csv: Path | None,
    allowed_statuses: set[str],
) -> dict[tuple[str, str], dict[str, dict[str, list[dict[str, str]]]]]:
    grouped: dict[tuple[str, str], dict[str, dict[str, list[dict[str, str]]]]] = defaultdict(
        lambda: defaultdict(lambda: defaultdict(list))
    )
    if func_csv is None or not func_csv.is_file():
        return grouped
    with func_csv.open(newline="", encoding="utf-8") as handle:
        for row in csv.DictReader(handle):
            if row["closure_status"] not in allowed_statuses:
                continue
            cg_short = row["group"].split("::")[-1]
            grouped[(row["sku"], row["mode"])][cg_short][row["item"]].append(row)
    return grouped


def _format_grp_token(tok: str) -> str:
    tok = tok.strip()
    if tok.startswith("auto["):
        return tok
    return f'"{tok}"'


def _emit_group_exclusions(
    func_by_cg: dict[str, dict[str, list[dict[str, str]]]],
    dump_dir: Path,
    out_lines: list[str],
) -> int:
    if not func_by_cg:
        return 0
    tb_def = dump_dir / "fullexclude.tb_def"
    if not tb_def.is_file():
        return 0

    cg_meta: dict[str, tuple[str, str, str]] = {}
    checksum = annotation = None
    for line in tb_def.read_text(encoding="utf-8", errors="replace").splitlines():
        if line.startswith("// CHECKSUM:"):
            checksum = line[3:]
        elif line.startswith("// ANNOTATION:"):
            annotation = line[3:]
        elif line.startswith("// covergroup "):
            cg_hdr = line[3:].strip()
            cg_short = cg_hdr.split("::")[-1]
            if checksum and annotation:
                cg_meta[cg_short] = (checksum, annotation, cg_hdr)

    emitted = 0
    out_lines.append("")
    out_lines.append("// ----------------------------------------------------------------------------")
    out_lines.append("// Functional & Cross Covergroup Exclusions")
    out_lines.append("// ----------------------------------------------------------------------------")
    for cg_short in sorted(func_by_cg):
        if cg_short not in cg_meta:
            raise KeyError(f"Covergroup {cg_short} not found in {tb_def}")
        checksum, annotation, cg_hdr = cg_meta[cg_short]
        out_lines.append(checksum)
        out_lines.append(annotation)
        out_lines.append(cg_hdr)
        for item_name, rows in sorted(func_by_cg[cg_short].items()):
            ids = ",".join(r["closure_id"] for r in rows)
            out_lines.append(f"\t// Closure IDs: {ids} | {rows[0]['technical_disposition']} | {rows[0]['scope']}")
            out_lines.append(f'\tcoveritem "{item_name}"')
            kind = rows[0]["kind"]
            if kind == "functional":
                bins_str = ", ".join(_format_grp_token(r["bin"]) for r in rows)
                out_lines.append(f"\t\tbins {bins_str}")
                emitted += len(rows)
            else:
                for r in rows:
                    if "," in r["bin"]:
                        parts = [f"{{{_format_grp_token(p)}}}" for p in r["bin"].split(",")]
                        out_lines.append(f"\t\tbins {{{', '.join(parts)}}}")
                    else:
                        out_lines.append(f"\t\tbins {_format_grp_token(r['bin'])}")
                    emitted += 1
    return emitted


def _emit_for_config(
    sku: str,
    mode: str,
    bins_by_inst_metric: dict[tuple[str, str], list[dict[str, str]]],
    func_by_cg: dict[str, dict[str, list[dict[str, str]]]],
    dump_dir: Path,
    out_el: Path,
    approved: bool,
) -> dict[str, object]:
    if approved:
        header = [
            "// ============================================================================",
            f"// OFFICIALLY APPROVED EXCLUSION FILE — Thermo5 V1.8 Signoff ({sku.upper()} {mode})",
            "// Approved by: Project Owner (explicit user sign-off on 2026-12-08 09:12 SGT)",
            "// Golden RTL (rtl/): UNMODIFIED",
            "// Generated strictly from APPROVED rows in CODE_BIN_CLOSURE.csv.gz and",
            "// APPROVED_SCOPED_WAIVER rows in FUNCTIONAL_BIN_CLOSURE_LEDGER.csv.",
            "// Retained Obligations: SoC parent common-reset integration check (F012/F038)",
            "// and SW RUN_ACTIVE-before-STOP / idle-before-RUN contract (F005-F010, F024-F029).",
            "// ============================================================================",
            "",
        ]
    else:
        header = [
            "// ============================================================================",
            f"// UNAPPROVED CANDIDATE EXCLUSION FILE — {sku.upper()} {mode} (DRY-RUN PREVIEW ONLY)",
            "// Official Signoff Status: approved = 0 (approved_adjusted = null)",
            "// Generated strictly from READY_FOR_REVIEW rows in CODE_BIN_CLOSURE.csv.gz.",
            "// No OPEN or HIT bin is included in this file.",
            "// ============================================================================",
            "",
        ]
    out_lines = list(header)
    matched_keys: set[tuple[str, str, str, str]] = set()
    selected_counts: Counter[str] = Counter()

    for metric, ext in (("line", "line"), ("cond", "cond"), ("branch", "branch"), ("toggle", "tgl")):
        dump_path = dump_dir / f"fullexclude.{ext}"
        text = dump_path.read_text(encoding="utf-8", errors="replace")
        checksum = module = instance = None
        source_line = None
        emitted_entries: set[tuple[str, str]] = set()

        for line in text.splitlines():
            if line.startswith("// CHECKSUM:"):
                checksum = line[3:]
                continue
            if line.startswith('// ANNOTATION: "ModuleName:'):
                module = line[3:]
                continue
            if line.startswith("// INSTANCE:"):
                instance = line[13:].strip()
                continue
            if "LineNumber:" in line:
                match = re.search(r"LineNumber:\s*(\d+)", line)
                if match:
                    source_line = int(match.group(1))
                continue

            if not instance:
                continue
            rows = bins_by_inst_metric.get((instance, metric), [])
            if not rows:
                continue

            entries: list[tuple[str, dict[str, str]]] = []
            if metric == "line" and line.startswith("// Block "):
                stmt_match = re.search(r'^// Block \d+ "\d+" "(.*)"$', line)
                stmt = stmt_match.group(1) if stmt_match else ""
                for row in rows:
                    target_line = int(row["bin"].split(":")[0])
                    if target_line == source_line:
                        if stmt.startswith(("if (", "case (", "else if (")):
                            continue
                        entries.append((line[3:], row))
            elif metric == "cond" and line.startswith("// Condition "):
                vec_match = re.search(r'\(\d+ "([01\-]+)"\)$', line)
                expr_match = re.search(r'// Condition \d+ "\d+" "(.*) 1 -1"', line)
                if vec_match and expr_match and source_line is not None:
                    vec = vec_match.group(1)
                    expr_norm = _norm_expr(expr_match.group(1))
                    for row in rows:
                        r_line, r_vec = row["bin"].split(":", 1)
                        if int(r_line) != source_line:
                            continue
                        if r_vec.replace("/", "") != vec:
                            continue
                        if _norm_expr(row["condition_expression"]) == expr_norm:
                            entries.append((line[3:], row))
            elif metric == "branch" and line.startswith("// Branch "):
                b_match = re.match(r'^// Branch \d+ "\d+" "(.*?)" \(\d+\) "(.*)"$', line)
                if b_match and source_line is not None:
                    hdr_expr, tail = b_match.groups()
                    hdr_tokens = _branch_tokens(hdr_expr)
                    tail_tokens = _branch_tokens(tail)
                    dec_tokens = tail_tokens[len(hdr_tokens):] if tail_tokens[:len(hdr_tokens)] == hdr_tokens else tail_tokens
                    for row in rows:
                        r_line, r_dec = row["bin"].split(":", 1)
                        if int(r_line) == source_line and _branch_tokens(r_dec) == dec_tokens:
                            entries.append((line[3:], row))
            elif metric == "toggle" and line.startswith("// Toggle "):
                t_match = re.fullmatch(r'// Toggle (\S+) (".*")', line)
                if t_match:
                    signal, signature = t_match.groups()
                    for row in rows:
                        sig_name, direction = row["bin"].split(":", 1)
                        if sig_name == signal or sig_name.startswith(signal + "["):
                            suffix = sig_name[len(signal):]
                            dir_tok = direction.replace("_to_", "to")
                            if suffix:
                                entry = f"Toggle {dir_tok} {signal} {suffix} {signature}"
                            else:
                                entry = f"Toggle {dir_tok} {signal} {signature}"
                            entries.append((entry, row))

            for entry, row in entries:
                key = (instance, entry)
                if key not in emitted_entries:
                    emitted_entries.add(key)
                    if checksum:
                        out_lines.append(checksum)
                    if module:
                        out_lines.append(module)
                    out_lines.append(f"INSTANCE: {instance}")
                    out_lines.append(f'// Evidence: {row["evidence"]} | {row["reason"]}')
                    out_lines.append(entry)
                    selected_counts[metric] += 1
                matched_keys.add((row["instance"], row["metric"], row["bin"], row["condition_expression"]))

    grp_emitted = _emit_group_exclusions(func_by_cg, dump_dir, out_lines)
    if grp_emitted:
        selected_counts["group"] = grp_emitted

    out_el.parent.mkdir(parents=True, exist_ok=True)
    out_el.write_text("\n".join(out_lines) + "\n", encoding="utf-8")

    all_rows = [r for rows in bins_by_inst_metric.values() for r in rows]
    unmatched = [
        (r["instance"], r["metric"], r["bin"])
        for r in all_rows
        if (r["instance"], r["metric"], r["bin"], r["condition_expression"]) not in matched_keys
    ]
    return {
        "sku": sku,
        "mode": mode,
        "ready_rows": len(all_rows),
        "matched_rows": len(all_rows) - len(unmatched),
        "unmatched_rows": len(unmatched),
        "unmatched_sample": unmatched[:10],
        "selected_entries": dict(selected_counts),
        "el_path": str(out_el),
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--closure-csv", type=Path, default=ROOT / "docs/evidence/v18-cov100-closure/CODE_BIN_CLOSURE.csv.gz")
    parser.add_argument("--functional-csv", type=Path, default=ROOT / "docs/evidence/v18-cov100-closure/FUNCTIONAL_BIN_CLOSURE_LEDGER.csv")
    parser.add_argument("--dump-root", type=Path, default=ROOT / "runs/v18-cov100.oppnlm/excl_dump")
    parser.add_argument("--out-dir", type=Path)
    parser.add_argument("--approved", action="store_true", help="Emit officially approved .el files (code + group)")
    args = parser.parse_args()

    out_dir = args.out_dir or (
        ROOT / ("docs/evidence/v18-cov100-closure/approved_el" if args.approved else "docs/evidence/v18-cov100-closure/candidate_el")
    )
    suffix = "approved.el" if args.approved else "candidate.el"
    code_disps = {"APPROVED"} if args.approved else {"READY_FOR_REVIEW"}
    func_statuses = {"APPROVED_SCOPED_WAIVER"} if args.approved else set()

    grouped = _load_code_bins(args.closure_csv, code_disps)
    func_grouped = _load_functional_bins(args.functional_csv if args.approved else None, func_statuses)

    for sku in ("ef1", "mash11"):
        for mode in ("parallel", "axi_lite"):
            summary = _emit_for_config(
                sku,
                mode,
                grouped[(sku, mode)],
                func_grouped[(sku, mode)],
                args.dump_root / sku / mode,
                out_dir / f"{sku}_{mode}_{suffix}",
                approved=args.approved,
            )
            print(
                f"{sku}/{mode}: rows={summary['ready_rows']} matched={summary['matched_rows']} "
                f"unmatched={summary['unmatched_rows']} entries={summary['selected_entries']}"
            )
            if summary["unmatched_sample"]:
                for u in summary["unmatched_sample"]:
                    print("  UNMATCHED:", u)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
