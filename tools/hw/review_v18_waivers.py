#!/usr/bin/env python3
"""Review the frozen candidate inventory without granting approvals."""

import argparse
from collections import Counter
import csv
import hashlib
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[2]
EVIDENCE = ROOT / "docs/evidence"
CANDIDATE = EVIDENCE / "v18-dv-candidate"
MONITOR = "verification/uvm/env/thermo5/coverage/thermo5_sku_coverage.svh"
DPD = "rtl/datapath/dpd/dpd_poly.v"
CORE = "rtl/datapath/dsm/mash11/thermo5_mash11_core.sv"
ENCODER = "rtl/datapath/dsm/mash11/thermo5_mash_fourplane_encoder.sv"
CFG = "rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv"
FIFO = "rtl/common/fifo/dsm_async_fifo.sv"
GEARBOX = "rtl/datapath/gearbox/dsm_axis14_to_core8_cdc.sv"


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def verified(ref):
    path = ROOT / ref["path"]
    if sha(path) != ref["sha256"]:
        raise ValueError(f"Artifact digest mismatch: {path}")
    return path


def native_bins(path):
    with path.open(newline="") as stream:
        return {(row["instance"], f'{row["metric"]}:{row["bin"]}'): row
                for row in csv.DictReader(stream)}


def native_instance(report, group):
    instances = set(re.findall(r"\b([\w.]+\." + re.escape(group) + r")\s*$", report, re.MULTILINE))
    if len(instances) != 1:
        raise ValueError(f"Expected one native instance for {group}, got {instances}")
    return instances.pop()


def proved(text, name):
    return bool(re.search(r"^\s*\[\s*\d+\]\s+proven\s+[^\n]+\." + re.escape(name) + r"\s*$",
                          text, re.MULTILINE))


def classify(row, native, after, report, proofs, fsm_result):
    instance, name = row["instance"], row["bin"]
    if instance.endswith("reset_mailbox_cg"):
        # This covergroup has no per-instance URG table. Record the native
        # covergroup type and bind it to the one instantiated product UVM environment.
        instance = "thermo5_sku_uvm_pkg::thermo5_sku_coverage::reset_mailbox_cg"
        if f"Summary for Group   {instance}" not in report:
            raise ValueError("Missing native mailbox group")
        ack = name.endswith("ACK")
        label = "ack" if ack else "idle"
        if not re.search(r"\[auto\[1\]\]\s+\[" + label + r"\]\s+0\s+1\s+1", report):
            raise ValueError(f"Missing native mailbox bin {name}")
        if not proved(proofs["mailbox"], "a_pending_ack_exclusive" if ack else "a_pending_has_request"):
            raise ValueError(f"Missing common-release proof for {name}")
        if ack:
            return ("MAILBOX_PENDING_ACK", instance, CFG, "READY_FOR_REVIEW",
                    "Pending and ACK update in the same core process. Both clear with core reset. The common-release proof covers the live state.")
        return ("MAILBOX_PENDING_IDLE", instance, CFG, "NEED_MORE_EVIDENCE",
                "The model proves the common-release contract. The monitor samples at core reset assertion and parent reset implementation and sampling alignment are unverified.")
    if instance.endswith("mash11_product_cg"):
        instance = native_instance(report, "mash11_product_cg")
        if not re.search(r"^\s*" + re.escape(name) + r"\s+0\s+1\s+", report, re.MULTILINE):
            raise ValueError(f"Missing native encoder bin {name}")
        return ("MASH11_LEGACY_CODE", instance, ENCODER, "READY_FOR_REVIEW",
                "All 64 valid canonical bits satisfy the one-hot codebook after Fs/4 polarity removal. Applies to the mapped Pipelined MASH11 instance only.")
    exact = native[(instance, name)]
    src = exact["source_files"]
    if (instance, name) not in after:
        return ("OBSERVED_RAW_HIT", instance, src, "REJECTED",
                "A newly accepted regression exercised the same exact native bin.")
    if src == DPD:
        if row["mode"] != "parallel" or not re.search(r"g_lane\[(?:[0-9]|1[0-5])\]\.u_dpd\.u_sat_[iq]$", instance):
            raise ValueError(f"Incorrect Parallel clamp mapping: {instance}")
        if not all(proved(proofs["dpd"], p) for p in ("a_i_clamp_unreachable", "a_q_clamp_unreachable")):
            raise ValueError("Missing scoped no-clamp proof")
        clamp_scope = ("This Parallel elaboration drives one tap, real C1=16384, and every other coefficient zero. "
                       "Eight proven stage lemmas justify both clamp flags for arbitrary samples and stalls.")
        return ("PARALLEL_DPD_IDENTITY", instance, src, "READY_FOR_REVIEW", clamp_scope)
    if src == GEARBOX:
        if exact["source_line"] != "127" or name not in {"cond:127:0/1/1/1", "cond:127:1/0/1/1"}:
            raise ValueError(f"Incorrect Generic FIFO condition mapping: {instance} {name}")
        return ("GENERIC_FIFO_COMPLEMENT", instance, src, "READY_FOR_REVIEW",
                "The elaborated Generic FIFO drives rd_empty and rd_valid from complementary values of the same registered flag.")
    if src == CORE:
        if not proved(proofs["fsm"], "a_no_live_one_to_zero"):
            raise ValueError("Missing live FSM transition proof")
        if fsm_result == "counted":
            return ("MASH11_ALIGNMENT_FSM", instance, src, "REJECTED",
                    "VCS replay shows a legal reset 1-to-0 transition counted by native URG.")
        if fsm_result == "ignored":
            return ("MASH11_ALIGNMENT_FSM", instance, src, "READY_FOR_REVIEW",
                    "The production core reached 1-to-0 on reset, which native URG omitted in the same instrumented FSM. Live 1-to-0 is formally unreachable.")
        return ("MASH11_ALIGNMENT_FSM", instance, src, "NEED_MORE_EVIDENCE",
                "The live transition is proved unreachable. Reset can write zero and reset scoring applicability remains open.")
    raise ValueError(f"Unrecognized waiver source {src}")


