"""Run the matched mapped sparse-burst V2.4 workload comparison."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import csv
import json
import os
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / directory) for directory in ("tools/v24", "tools/v21", "tools/v22")]
from run import digest, execute
from run_mapped import check_digests
from summarize_comparison import percentage_change, read_power
from workloads import (
    profiles, one_tap_complex_coefficients, read_source_vectors, run_centered_cubic_frontend,
    write_vectors,
)

LENGTHS = (112, 560)
GAPS = {"duty_50": 1, "duty_10": 9}
TT = "tt0p9v25c"


def read_json(path):
    return json.loads(path.read_text())


def record(path, value):
    path.write_text(json.dumps(value, indent=2) + "\n")


def artifact_hashes(directory):
    return {path.name: digest(path) for path in sorted(directory.glob("*.mem"))}


def prepare():
    frozen = FROZEN / "sparse_256qam"
    manifest = read_json(FROZEN / "workloads.json")["workloads"]["sparse_256qam"]
    check_digests(frozen, manifest["artifacts"])
    i, q, starts, gains = read_source_vectors(frozen)
    _, sparse, _ = profiles()
    assert len(i) == 560 and manifest["active_taps"] == 1
    assert starts == [1] + [0] * 559 and len(set(gains)) == 1
    assert list(manifest["first_q14"].values()) == list(sparse)
    for words in LENGTHS:
        vectors = HERE / "vectors" / str(words)
        source = (i[:words], q[:words], starts[:words], gains[:words])
        payload = run_centered_cubic_frontend(
            *source, step=7168, tidsm_order=1, dpd_active_taps=1,
            dpd_coefficients=one_tap_complex_coefficients(*sparse),
        )
        write_vectors(vectors, *source, payload)
        coeff = "".join(f"{value & 0xffff:04x}\n" for value in sparse * 2)
        assert coeff == (frozen / "coefficients.mem").read_text()
        (vectors / "coefficients.mem").write_text(coeff)
        hashes = artifact_hashes(vectors)
        if words == len(i):
            assert hashes == manifest["artifacts"]
        record(vectors / "artifacts.json", hashes)
    products = {}
    for mode, path in MAPS.items():
        mapped = path / "synthesis/top/G8"
        check_digests(mapped, read_json(mapped / "products.json"))
        source = read_json(mapped / "source_manifest.json")
        assert source["EF1_IMPL"] == 1 and source["DPD_IDLE_HOLD"] == 1
        assert source["DPD_ACTIVE_POWER"] == (0 if mode == "baseline" else 2)
        check_digests(ROOT, source["sources"])
        build = path / "activity_gate/G8/build.json"
        info = read_json(build)
        simv = build.parent / "simv"
        assert info["exit"] == 0 and info["command"][-1] == str(simv)
        assert str(mapped / "netlist/design.v") in info["command"]
        assert str(ROOT / "asic/power/tb_thermo5_asic_power.sv") in info["command"]
        products[mode] = {
            "rtl_sha256": source["sources"],
            "source_manifest_sha256": digest(mapped / "source_manifest.json"),
            "build_manifest_sha256": digest(build),
            "simv_sha256": digest(simv),
            "netlist_sha256": digest(mapped / "netlist/design.v"),
            "sdc_sha256": digest(mapped / "netlist/design.sdc"),
            "model_sha256": digest(next(Path(arg) for arg in info["command"] if arg.endswith("/tcbn28hpcplusbwp7t40p140.v"))),
        }
    assert products["baseline"]["rtl_sha256"] == products["repaired_mode2"]["rtl_sha256"]
    assert products["baseline"]["model_sha256"] == products["repaired_mode2"]["model_sha256"]
    record(HERE / "inputs.json", {
        "products": products,
        "frozen_manifest_sha256": digest(FROZEN / "workloads.json"),
        "frozen_source_artifacts": manifest["artifacts"],
        "coefficient_q14": sparse,
        "script_sha256": digest(Path(__file__)),
        "bench_sha256": digest(ROOT / "asic/power/tb_thermo5_asic_power.sv"),
        "serializer_sha256": digest(ROOT / "integration/rf_stub/thermo5_rf_serializer_model.sv"),
        "tcl_sha256": digest(ROOT / "asic/v21/power_top.tcl"),
        "ramp_audit_sha256": digest(ROOT / "asic/v21/ramp_audit.tcl"),
    })


def run(mode, words, activity):
    scene = f"{words}_{activity}"
    path = MAPS[mode]
    mapped = path / "synthesis/top/G8"
    simv = path / "activity_gate/G8/simv"
    vectors = HERE / "vectors" / str(words)
    scratch = HERE / mode / "sim" / scene
    report = HERE / mode / "power/top/G8" / scene
    scratch.mkdir(parents=True)
    report.mkdir(parents=True)
    facts = read_json(HERE / "inputs.json")["products"][mode]
    db = next(LIBRARY_ROOT.rglob(f"tcbn28hpcplusbwp7t40p140{TT}.db"))
    check_digests(vectors, read_json(vectors / "artifacts.json"))
    assert digest(simv) == facts["simv_sha256"]
    assert digest(mapped / "netlist/design.v") == facts["netlist_sha256"]
    assert digest(mapped / "netlist/design.sdc") == facts["sdc_sha256"]
    fsdb = scratch / "window.fsdb"
    saif = scratch / "window.saif"
    execute([
        simv, f"+WORDS={words}", "+PACKETS=1", "+CAPTURE_LEAD=0", f"+ACTIVITY_MODE={activity}",
        f"+VECTORS={vectors}", f"+COEFFICIENTS={vectors / 'coefficients.mem'}", f"+FSDB_OUT={fsdb}",
    ], scratch, scratch / "vcs.log")
    text = (scratch / "vcs.log").read_text()
    expected_marker = f"THERMO5_ASIC_PAYLOAD_PASS mash=0 words={words} serial_bits_per_lane={words*64} packets=1"
    assert expected_marker in text.splitlines(), text[-2500:]
    assert not re.search(r"^Fatal:|^Error:", text, re.M), text[-2500:]
    assert "V24_CFG_PROGRAMMED epoch=0 accepted=0" in text.splitlines()
    markers = re.findall(r"^THERMO5_ASIC_ACTIVITY_(START|STOP) mode=(\S+) time=(\d+) checked=(\d+)$", text, re.M)
    assert len(markers) == 2
    (first, start_mode, start, first_checked), (last, stop_mode, stop, last_checked) = markers
    assert (first, last, start_mode, stop_mode, first_checked, int(last_checked)) == (
        "START", "STOP", activity, activity, "0", words,
    )
    begin, end = int(start), int(stop)
    duration = end - begin
    assert duration > 0
    for attempt in (1, 2):
        try:
            execute([
                "fsdb2saif", fsdb, "-bt", f"{begin}fs", "-et", f"{end}fs",
                "-o", saif, "-logdir", scratch / f"convert_workspace_{attempt}",
            ], scratch, scratch / f"convert_{attempt}.log")
            break
        except RuntimeError:
            if attempt == 2:
                raise
    with saif.open() as stream:
        heading = "".join(next(stream, "") for _ in range(30))
    assert f"(DURATION {duration})" in heading and "(TIMESCALE 1 fs)" in heading
    window = {
        "scene": scene,
        "activity_mode": activity,
        "start_fs": begin,
        "stop_fs": end,
        "duration_fs": duration,
        "payload_words": words,
        "serial_bits_per_plane": words * 64,
        "programmed_idle_core_cycles": GAPS[activity] * words,
        "actual_slot_occupancy_pct": 100 * (words * (32e6 / 7)) / duration,
        "exact_oracle_marker": expected_marker,
        "vector_sha256": artifact_hashes(vectors),
        "netlist_sha256": facts["netlist_sha256"],
        "sdc_sha256": facts["sdc_sha256"],
        "simv_sha256": facts["simv_sha256"],
        "saif_sha256": digest(saif),
        "lib_sha256": digest(db),
        "tcl_sha256": digest(ROOT / "asic/v21/power_top.tcl"),
    }
    record(report / "window.json", window)
    os.environ.update(
        V21_PWR_TOP=(mapped / "top.txt").read_text().strip(), DSM_PWR_SKU="ef1",
        DSM_PWR_CORNER=TT, DSM_PWR_NAME_MAP="", DSM_PWR_NETLIST=str(mapped / "netlist/design.v"),
        DSM_PWR_SDC=str(mapped / "netlist/design.sdc"), DSM_PWR_LIB_DB=str(db),
        DSM_PWR_SAIF=str(saif), DSM_PWR_SCENARIO=activity, DSM_PWR_RUN_DIR=str(report),
    )
    execute(["pt_shell", "-f", ROOT / "asic/v21/power_top.tcl"], report, report / "pt.log")
    _, power = read_power(HERE / mode, scene)
    assert power["net_annotation_pct"] == 100 and power["leaf_annotation_pct"] >= 99.9, power
    record(report / "metrics.json", power)
    fsdb.unlink()
    print(mode, scene, f"duration_fs={duration}", power, flush=True)


def summarize():
    rows = []
    for words in LENGTHS:
        for activity in GAPS:
            scene = f"{words}_{activity}"
            a, baseline = read_power(HERE / "baseline", scene)
            b, candidate = read_power(HERE / "repaired_mode2", scene)
            for key in a.keys() - {"netlist_sha256", "sdc_sha256", "simv_sha256", "saif_sha256"}:
                assert a[key] == b[key], (scene, key, a[key], b[key])
            for result in (baseline, candidate):
                assert result["net_annotation_pct"] == 100 and result["leaf_annotation_pct"] >= 99.9, result
            rows.append({
                "scene": scene,
                "start_fs": a["start_fs"], "stop_fs": a["stop_fs"], "duration_fs": a["duration_fs"],
                "payload_words": words, "programmed_idle_core_cycles": a["programmed_idle_core_cycles"],
                "actual_slot_occupancy_pct": a["actual_slot_occupancy_pct"],
                **{f"baseline_{key}": value for key, value in baseline.items()},
                **{f"repaired_mode2_{key}": value for key, value in candidate.items()},
                "energy_delta_pct": percentage_change(candidate["top_energy_pj_position"], baseline["top_energy_pj_position"]),
            })
    with (HERE / "power_comparison.csv").open("x", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=rows[0])
        writer.writeheader()
        writer.writerows(rows)
    print("V24_MAPPED_BURST_COMPARISON_PASS pairs=4", flush=True)


def configure(out):
    global HERE, FROZEN, MAPS, LIBRARY_ROOT
    HERE = out.resolve()
    paths = read_json(HERE / "run_inputs.json")
    FROZEN = Path(paths["workloads"])
    MAPS = {key: Path(paths[key]) for key in ("baseline", "repaired_mode2")}
    LIBRARY_ROOT = Path(paths["library_root"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    campaign = commands.add_parser("campaign", help="Prepare vectors and run eight mapped cases")
    campaign.add_argument("out", type=Path)
    campaign.add_argument("workloads", type=Path)
    campaign.add_argument("baseline", type=Path)
    campaign.add_argument("repaired_mode2", type=Path)
    campaign.add_argument("--library-root", type=Path, default=Path(
        os.environ.get("V21_PDK_ROOT", Path.home() / "pdk/TSMC28/standard_cell_rvt")
    ))
    campaign.add_argument("--jobs", type=int, default=4)
    campaign.add_argument("--prepare-only", action="store_true")
    case = commands.add_parser("case", help="Run one case after preparation")
    case.add_argument("out", type=Path)
    case.add_argument("mode", choices=("baseline", "repaired_mode2"))
    case.add_argument("words", type=int, choices=LENGTHS)
    case.add_argument("activity", choices=GAPS)
    commands.add_parser("summarize").add_argument("out", type=Path)
    args = parser.parse_args()

    if args.command == "campaign":
        if args.jobs < 1:
            parser.error("--jobs must be positive")
        args.out.mkdir(parents=True, exist_ok=True)
        with (args.out / "run_inputs.json").open("x") as stream:
            paths = {key: str(getattr(args, key).resolve()) for key in (
                "workloads", "baseline", "repaired_mode2", "library_root",
            )}
            json.dump(paths, stream, indent=2)
            stream.write("\n")
        configure(args.out)
        prepare()
        if args.prepare_only:
            print("Prepared two hash-bound sparse workload prefixes.")
            return

        def launch(mode, words, activity):
            execute(
                [sys.executable, Path(__file__).resolve(), "case", HERE, mode, words, activity],
                ROOT, HERE / f"{mode}_{words}_{activity}.log",
            )

        with ThreadPoolExecutor(max_workers=args.jobs) as jobs:
            cases = [
                jobs.submit(launch, mode, words, activity)
                for mode in MAPS for words in LENGTHS for activity in GAPS
            ]
            for future in cases:
                future.result()
        summarize()
        return

    configure(args.out)
    if args.command == "case":
        run(args.mode, args.words, args.activity)
    else:
        summarize()


if __name__ == "__main__":
    main()
