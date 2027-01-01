"""Preregister, train, and independently evaluate new V2.3 EF1 offset choices."""

import argparse
from concurrent.futures import ProcessPoolExecutor
from itertools import product
import json
from pathlib import Path
import platform

import numpy as np

from campaign import (
    BASE, PRIMARY_MASK, ROOT, UNITY, ihash, independent_frontend_check,
    measure_frame, quick_power, read_csv, serialize_csv, sha, source,
    verification_pair, write_json,
)
from spectral import filter_responses, frontend


GROUPS = ((20, 6500), (100, 6500))
TRAIN = tuple(range(62000, 62032))
BLIND = tuple(range(72000, 72064))
AB = tuple((a, b) for a, b in product((12288, 13824, 15360), (4096, 5120, 6144, 7168))
           if a != 3 * b)
UNIFORM = (4096, 4608, 5120, 6144)
FIRS = tuple(name for name in filter_responses(46) if name.startswith("fir_"))
SENSITIVITY = ("near_power", "far_power", "oob_power", *FIRS)
TOLERANCE = 0.05
BOOT_DRAWS = 2000
BOOT_SEED = 81273
PREVIOUS_FRAMES = {
    "historical/captures.csv": 256,
    "r0/frames.csv": 96,
    "train/frames.csv": 96,
    "holdout/frames.csv": 384,
    "stress/frames.csv": 6,
    "stress_recheck/stress/frames.csv": 8,
}
SOURCES = (
    "tools/v23/r1b.py",
    "tools/v23/campaign.py",
    "tools/v23/historical.py",
    "tools/v23/spectral.py",
    "research/v2/round2/models/communication.py",
    "verification/uvm/refmodel/python/dsm_refmodel/thermo5.py",
)


def policy(prior):
    """Capture the complete design before generating either new split."""
    inputs = (*PREVIOUS_FRAMES, "historical/settings.json", "train/freeze.json")
    return {
        "groups": [list(group) for group in GROUPS],
        "training_seeds": list(TRAIN),
        "blind_seeds": list(BLIND),
        "uniform_steps": list(UNIFORM),
        "true_nonuniform_offsets": [list(config) for config in AB],
        "excluded_uniform_offsets": [[12288, 4096], [15360, 5120]],
        "controls": {"baseline_A_B_gain_q14": list(BASE), "gain_only": "7168 with non-unity gain"},
        "gain_bounds_q14": [15360, 17408],
        "gain_search": "median signed power bisection to 8 LSB, center +/-64 in 8-LSB steps, "
                       "all valid integer gains +/-7 around the best coarse gain, include unity "
                       "except gain-only; maximize matches, minimize P95 absolute deviation, "
                       "minimize distance from unity then gain",
        "eligible_training": "32/32 matched and nonincreasing matched median raw D0 error "
                             "and primary filtered OOB, relative to unity baseline and also "
                             "relative to frozen uniform for true nonuniform",
        "ranking": "eligible first, then matches descending, paired ACLR P10 descending, "
                   "filtered OOB median ascending and stable mode name; for nonuniform, "
                   "rank worst metrics across both comparators; retain top diagnostic if none eligible",
        "primary_fir": PRIMARY_MASK,
        "sensitivity_metrics": list(SENSITIVITY),
        "blind_match_tolerance_db": TOLERANCE,
        "blind_min_matches": 61,
        "blind_min_matched_aclr_p10_db": 1,
        "blind_max_matched_median_raw_d0_delta_pp": 0,
        "blind_max_matched_bootstrap_median_primary_oob_upper": 0,
        "bootstrap_draws": BOOT_DRAWS,
        "bootstrap_percentiles": [2.5, 97.5],
        "bootstrap_seed": BOOT_SEED,
        "advancement": "both comparisons must pass in both groups; model-only conditional on assumed filters",
        "prior_sha256": {name: sha(prior / name) for name in inputs},
        "source_sha256": {name: sha(ROOT / name) for name in SOURCES},
        "python": platform.python_version(),
        "numpy": np.__version__,
    }


def saved_json(path):
    return json.loads(path.read_text())


