#!/usr/bin/env python3
"""Compare four raw URG populations and qualify exact, unapproved code waivers."""

import argparse
from collections import Counter
import csv
import gzip
import hashlib
import io
import json
from pathlib import Path
import re
import sys

from run_v18_product_refresh import CONFIG, ROOT

sys.path.insert(0, str(ROOT / "tools/hw"))
from thermo5_coverage_open_inventory import collect, summarize
from thermo5_coverage_denominator import fsm_inventory

DUT = "dsm_v13_multi_sku_uvm_tb.g_product.selected_product_sku.dut"
CFG = "rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv"
PARALLEL = "rtl/interface/axis/tid32_thermo5_axis_frontend_tx.sv"
FRONTEND = "rtl/core/tid32_thermo5_frontend_tx.sv"
DPD_VECTOR = "rtl/datapath/dpd/dpd_vector16_memory_poly.sv"
DPD_LANE = "rtl/datapath/dpd/dpd_memory_poly_core.v"
TB = "verification/uvm/tb/thermo5_sku_uvm_tb.sv"
COEFFICIENTS = ("c1_re", "c1_im", "c3_re", "c3_im", "c5_re", "c5_im")
VECTOR_SCOPE = DUT + ".u_frontend.g_memory_dpd.u_memory_dpd"
AXIL = "rtl/core/tid32_thermo5_axi_lite_axis_frontend_tx.sv"
MASH_STAGE = "rtl/datapath/dsm/mash11/thermo5_mash_cartesian_stage.sv"
MASH_CORE = "rtl/datapath/dsm/mash11/thermo5_mash11_core.sv"
MASH_STAGE1_SCOPE = DUT + ".u_frontend.g_mash11_product.u_mash11.u_mash_core.u_stage1"
INTERP = "rtl/datapath/interpolation/dsm_interp_x2_centered_cubic_vector.sv"
INTERP_STAGE = {
    1: (
        {"in_tail", "q0_tail", "q1_tail", "drop_head_tail"},
        {"67:1/0", "70:1/0", "286:1/0", "290:0/1", "290:1/1", "334:1/0", "342:1/0"},
        ("interp1", ("a_no_incoming_tail",), "Stage 1 has no incoming tail or queued tail."),
    ),
    2: (
        {"out_tail", "tail_pending_q", "tail_output", "tail_fire"},
        {"70:1/0/1/1", "73:1/0/1", "73:1/1/0", "73:1/1/1", "82:1/0", "83:0/1",
         "83:1/1", "84:1/0/1", "85:1/0"},
        ("interp2", ("a_no_appended_tail",), "Stage 2 consumes tail metadata and never appends an output tail."),
    ),
}
CFG_RULES = {
    ("line", "142:0"): ("a_coeff_read_default_unreachable", "Coefficient reads pass the masked-address decoder."),
    ("branch", "135:default"): ("a_coeff_read_default_unreachable", "Coefficient reads pass the masked-address decoder."),
    ("branch", "190:0/-/-/-/-/1/0/-/default/-/-/-/-/-/-/-/-/-"): (
        "a_write_case_default_unreachable", "An OKAY write decodes only explicit register addresses."),
    ("cond", "93:0/1/1"): ("a_line88_tuple_unreachable", "BVALID precludes a full pair of pending or taken write channels."),
    ("line", "366:0"): ("a_mailbox_guard_unreachable", "The mailbox cannot change while its request is tracked."),
    ("branch", "358:0/0/1/-"): ("a_mailbox_guard_unreachable", "The mailbox cannot change while its request is tracked."),
}


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def display(path):
    return str(path.relative_to(ROOT) if path.is_relative_to(ROOT) else path)


def parallel_binding():
    """Check the four concrete links that keep Parallel DPD input pins static."""
    src = {path: re.sub(r"\s+", "", (ROOT / path).read_text())
           for path in (TB, PARALLEL, FRONTEND, DPD_VECTOR, DPD_LANE)}
    fixed = {TB: ["logic[15:0]identity_c1=16'd16384;", ".DPD_MAX_TAPS(1)", ".BYPASS_DPD(1'b0)",
                  ".dpd_active_taps(3'd1)", ".c1_re({48'd0,identity_c1})",
                  *(f".{name}(64'd0)" for name in COEFFICIENTS[1:])],
             PARALLEL: [".MAX_TAPS(DPD_MAX_TAPS)", ".DPD_LANES(16)", ".dpd_active_taps(dpd_active_taps)",
                        *(f".{name}({name}[DPD_MAX_TAPS*16-1:0])" for name in COEFFICIENTS)],
             FRONTEND: ["parameterintCOEFF_W=16", ".active_taps(dpd_active_taps)", ".MAX_TAPS(MAX_TAPS)",
                        ".LANES(DPD_LANES)", ".COEFF_W(COEFF_W)",
                        *(f".{name}({name})" for name in COEFFICIENTS)],
             DPD_VECTOR: ["lane<LANES", ".active_taps(active_taps)", ".MAX_TAPS(MAX_TAPS)", ".COEFF_W(COEFF_W)",
                          *(f".{name}({name})" for name in COEFFICIENTS)]}
    for path, expected in fixed.items():
        if not all(fragment in src[path] for fragment in expected):
            raise ValueError(f"Parallel DPD binding changed: {path}")
    if src[TB].count("identity_c1") != 2:
        raise ValueError("Parallel identity coefficient can have another reference or driver")
    return {key: sha(ROOT / key) for key in src}


