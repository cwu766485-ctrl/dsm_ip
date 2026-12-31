#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd); cd "$ROOT"
RUN=$(realpath "$1");scope=$2;variant=$3
export V21_ROOT="$ROOT" V21_SCOPE="$scope" V21_VARIANT="$variant"
export V21_LIB=$(dirname "$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db -print -quit)")
export V21_WRAPPER="$RUN/bindings/$variant/wrapper.sv" V21_FILELIST="$RUN/bindings/$variant/asic.f"
export V21_OUT="$RUN/synthesis/$scope/$variant";mkdir -p "$V21_OUT";test ! -e "$V21_OUT/dc.log"
(cd "$V21_OUT"; set +e; dc_shell -f "$ROOT/research/v2/entry_v21/scripts/synth.tcl" > dc.log 2>&1; rc=$?; echo "$rc" > exit.txt; exit "$rc")
