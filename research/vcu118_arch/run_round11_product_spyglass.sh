#!/usr/bin/env bash
set -euo pipefail
: "${SPYGLASS_HOME:?set SPYGLASS_HOME}"
repo="$(cd "$(dirname "$0")/../.." && pwd)"
base="${THERMO5_R11_OUT:-$repo/runs/thermo5_round11/product_e4}"
dpd="$repo/research/vcu118_arch/round10_dpd_candidates/dpd_memory_poly_e4.v"
sgdc="$repo/research/vcu118_arch/round11_product_e4.sgdc"
tcl="$repo/research/vcu118_arch/round11_product_spyglass.tcl"
mkdir -p "$base"
for arch in 0 2; do
  if [[ "$arch" == 0 ]]; then sku=ef1; else sku=mash; fi
  for goal in cdc/cdc_verify rdc/rdc_verify_struct; do
    suffix="${goal//\//_}"
    out="$base/${sku}_${suffix}"
    export THERMO5_R11_ROOT="$repo"
    export THERMO5_R11_OUT="$out"
    export THERMO5_R11_ARCH="$arch"
    export THERMO5_R11_GOAL="$goal"
    export THERMO5_R11_DPD_RTL="$dpd"
    export THERMO5_R11_SGDC="$sgdc"
    set +e
    "$SPYGLASS_HOME/bin/sg_shell" -tcl "$tcl" -shell_log_file "$out.shell.log" \
      > "$out.console.log" 2>&1
    rc=$?
    set -e
    printf '%s\n' "$rc" > "$out.exit_status"
    printf '%s arch=%s goal=%s exit=%s\n' "$sku" "$arch" "$goal" "$rc"
    if [[ "$rc" != 0 ]]; then exit "$rc"; fi
    test -s "$out/moresimple.rpt"
  done
done
