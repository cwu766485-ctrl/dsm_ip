#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd);RUN=$(realpath "$1");v=$2
lib=$(dirname "$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db -print -quit)")
d="$RUN/synthesis/top/$v";export V21_ROOT="$ROOT" V21_FM_OUT="$RUN/fm/$v" V21_FM_DB="$lib/tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db" V21_FM_SVF="$d/netlist/design.svf" V21_FM_NETLIST="$d/netlist/design.v" V21_FILELIST="$RUN/bindings/$v/asic.f"
mkdir -p "$V21_FM_OUT";test ! -f "$V21_FM_OUT/fm.log"
(cd "$V21_FM_OUT";fm_shell -f "$ROOT/research/v2/entry_v21/scripts/fm.tcl" > fm.log 2>&1) || true
activity="$RUN/activity/$v";mapping="$V21_FM_OUT/saif_map.tcl"
# Prefer direct gate-net activity so combinational and clock-network annotation is explicit.
# The separate RTL-to-netlist LEC remains recorded regardless of the gate activity result.
if bash "$ROOT/research/v2/entry_v21/scripts/activity.sh" "$RUN" "$v" gate > "$V21_FM_OUT/gate_activity.log" 2>&1;then
 activity="$RUN/activity_gate/$v";mapping=""
else
 grep -q '^V21_FM_PASS' "$V21_FM_OUT/fm.log" && test -s "$mapping" || exit 3
fi
printf '%s\n' "$activity" > "$V21_FM_OUT/activity_source.txt"
export DSM_PWR_SKU=ef1 DSM_PWR_CORNER=tt0p9v25c DSM_PWR_NETLIST="$d/netlist/design.v" DSM_PWR_SDC="$ROOT/asic/constraints/thermo5_asic_tx_top.sdc" DSM_PWR_LIB_DB="$lib/tcbn28hpcplusbwp7t40p140tt0p9v25c.db" DSM_PWR_NAME_MAP="$mapping"
sed '/puts "THERMO5_V16_POWER_COMPLETE/i set_app_var power_clock_network_include_register_clock_pin_power false\nredirect -file $run/clock_network_without_register_pin.rpt {report_power -groups clock_network -nosplit}\nset_app_var power_clock_network_include_register_clock_pin_power true\nredirect -file $run/units.rpt {report_units}' "$ROOT/asic/power/run_pwr_thermo5_asic.tcl" > "$V21_FM_OUT/power.tcl"
for scene in active_256qam duty_50 duty_10 idle_muted high_papr;do
 export DSM_PWR_SCENARIO="$scene" DSM_PWR_SAIF="$activity/$scene.saif" DSM_PWR_RUN_DIR="$RUN/power/top/$v/$scene";mkdir -p "$DSM_PWR_RUN_DIR"
 (cd "$DSM_PWR_RUN_DIR";pt_shell -f "$V21_FM_OUT/power.tcl" > pt.log 2>&1)
done
