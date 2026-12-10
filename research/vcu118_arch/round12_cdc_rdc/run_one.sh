#!/usr/bin/env bash
# Usage: run_one.sh <out_dir> <arch 0|2> <goal> "<param list>" [dpd_rtl|canonical] [sgdc]
set -euo pipefail
: "${SPYGLASS_HOME:=/opt/Synopsys/spyglass/V-2023.12-SP1/SPYGLASS_HOME}"
repo="$(cd "$(dirname "$0")/../../.." && pwd)"
export R12_ROOT="$repo" R12_OUT="$1" R12_ARCH="$2" R12_GOAL="$3" R12_PARAMS="$4"
export R12_DPD_RTL="${5:-$repo/research/vcu118_arch/round10_dpd_candidates/dpd_memory_poly_e4.v}"
export R12_SGDC="${6:-$repo/research/vcu118_arch/round11_product_e4.sgdc}"
mkdir -p "$(dirname "$1")"
set +e
"$SPYGLASS_HOME/bin/sg_shell" -tcl "$repo/research/vcu118_arch/round12_cdc_rdc/round12_product_spyglass.tcl" \
  -shell_log_file "$1.shell.log" < /dev/null > "$1.console.log" 2>&1
rc=$?
echo "$rc" > "$1.exit_status"
exit $rc