def source_frames(group, seeds, scale):
    bw, rms = group
    output = []
    for seed in seeds:
        d0, ix, ref, clip = source(seed, bw, rms, scale)
        ident = dict(bw=bw, rms=rms, seed=seed, kind="ofdm",
                     source_scale=scale, source_clip=clip, d0_sha256=ihash(d0))
        output.append((ident, d0, ix, ref))
    return output


def prior_d0_hashes(prior):
    hashes = set()
    for name, count in PREVIOUS_FRAMES.items():
        rows = read_csv(prior / name)
        if len(rows) != count:
            raise ValueError(f"Unexpected original frame count in {name}: {len(rows)}, expected {count}")
        hashes.update(row["d0_sha256"] for row in rows)
    return hashes


def check_disjoint(frames, prior_hashes):
    current = {row["d0_sha256"] for row in frames}
    if len(current) != len(frames) or current & prior_hashes:
        raise ValueError("D0 hash collision within the new split or with earlier evidence")


def tune_gain(frames, reference, offsets, exclude_unity):
    low, high = 15360, 17408
    scores = {}

    def evaluate(gain):
        if gain not in scores:
            delta = np.asarray([
                quick_power(frontend(d0, gain), ix, *offsets) - target
                for (_, d0, ix, _), target in zip(frames, reference, strict=True)
            ])
            scores[gain] = dict(matched=int(np.count_nonzero(abs(delta) <= TOLERANCE)),
                                p95_abs_main_db=float(np.quantile(abs(delta), .95)),
                                median_main_db=float(np.median(delta)))
        return scores[gain]["median_main_db"]

    def rank(gain):
        score = scores[gain]
        return -score["matched"], score["p95_abs_main_db"], abs(gain - UNITY), gain

    def valid(gain):
        return 15360 <= gain <= 17408 and (gain != UNITY or not exclude_unity)

    while high - low > 8:
        middle = (high + low) // 2
        if evaluate(middle) > 0:
            high = middle
        else:
            low = middle
    center = (high + low) // 2
    for gain in (UNITY, *range(center - 64, center + 65, 8), low, high):
        if valid(gain):
            evaluate(gain)
    coarse = min((gain for gain in scores if valid(gain)), key=rank)
    for gain in range(coarse - 7, coarse + 8):
        if valid(gain):
            evaluate(gain)
    winner = min((gain for gain in scores if valid(gain)), key=rank)
    return winner, [dict(gain_q14=gain, **scores[gain], selectable=valid(gain),
                         selected=gain == winner) for gain in sorted(scores)]


def measure(frames, configs):
    by_mode = {name: [] for name in configs}
    for ident, d0, ix, ref in frames:
        d1_by_gain = {}
        for name, config in configs.items():
            row, _ = measure_frame(ident, d0, ix, ref, d1_by_gain, name, config)
            by_mode[name].append(row)
    return by_mode


def pair(mode, comparator, by_mode):
    return [verification_pair(candidate, baseline) for candidate, baseline in
            zip(by_mode[mode], by_mode[comparator], strict=True)]


def median(rows, metric):
    return float(np.median([row[metric] for row in rows])) if rows else None


def scores(pairs):
    matched = [row for row in pairs if row["matched"]]
    raw = median(matched, "raw_delta_pct")
    filtered = median(matched, f"{PRIMARY_MASK}_delta")
    return dict(matched=len(matched), denominator=len(pairs),
                aclr_p10=float(np.quantile([r["aclr_delta_db"] for r in matched], .1)) if matched else None,
                raw_d0_median_pp=raw, primary_oob_median=filtered,
                eligible=len(matched) == len(TRAIN) and raw <= 0 and filtered <= 0)