def fixed_parallel_input(row):
    instance, source = row["instance"], row["source_files"]
    if instance == DUT and source == PARALLEL:
        width, selector = 64, "dpd_active_taps"
    elif instance == DUT + ".u_frontend" and source == FRONTEND:
        width, selector = 16, "dpd_active_taps"
    elif instance == VECTOR_SCOPE and source == DPD_VECTOR:
        width, selector = 16, "active_taps"
    elif source == DPD_LANE and re.fullmatch(re.escape(VECTOR_SCOPE) + r"\.g_lane\[(?:[0-9]|1[0-5])\]\.u_dpd", instance):
        width, selector = 16, "active_taps"
    else:
        return False
    match = re.fullmatch(r"(\w+)\[(\d+)\]:(?:0_to_1|1_to_0)", row["bin"])
    return bool(match and ((match[1] == selector and int(match[2]) < 3) or
                           (match[1] in COEFFICIENTS and int(match[2]) < width)))


def exact_qualification(row, mode):
    if row["source_files"] == INTERP:
        for stage, (signals, conditions, qualification) in INTERP_STAGE.items():
            instance = DUT + f".u_frontend.g_interp{stage}_centered.u_interp_{stage}"
            if row["instance"] != instance:
                continue
            metric, target = row["metric"], row["bin"]
            if metric == "toggle" and target.split(":")[0] in signals:
                return qualification
            if metric == "cond" and target in conditions:
                return qualification
            if stage == 1 and (metric, target) in {("line", "291:0"), ("line", "292:0"), ("branch", "290:1")}:
                return qualification
    if row["metric"] != "toggle":
        return None
    value = re.fullmatch(r"(\w+)(?:\[(\d+)\])?:(?:0_to_1|1_to_0)", row["bin"])
    if not value:
        return None
    signal, bit = value.groups()
    instance, source = row["instance"], row["source_files"]
    lane = source == DPD_LANE and re.fullmatch(re.escape(VECTOR_SCOPE) + r"\.g_lane\[(?:[0-9]|1[0-5])\]\.u_dpd", instance)
    if mode == "parallel" and lane and bit is None and signal in {"sat_i", "sat_q", "sat_out"}:
        return ("identity", ("a_i_clamp_unreachable", "a_q_clamp_unreachable"),
                "The scoped identity proof holds both clamp flags low. The output is their OR.")
    if source == MASH_STAGE and instance == MASH_STAGE1_SCOPE and signal in {
            "in_companion_data", "gt_companion_data"} and bit is not None and int(bit) < 64:
        return ("companion", ("a_unused_companion_zero",),
                "The Stage 1 companion input and output are both zero in the product core.")
    if mode != "axi_lite" or bit is None:
        return None
    if instance == DUT + ".u_cfg" and source == CFG:
        images = {"cfg_mailbox_q", "cfg_pending_core", "cfg_active_core", "cfg_for_dpd"}
        if (signal in images and 384 <= int(bit) <= 386) or (signal == "dpd_active_taps" and int(bit) < 3):
            return ("one_tap", ("a_mailbox_one_tap", "a_product_image_one_tap"),
                    "The admitted COMMIT image and reset images select one tap in this elaboration.")
    selector = ((instance == DUT and source == AXIL) or
                (instance == DUT + ".u_frontend" and source == FRONTEND)) and signal == "dpd_active_taps"
    selector |= bool(((instance == VECTOR_SCOPE and source == DPD_VECTOR) or lane) and signal == "active_taps")
    if selector and int(bit) < 3:
        return ("one_tap", ("a_mailbox_one_tap", "a_product_image_one_tap"),
                "The product one-tap selector feeds these port bits through the mapped DPD hierarchy.")
    return None


def native(report):
    rows, totals = collect(report, DUT)
    by_key = {(row["instance"], row["metric"], row["bin"], row["condition_expression"]): row for row in rows}
    if len(by_key) != len(rows):
        raise ValueError(f"Duplicate code bin in {report}")
    native_totals = summarize(rows, totals)["metric_totals"]
    fsm = [row for row in fsm_inventory(report, DUT) if row["ownership"] == "PROJECT_RTL"]
    for metric in ("states", "transitions", "sequences"):
        selected = [row for row in fsm if row["metric"] == metric and row["total"]]
        if selected:
            native_totals[f"fsm_{metric}"] = {
                field: sum(row[field] for row in selected) for field in ("total", "covered", "missing")
            }
    return by_key, native_totals


