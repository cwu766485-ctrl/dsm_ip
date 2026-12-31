#!/usr/bin/env bash
set -u
root=$(cd "$(dirname "$0")/../../../.." && pwd)
run=$(realpath -m "$1")
export R2_ROOT="$root"
export R2_LIB=${R2_LIB:-$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name 'tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db' -print -quit)}
for cfg in A0 A1opt_tool A1opt K2 K4 B1G8; do
 export R2_CFG=$cfg
 out="$run/synthesis/$cfg"; mkdir -p "$out/work"
 if [[ -e "$out/dc.log" ]]; then continue; fi
 (cd "$out"; dc_shell -f "$root/research/v2/round2/scripts/synth.tcl" > dc.log 2>&1; echo $? > exit.txt)
done
