#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
out=$(realpath "${1:?Provide a fresh output directory}")
mkdir "$out"
cd "$out"
command vcs -full64 -sverilog -assert svaext -top tb_dpd_idle_hold -o simv \
    "$root/rtl/datapath/dpd/dpd_poly.v" \
    "$root/rtl/datapath/dpd/dpd_memory_poly_core.v" \
    "$root/rtl/datapath/dpd/dpd_vector16_memory_poly.sv" \
    "$root/verification/v22/tb_dpd_idle_hold.sv" > compile.log 2>&1
./simv > sim.log 2>&1
grep -Fxq V22_DPD_IDLE_HOLD_PASS sim.log
if grep -Eq '^Fatal:|^Error:' sim.log; then exit 1; fi
grep '^V22_DPD_' sim.log
