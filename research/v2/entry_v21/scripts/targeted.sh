#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd);RUN=$(realpath "$1");scope=$2;v=$3;d="$RUN/synthesis/$scope/$v"
export V21_TARGET_NETLIST="$d/netlist/design.v" V21_TARGET_SDC="$d/netlist/design.sdc" V21_TARGET_TOP=$(cat "$d/top.txt") V21_TARGET_OUT="$RUN/targeted/$scope/$v" V21_TARGET_DB=$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db -print -quit)
mkdir -p "$V21_TARGET_OUT";(cd "$V21_TARGET_OUT";pt_shell -f "$ROOT/research/v2/entry_v21/scripts/targeted.tcl" > pt.log 2>&1)
