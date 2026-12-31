#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root"
reference=$(realpath "${1:?Provide the existing V2.1 run directory}")
out=$(realpath "${2:?Provide a fresh V2.2 output directory}")
mkdir -p "$out/rf/vectors" "$out/rf/A0"
cp -a "$reference/rf/vectors/directed" "$reference/rf/vectors/qam" "$out/rf/vectors/"
cp "$reference/rf/vectors/qam_words.log" "$out/rf/vectors/"
cp "$reference/rf/A0/directed_trace.csv" "$reference/rf/A0/qam_trace.csv" "$out/rf/A0/"
export PYTHONDONTWRITEBYTECODE=1
bash verification/v22/run_dpd_idle_hold_vcs.sh "$out/directed"
V22_DPD_IDLE_HOLD=1 python3.12 tools/v21/rf.py "$out" G8
