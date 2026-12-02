#!/usr/bin/env bash
# Round 15 coverage-closure refactor equivalence: compile the current RTL and
# the audited baseline RTL (modules renamed *__orig) side by side and compare
# every output cycle-by-cycle under random stimulus for 19 parameterizations.
# Usage: run_round15_refactor_equiv_vcs.sh [baseline-rev] [cycles]
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
rev="${1:-c8fe4299e4d87ead3daca41800ce6c331e6c0ea6}"
cycles="${2:-200000}"
work="$repo/runs/thermo5_round15_refactor_equiv"
rm -rf "$work"; mkdir -p "$work/orig"
modules='dpd_memory_poly|dpd_vector16_memory_poly|tid32_cartesian_ef2_fs4_gt_tx|dsm_frame_gain_vector|dsm_interp_x2_centered_cubic_vector|dsm_axis14_to_core8_cdc'
for f in rtl/datapath/dpd/dpd_memory_poly.v rtl/datapath/dpd/dpd_vector16_memory_poly.sv \
         rtl/datapath/dsm/experimental/ef2/tid32_cartesian_ef2_fs4_gt_tx.sv rtl/datapath/dsm_frame_gain_vector.sv \
         rtl/datapath/interpolation/dsm_interp_x2_centered_cubic_vector.sv rtl/datapath/gearbox/dsm_axis14_to_core8_cdc.sv; do
  git -C "$repo" show "$rev:$f" | sed -E "s/\bmodule ($modules)\b/module \1__orig/; s/^(\s*)dpd_memory_poly #\(/\1dpd_memory_poly__orig #(/" \
    > "$work/orig/$(basename "$f")"
done
cd "$work"
vcs -full64 -sverilog -timescale=1ns/1ps -top tb_thermo5_round15_refactor_equiv -Mdir=csrc -o simv -l compile.log \
  "$repo/rtl/common/reset/dsm_reset_sync.sv" "$repo/rtl/common/fifo/dsm_async_fifo.sv" \
  "$repo/rtl/rf_interface/gt_tx_user_bridge.sv" "$repo/rtl/rf_interface/gt_tx_raw64_boundary.sv" \
  "$repo/rtl/datapath/dpd/dpd_poly.v" "$repo/rtl/datapath/dpd/dpd_memory_poly_core.v" "$repo/rtl/datapath/dpd/dpd_memory_poly.v" \
  "$repo/rtl/datapath/dpd/dpd_vector16_memory_poly.sv" "$repo/rtl/datapath/dsm/experimental/ef2/tid32_cartesian_ef2_fs4_gt_tx.sv" \
  "$repo/rtl/datapath/dsm_frame_gain_vector.sv" "$repo/rtl/datapath/interpolation/dsm_interp_x2_centered_cubic_vector.sv" \
  "$repo/rtl/datapath/gearbox/dsm_axis14_to_core8_cdc.sv" orig/*.v orig/*.sv \
  "$repo/verification/directed/integration/refactor_equiv/tb_thermo5_round15_refactor_equiv.sv" > /dev/null
./simv +CYCLES="$cycles" -l sim.log > /dev/null
grep -E '^(EQUIV_SUMMARY|ACT )' sim.log
grep -q 'THERMO5_RTL_REFACTOR_EQUIV_PASS' sim.log
echo "THERMO5_RTL_REFACTOR_EQUIV_PASS baseline=$rev cycles=$cycles log=$work/sim.log"