def fsm_scoring(replay):
    if replay is None:
        return "unverified"
    log = (replay / "sim.log").read_text()
    for marker in ("MASH11_FSM_RESET_ONE_TO_ZERO_OBSERVED", "MASH11_FSM_LIVE_ONE_TO_TWO_REPLAY_PASS"):
        if marker not in log:
            raise ValueError("FSM replay did not observe both reset and live transition scenarios")
    report = (replay / "urg/modinfo.txt").read_text()
    scope = report.split("State, Transition and Sequence Details for FSM :: output_fifo_count",1)
    if len(scope) != 2:
        raise ValueError("Missing output_fifo_count from native FSM report")
    hit = re.search(r"^'h1->'h0\s+\d+\s+(Covered|Not Covered)\s*$", scope[1],re.MULTILINE)
    if not hit:
        raise ValueError("Missing exact reset transition in native FSM report")
    return "counted" if hit[1] == "Covered" else "ignored"


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--coverage",type=Path,required=True)
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--fsm-replay",type=Path,help="FSM replay directory with native VCS and URG evidence")
    args=parser.parse_args()
    source=json.loads((CANDIDATE/"EVIDENCE.json").read_text())
    baseline=json.loads((EVIDENCE/"PRODUCT_BASELINE.json").read_text())
    encoder=EVIDENCE/"v18-refresh/mash11_encoder_properties.txt"
    if len(re.findall(r"^\s*\[\s*\d+\]\s+proven\s+[^\n]+\.a_valid_code_is_onehot\s*$",
                      encoder.read_text(),re.MULTILINE)) != 64:
        raise ValueError("Expected 64 proven MASH11 encoder lanes")
    proofs={name:verified(source["formal"][key]["properties.txt"]).read_text()
            for name,key in (("mailbox","common_sync"),("dpd","identity_composed"),("fsm","fsm"))}
    if "assign rd_valid = !rd_empty_q;" not in (ROOT/FIFO).read_text() or "assign rd_empty = rd_empty_q;" not in (ROOT/FIFO).read_text():
        raise ValueError("Generic FIFO valid/empty source differs from the review")
    tb=(ROOT/"verification/uvm/tb/thermo5_sku_uvm_tb.sv").read_text()
    for binding in ("identity_c1 = 16'd16384", ".dpd_active_taps(3'd1)", ".DPD_MAX_TAPS(1)",
                    ".c1_re({48'd0,identity_c1})", ".c1_im(64'd0)", ".c3_re(64'd0)",
                    ".c3_im(64'd0)", ".c5_re(64'd0)", ".c5_im(64'd0)"):
        if binding not in tb:
            raise ValueError(f"Missing Parallel configuration binding: {binding}")
    cache={}
    for sku in ("ef1","mash11"):
        for mode in ("parallel","axi_lite"):
            original=source["coverage"][sku][mode]
            cache[sku,mode] = (native_bins(verified(original["code_gaps.csv"])),
                               native_bins(args.coverage/sku/mode/"code_gaps.csv"),
                               verified(original["grpinfo.txt"]).read_text())
    fsm_result=fsm_scoring(args.fsm_replay)
    reviewed=[]
    with (CANDIDATE/"WAIVER_REVIEW.csv").open(newline="") as stream:
        for n,row in enumerate(csv.DictReader(stream),1):
            if row["approval_record"]:
                raise ValueError("This baseline does not carry an approved waiver record")
            sku,mode=row["sku"],row["mode"]
            bucket,instance,rtl,result,reason=classify(
                row,*cache[sku,mode],proofs,fsm_result)
            reviewed.append(dict(candidate_id=f"W{n:03d}",root_cause=bucket,sku=sku,mode=mode,
                                 native_instance=instance,bin=row["bin"],review_status=result,
                                 rtl_path=rtl,rtl_file_sha256=sha(ROOT/rtl),
                                 sku_rtl_sha256=baseline["skus"][sku]["rtl_sha256"],
                                 binding_configuration_sha256=baseline["skus"][sku]["uvm_bindings"][
                                     "parallel_config" if mode=="parallel" else mode]["source_configuration_sha256"],
                                 monitor_sha256=sha(ROOT/MONITOR) if bucket.startswith(("MAILBOX","MASH11_LEGACY")) else "",
                                 proof=row["proof"],scope=row["scope"],review_basis=reason,
                                 approval_status="UNAPPROVED",approval_record=""))
    if len(reviewed)!=540:
        raise ValueError("Review did not cover all 540 frozen candidates")
    args.output.mkdir(parents=True,exist_ok=True)
    with (args.output/"WAIVER_REVIEW.csv").open("w",newline="") as stream:
        writer=csv.DictWriter(stream,fieldnames=list(reviewed[0]),lineterminator="\n")
        writer.writeheader()
        writer.writerows(reviewed)
    stats=Counter((row["root_cause"],row["review_status"]) for row in reviewed)
    with (args.output/"WAIVER_GROUPS.csv").open("w",newline="") as stream:
        writer=csv.writer(stream,lineterminator="\n")
        writer.writerow(("root_cause","review_status","count"))
        writer.writerows((*key,value) for key,value in sorted(stats.items()))


if __name__=="__main__":
    main()