def train_group(group, scale):
    frames = source_frames(group, TRAIN, scale)
    targets = [quick_power(frontend(d0, UNITY), ix, *BASE[:2]) for _, d0, ix, _ in frames]
    offsets = {"gain_only": BASE[:2]}
    offsets.update({f"uniform_{b}": (3 * b, b) for b in UNIFORM})
    offsets.update({f"ab_{a}_{b}": (a, b) for a, b in AB})
    configs = {"base": BASE}
    searches = []
    for mode, (a, b) in offsets.items():
        gain, trials = tune_gain(frames, targets, (a, b), mode == "gain_only")
        configs[mode] = (a, b, gain)
        searches.extend(dict(bw=group[0], rms=group[1], mode=mode, a=a, b=b, **row) for row in trials)

    by_mode = measure(frames, configs)
    against_base = {mode: scores(pair(mode, "base", by_mode)) for mode in offsets}

    def rank(mode, comparisons):
        p10s = [row["aclr_p10"] if row["aclr_p10"] is not None else -np.inf for row in comparisons]
        filtered = [row["primary_oob_median"] if row["primary_oob_median"] is not None else np.inf
                    for row in comparisons]
        return (not all(row["eligible"] for row in comparisons),
                -min(row["matched"] for row in comparisons), -min(p10s), max(filtered), mode)

    uniform_rank = sorted((mode for mode in offsets if mode.startswith("uniform_")),
                          key=lambda name: rank(name, [against_base[name]]))
    uniform = uniform_rank[0]
    against_uniform = {mode: scores(pair(mode, uniform, by_mode)) for mode in offsets if mode.startswith("ab_")}
    ab_rank = sorted(against_uniform, key=lambda name: rank(name, [against_base[name], against_uniform[name]]))
    ab = ab_rank[0]
    choice = dict(bw=group[0], rms=group[1], scale=scale, configs=configs,
                  uniform_rank=uniform_rank, ab_rank=ab_rank,
                  candidates=dict(uniform=uniform, nonuniform=ab, gain_only="gain_only"),
                  eligible=dict(uniform=against_base[uniform]["eligible"],
                                nonuniform=against_base[ab]["eligible"] and against_uniform[ab]["eligible"],
                                gain_only=against_base["gain_only"]["eligible"]),
                  against_unity=against_base, nonuniform_against_uniform=against_uniform)
    print("training complete", group, choice["candidates"], choice["eligible"], flush=True)
    return [frame[0] for frame in frames], by_mode, searches, choice


def interval(matched, metric):
    if not matched:
        return None, None
    values = np.asarray([row[metric] for row in matched])
    rng = np.random.default_rng(BOOT_SEED)
    medians = np.median(rng.choice(values, size=(BOOT_DRAWS, len(values)), replace=True), axis=1)
    return tuple(float(bound) for bound in np.quantile(medians, [.025, .975]))


def blind_group(choice):
    group = choice["bw"], choice["rms"]
    frames = source_frames(group, BLIND, choice["scale"])
    uniform, ab, gain = (choice["candidates"][mode] for mode in ("uniform", "nonuniform", "gain_only"))
    configs = {name: choice["configs"][name] for name in ("base", gain, uniform, ab)}
    by_mode = measure(frames, configs)
    eligible = choice["eligible"]
    comparisons = (
        ("nonuniform_vs_uniform", ab, uniform, eligible["nonuniform"] and eligible["uniform"]),
        ("nonuniform_vs_unity", ab, "base", eligible["nonuniform"]),
        ("uniform_vs_unity", uniform, "base", eligible["uniform"]),
        ("gain_only_vs_unity", gain, "base", eligible["gain_only"]),
    )
    summary, sensitivity, all_pairs = [], [], []
    for role, mode, comparator, qualified_training in comparisons:
        pairs = pair(mode, comparator, by_mode)
        matched = [row for row in pairs if row["matched"]]
        raw = median(matched, "raw_delta_pct")
        p10 = float(np.quantile([row["aclr_delta_db"] for row in matched], .1)) if matched else None
        lower, upper = interval(matched, f"{PRIMARY_MASK}_delta")
        checks = dict(power_match=len(matched) >= 61, aclr=p10 is not None and p10 >= 1,
                      raw=raw is not None and raw <= 0, primary_oob=upper is not None and upper <= 0)
        status = ("MODEL_ONLY_CONDITIONAL" if all(checks.values()) else "NO_GO") if qualified_training else "TRAINING_INELIGIBLE"
        summary.append(dict(bw=group[0], rms=group[1], role=role, candidate=mode, comparator=comparator,
                            matched=len(matched), denominator=len(pairs), aclr_p10_db=p10,
                            raw_d0_median_pp=raw, primary_oob_ci025=lower, primary_oob_ci975=upper,
                            training_eligible=qualified_training, status=status, **checks))
        all_pairs.extend(dict(role=role, **row) for row in pairs)
        for name in SENSITIVITY:
            field = f"{name}_delta"
            low, high = interval(matched, field)
            sensitivity.append(dict(bw=group[0], rms=group[1], role=role, metric=name,
                                    matched=len(matched), median_absolute_delta=median(matched, field),
                                    median_relative_delta_pct=median(matched, f"{field}_pct"),
                                    ci025=low, ci975=high))
    print("blind complete", group, [(row["role"], row["status"]) for row in summary], flush=True)
    return [frame[0] for frame in frames], by_mode, summary, sensitivity, all_pairs