def qualify(row, sku, mode, candidates, proof, supplemental):
    instance = row["instance"]
    identity = f'{row["metric"]}:{row["bin"]}'
    candidate = candidates.get((sku, mode, instance, identity))
    if candidate and candidate["rtl_path"] == row["source_files"]:
        if sha(ROOT / row["source_files"]) != candidate["rtl_file_sha256"]:
            raise ValueError(f"Waiver source differs: {candidate['candidate_id']}")
        return "READY_FOR_REVIEW", candidate["candidate_id"], candidate["review_basis"]
    if mode == "parallel" and row["metric"] == "toggle" and fixed_parallel_input(row):
        return ("READY_FOR_REVIEW", "PARALLEL_DPD_STATIC_INPUT",
                "One-tap Parallel identity coefficients and tap-selector bits are fixed through the mapped port chain.")
    extra = exact_qualification(row, mode)
    if extra:
        name, properties, reason = extra
        if name in supplemental:
            path, proved = supplemental[name]
            if set(properties) <= proved:
                return "READY_FOR_REVIEW", f"{display(path)}#{'+'.join(properties)}", reason
    if proof and mode == "axi_lite" and instance == DUT + ".u_cfg" and row["source_files"] == CFG:
        rule = CFG_RULES.get((row["metric"], row["bin"]))
        if rule and rule[0] == "a_line88_tuple_unreachable":
            # This invariant checks the negation of a conjunction directly.
            outcome = r"proven[ \t]+"
        else:
            outcome = r"proven[ \t]+\(non_vacuous\)[ \t]+"
        if rule:
            for report, content in proof.items():
                if re.search(rf"\b{outcome}-[ \t]+\S+\.{rule[0]}$", content, re.M):
                    return "READY_FOR_REVIEW", f"{display(report)}#{rule[0]}", rule[1]
    return "OPEN", "", ""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=Path)
    parser.add_argument("after", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--cfg-proof", type=Path, action="append", default=[])
    names = ("one-tap", "companion", "identity", "interp1", "interp2")
    for name in names:
        parser.add_argument(f"--{name}-proof", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=False)
    binding = parallel_binding()
    proofs = {report.resolve(): report.read_text() for report in args.cfg_proof}
    supplemental = {}
    for name in (name.replace("-", "_") for name in names):
        if path := getattr(args, f"{name}_proof"):
            proved = set(re.findall(r"^\s*\[\s*\d+\][ \t]+proven[ \t]+(?:\(non_vacuous\)[ \t]+)?-[ \t]+\S+\.(\w+)$",
                                    path.read_text(), re.M))
            supplemental[name] = (path.resolve(), proved)
    reference = ROOT / "docs/evidence/v18-dv-final/WAIVER_REVIEW.csv"
    with reference.open(newline="") as handle:
        candidates = {(r["sku"], r["mode"], r["native_instance"], r["bin"]): r
                      for r in csv.DictReader(handle) if r["review_status"] == "READY_FOR_REVIEW"}
    ledger = []
    summary = {}
    for sku in CONFIG:
        for mode in ("parallel", "axi_lite"):
            suffix = Path(sku) / mode / "urg_raw"
            baseline, baseline_totals = native(args.before / suffix)
            updated, updated_totals = native(args.after / suffix)
            if updated.keys() - baseline.keys():
                raise ValueError(f"Coverage regression in {sku}/{mode}")
            for metric, totals in baseline_totals.items():
                if totals["total"] != updated_totals[metric]["total"]:
                    raise ValueError(f"Denominator changed in {sku}/{mode}/{metric}")
            scope_rows = []
            for key, row in baseline.items():
                if key not in updated:
                    state, evidence, reason = "HIT", display((args.after / suffix).resolve()), "Hit in the native URG union."
                else:
                    state, evidence, reason = qualify(row, sku, mode, candidates, proofs, supplemental)
                scope_rows.append(dict(sku=sku, mode=mode, **row, disposition=state, evidence=evidence,
                                       reason=reason, approved=False))
            summary[f"{sku}/{mode}"] = dict(
                before=baseline_totals, after=updated_totals,
                newly_hit=dict(Counter(r["metric"] for r in scope_rows if r["disposition"] == "HIT")),
                remaining=dict(Counter(r["metric"] for r in scope_rows if r["disposition"] != "HIT")),
                candidates=dict(Counter(r["metric"] for r in scope_rows if r["disposition"] == "READY_FOR_REVIEW")),
                approved=0, approved_adjusted=None,
                before_dashboard_sha256=sha(args.before / suffix / "dashboard.txt"),
                after_dashboard_sha256=sha(args.after / suffix / "dashboard.txt"),
            )
            ledger.extend(scope_rows)

    # Stable compressed output keeps the complete instance-level inventory compact.
    data_path = args.output / "CODE_BIN_CLOSURE.csv.gz"
    with data_path.open("wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", mtime=0) as stream:
        with io.TextIOWrapper(stream, newline="") as handle:
            writer = csv.DictWriter(handle, fieldnames=list(ledger[0]), lineterminator="\n")
            writer.writeheader()
            writer.writerows(ledger)
    (args.output / "CODE_COVERAGE.json").write_text(json.dumps(summary, indent=2) + "\n")
    (args.output / "PARALLEL_DPD_BINDING.json").write_text(json.dumps(binding, indent=2) + "\n")


if __name__ == "__main__":
    main()
