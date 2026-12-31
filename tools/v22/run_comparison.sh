#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root"
reference=$(realpath "${1:?Provide the existing V2.1 run directory}")
out=$(realpath "${2:?Provide a fresh V2.2 output directory}")
mkdir "$out"
export PYTHONDONTWRITEBYTECODE=1
set_status() {
    printf '%s,%s,%s\n' "$1" "$2" "$3" >> "$out/status.csv"
}
printf 'variant,stage,exit\n' > "$out/status.csv"

for mode in hold baseline; do
    run="$out/$mode"
    mkdir -p "$run/rf/vectors" "$run/phase0/inputs/stress_high_papr"
    cp -a "$reference/rf/vectors/qam" "$run/rf/vectors/"
    cp "$reference/rf/vectors/qam_words.log" "$run/rf/vectors/"
    cp "$reference/phase0/inputs/stress_high_papr/reference.npz" "$run/phase0/inputs/stress_high_papr/"
    export V22_DPD_IDLE_HOLD=0
    if [[ "$mode" == hold ]]; then export V22_DPD_IDLE_HOLD=1; fi
    if python3.12 asic/v21/flow.py synth "$run" top G8 > "$run/synth_driver.log" 2>&1; then
        set_status "$mode" synth 0
    else
        rc=$?
        set_status "$mode" synth "$rc"
        continue
    fi
    for check in sta_project lec; do
        rc=0
        python3.12 asic/v21/flow.py "$check" "$run" top G8 > "$run/${check}_driver.log" 2>&1 || rc=$?
        set_status "$mode" "$check" "$rc"
    done
    rc=0
    python3.12 asic/v21/power.py "$run" top G8 > "$run/power_driver.log" 2>&1 || rc=$?
    set_status "$mode" power "$rc"
done
awk -F, 'NR > 1 && $3 != "0" {failed=1} END {exit failed}' "$out/status.csv"