def write_measurements(out, grouped):
    serialize_csv(out / "frames.csv", (row for batch in grouped for row in batch[0]))
    serialize_csv(out / "measurements.csv", (row for batch in grouped for rows in batch[1].values() for row in rows))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("phase", choices=("register", "train", "blind"))
    parser.add_argument("run", type=Path)
    parser.add_argument("prior", type=Path)
    args = parser.parse_args()
    plan = policy(args.prior)
    registration = args.run / "registration.json"
    controls = args.run / "train/freeze.json"
    control_seal = controls.with_suffix(".sha256")
    if args.phase == "register":
        with registration.open("x") as stream:
            json.dump(plan, stream, sort_keys=True, indent=2)
            stream.write("\n")
        registration.chmod(0o444)
        print("R1b preregistered", sha(registration))
        return
    if saved_json(registration) != plan:
        raise ValueError("Preregistered campaign or a bound source/old ledger has changed")
    independent_frontend_check()
    prior_hashes = prior_d0_hashes(args.prior)
    out = args.run / args.phase
    out.mkdir()
    with ProcessPoolExecutor(max_workers=2) as pool:
        if args.phase == "train":
            archived = saved_json(args.prior / "historical/settings.json")["source_settings"]
            scales = [float(archived[f"{bw}/{rms}"]["source_scale"]) for bw, rms in GROUPS]
            batch = list(pool.map(train_group, GROUPS, scales))
            check_disjoint([row for result in batch for row in result[0]], prior_hashes)
            write_measurements(out, batch)
            serialize_csv(out / "gain_search.csv", (row for result in batch for row in result[2]))
            write_json(controls, dict(registration_sha256=sha(registration), choices=[result[3] for result in batch],
                                      training_outputs={name: sha(out / name) for name in
                                                        ("frames.csv", "gain_search.csv", "measurements.csv")}))
            controls.chmod(0o444)
            control_seal.write_text(sha(controls) + "\n")
            control_seal.chmod(0o444)
            print("R1b training frozen", sha(controls))
            return

        manifest = saved_json(controls)
        if sha(controls) != control_seal.read_text().strip() or sha(registration) != manifest["registration_sha256"]:
            raise ValueError("Frozen control digest mismatch")
        for name, digest in manifest["training_outputs"].items():
            if sha(controls.parent / name) != digest:
                raise ValueError(f"Frozen training evidence changed: {name}")
        batch = list(pool.map(blind_group, manifest["choices"]))
    train_hashes = {row["d0_sha256"] for row in read_csv(controls.parent / "frames.csv")}
    check_disjoint([row for result in batch for row in result[0]], prior_hashes | train_hashes)
    write_measurements(out, batch)
    summary = [row for result in batch for row in result[2]]
    serialize_csv(out / "gate.csv", summary)
    serialize_csv(out / "sensitivity.csv", (row for result in batch for row in result[3]))
    serialize_csv(out / "pairs.csv", (row for result in batch for row in result[4]))
    write_json(out / "summary.json", {
        "disposition": "MODEL_ONLY_CONDITIONAL" if all(
            row["status"] == "MODEL_ONLY_CONDITIONAL" for row in summary if row["role"].startswith("nonuniform")
        ) else "NO_GO",
        "product_step": 7168,
        "measured_rf": "UNAVAILABLE",
        "registration_sha256": sha(registration),
        "freeze_sha256": sha(controls),
        "prior_d0_unique": len(prior_hashes),
        "training_d0_unique": len(train_hashes),
        "blind_d0_unique": sum(len(result[0]) for result in batch),
        "sha256": {path.name: sha(path) for path in sorted(out.glob("*.csv"))},
    })


if __name__ == "__main__":
    main()
