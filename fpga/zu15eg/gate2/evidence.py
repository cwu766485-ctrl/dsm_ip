"""Index Gate 2 evidence without treating missing tool results as passes."""
import argparse
import hashlib
import json
import re
import sys
from pathlib import Path
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
sys.path.insert(0, str(HERE.parent))
from gate1b.qualify import inspect, REPORTS
from qualify import inspect_skew, inspect_gray_constraint


def sha256(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def artifacts(folder, names):
    return {name: sha256(folder / name) for name in names if (folder / name).is_file()}


def read_log(path):
    if not path.is_file():
        return ""
    raw = path.read_bytes()
    encoding = "utf-16" if raw.startswith((b"\xff\xfe", b"\xfe\xff")) else "utf-8"
    return raw.decode(encoding, errors="replace")


def check_baseline(folder):
    previous = json.loads((ROOT / "docs/verification/v111-gate1b/evidence.json").read_text())
    checked = 0
    for route in previous["routes"].values():
        for group, directory in (("build_artifacts_sha256", route["output_directory"]),
                                 ("simulation_evidence_sha256", route["simulation_directory"])):
            for path, digest in route[group].items():
                if sha256(folder / directory / path) != digest:
                    raise ValueError(f"Gate 1B evidence changed: {directory}/{path}")
                checked += 1
        if "image_log_sha256" in route:
            if sha256(folder / route["output_directory"] / "image.log") != route["image_log_sha256"]:
                raise ValueError("Gate 1B image log changed")
            checked += 1
    for item in previous["full_rate"].values():
        for path, digest in item["artifacts_sha256"].items():
            if sha256(folder / item["output_directory"] / path) != digest:
                raise ValueError(f"Gate 1B full-rate evidence changed: {path}")
            checked += 1
    for item in previous["supporting_evidence_sha256"].values():
        if sha256(folder / item["path"]) != item["sha256"]:
            raise ValueError(f"Gate 1B supporting evidence changed: {item['path']}")
        checked += 1
    return {"status": "PASS", "matched_artifacts": checked}


def simulation(folder, sku, expected, marker, dpi=False):
    logs = ("simulate.log", "soc_capture.csv") if dpi else (
        "vivado.log", "project/gate2.sim/sim_1/behav/xsim/soc_capture.csv",
        "project/gate2.sim/sim_1/behav/xsim/simulate.log")
    transcript = read_log(folder / logs[0])
    golden = read_log(folder / "golden_compare.log")
    cases = re.findall(rf"(?m)^GATE2_GOLDEN_PASS {sku} (\w+) words=(\d+) planes=4\s*$", golden)
    return {
        "directory": folder.name,
        "status": ("PASS" if marker in transcript and dict(cases) == expected and
                   not re.search(r"(?m)^(Fatal:|Error:|Fatal-)", transcript) else
                   "FAIL" if transcript else "NOT_RUN"),
        "words": sum(int(words) for _, words in cases),
        "sha256": artifacts(folder, (*logs, "golden_compare.log", "profile.tsv")),
    }


def implementation(folder):
    checkpoints = (
        "project/gate2.runs/synth_1/thermo5_gate2_top.dcp",
        *(f"project/gate2.runs/impl_1/thermo5_gate2_top_{stage}.dcp"
          for stage in ("opt", "placed", "physopt", "routed")),
    )
    names = (*REPORTS, "bus_skew.rpt", *checkpoints, "gate2.bit", "gate2.ltx", "gate2.xsa",
             "preimplementation.xsa", "profile.tsv", "vivado.log", "vivado-retry.log",
             "image-bit.log", "image-xsa.log",
             "project/gate2.runs/impl_1/thermo5_gate2_top_methodology_drc_routed.rpt")
    output = {"directory": folder.name, "status": "NOT_RUN", "image": "NOT_RUN",
              "sha256": artifacts(folder, names)}
    if (folder / checkpoints[0]).is_file():
        output["status"] = "SYNTH_COMPLETE"
    if all((folder / path).is_file() for path in (*REPORTS, "bus_skew.rpt")):
        output.update(inspect(folder))
        try:
            output["bus_skew_slack_ns"] = inspect_skew(folder)
        except ValueError as exc:
            output.update(bus_skew_slack_ns=None, bus_skew_error=str(exc))
        output["gray_constraint_valid"] = inspect_gray_constraint(folder)
        output["status"] = ("PASS" if output["timing_gate"] == "PASS" and
                            output["bus_skew_slack_ns"] is not None and output["bus_skew_slack_ns"] >= 0 and
                            output["gray_constraint_valid"] else "FAIL")
    initial = folder / "initial-segmented"
    if initial.is_dir():
        output["initial_attempt_sha256"] = artifacts(initial, (*REPORTS, "bus_skew.rpt",
            *(f"impl_1/thermo5_gate2_top_{stage}.dcp" for stage in ("opt", "placed", "physopt", "routed")),
            "vivado.log",
            "impl_1/thermo5_gate2_top_methodology_drc_routed.rpt"))
    if all((folder / file).is_file() for file in ("gate2.bit", "gate2.ltx", "gate2.xsa")):
        bit = (folder / "gate2.bit").read_bytes()
        with ZipFile(folder / "gate2.xsa") as z:
            names = z.namelist()
            bit_files = [name for name in names if name.endswith(".bit")]
            valid = bool(bit_files) and any(z.read(name) == bit for name in bit_files)
            valid = valid and z.testzip() is None
        if valid and b"\xaa\x99\x55\x66" in bit[:65536] and output["status"] == "PASS":
            output["image"] = "GENERATED"
        else:
            output["image"] = "INVALID"
    return output


def firmware(folder, build):
    elf = folder / "gate2_tx/build/gate2_tx.elf"
    if not elf.is_file():
        return {"directory": folder.name, "status": "NOT_RUN"}
    header = elf.read_bytes()[:20]
    aarch64 = header.startswith(b"\x7fELF\x02\x01") and int.from_bytes(header[18:20], "little") == 183
    result = {"directory": folder.name, "status": "LINKED_A53_UNBOUND" if aarch64 else "INVALID",
              "sha256": sha256(elf)}
    manifest = folder / "firmware_manifest.json"
    if manifest.is_file() and aarch64:
        identity = json.loads(manifest.read_text())
        if identity["elf_sha256"] != result["sha256"]:
            raise ValueError("Firmware hash differs from its build identity")
        for source, digest in identity.get("sources_sha256", {}).items():
            if sha256(ROOT / source) != digest:
                raise ValueError(f"Firmware source changed after compilation: {source}")
        for name, mode in (("gate2.xsa", "RELEASE"), ("preimplementation.xsa", "PREIMPLEMENTATION")):
            if (build / name).is_file() and sha256(build / name) == identity["xsa_sha256"]:
                result.update(status=f"LINKED_A53_{mode}", xsa_sha256=identity["xsa_sha256"])
                break
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runs", type=Path)
    parser.add_argument("selection", type=Path, help="JSON map of the selected run directories")
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    root = args.runs
    selected = json.loads(args.selection.read_text())
    v19 = json.loads((root / "v19-dpi-clean/results.json").read_text())
    v19_pass = sum(result["PASS"] for result in v19["summary"].values())
    v19_fail = sum(result["FAIL"] for result in v19["summary"].values())
    mig = read_log(root / "mig-1/mig.log")
    host = read_log(root / "v19-host-clean2.log")
    directed = read_log(root / "directed-baseline-xsim.log")
    ooc = read_log(root / "ooc-watch.log")
    ooc_summary = root / "ooc-frozen-check/summary.csv"
    result = {
        "gate1b_revision": "8e53119a",
        "frozen_release": "2c81f4b",
        "part": "xczu15eg-ffvb1156-2-i",
        "vivado": "2026.1",
        "board": {"status": "BLOCKED", "jtag_targets": 0, "hardware_tests": "NOT_RUN"},
        "gate1b_evidence": check_baseline(root.parent / "g1b"),
        "directed_baseline": {
            "status": ("PASS" if "THERMO5_I2_D1_AXIS_BITTRUE_PASS" in directed and
                       not re.search(r"(?m)^(Fatal:|Error:)", directed) else "NOT_RUN"),
            "sha256": artifacts(root, ("directed-baseline.runner.log", "directed-baseline-xsim.log")),
        },
        "frozen_ooc_smoke": {
            "status": ("PASS" if "THERMO5_AXIL_OOC_PASS" in ooc else
                       "FAIL" if "GATE2_OOC_EXIT=" in ooc else
                       "INCOMPLETE" if ooc_summary.parent.is_dir() else "NOT_RUN"),
            "sha256": (artifacts(root, ("ooc-watch.log", "ooc-watch.err",
                                        "ooc-frozen-check/summary.csv", "ooc-frozen-check/vivado.log"))
                       if "GATE2_OOC_EXIT=" in ooc else {}),
        },
        "v19_dpi": {"pass": v19_pass, "fail": v19_fail,
                    "sha256": sha256(root / "v19-dpi-clean/results.json")},
        "v19_host": {"status": "PASS" if "GATE2_V19_HOST_PASS" in host else "PENDING",
                     "sha256": artifacts(root, ("v19-host-clean2.log",))},
        "mig": {"status": "PASS" if "100 Writes and 100 Reads" in mig and "Test Completed Successfully" in mig else "PENDING",
                "sha256": artifacts(root / "mig-1", ("mig.log", "mig_properties.rpt"))},
        "skus": {},
    }
    base = {"backpressure": "56", "restart": "56", "reset": "56"}
    for sku, mapping in selected.items():
        negative = "negative-checker.log" if sku == "ef1" else "negative-checker-mash.log"
        negative_log = read_log(root / negative)
        result["skus"][sku] = {
            "axis_mhz": 62.5, "core_mhz": 109.375, "fifo": "generic",
            "bfm": simulation(root / mapping["bfm"], sku,
                              {**base, "runtime_commit": "112"}, "GATE2_BFM_PASS"),
            "dpi": simulation(root / mapping["dpi"], sku,
                              {"software_commit": "224"}, "GATE2_DPI_PASS", dpi=True),
            "ps_vip": simulation(root / mapping["vip"], sku, base, "GATE2_PS_VIP_PASS"),
            "negative_checker": {
                "status": ("PASS" if "GATE2_NEGATIVE_REJECTED exit=1" in negative_log and
                           "ValueError: backpressure[0]" in negative_log else "NOT_RUN"),
                "sha256": artifacts(root, (negative,)),
            },
            "route": implementation(root / mapping["build"]),
            "firmware": firmware(root / mapping["firmware"], root / mapping["build"]),
        }
    result["offline_gate"] = ("PASS" if set(result["skus"]) == {"ef1", "mash11"} and
        result["gate1b_evidence"]["status"] == "PASS" and result["v19_dpi"]["fail"] == 0 and
        result["v19_dpi"]["pass"] == 160 and result["v19_host"]["status"] == "PASS" and
        result["mig"]["status"] == "PASS" and result["directed_baseline"]["status"] == "PASS" and
        all(item["route"]["status"] == "PASS" and item["route"]["image"] == "GENERATED" and
            item["firmware"]["status"] == "LINKED_A53_RELEASE" and
            all(item[test]["status"] == "PASS" for test in ("bfm", "dpi", "ps_vip", "negative_checker"))
            for item in result["skus"].values()) else "INCOMPLETE")
    args.output.write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
