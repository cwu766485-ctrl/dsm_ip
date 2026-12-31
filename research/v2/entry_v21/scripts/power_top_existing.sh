#!/usr/bin/env bash
# Complete the power stage using already validated activity from this same fresh run.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd);RUN=$(realpath "$1");v=$2;d="$RUN/synthesis/top/$v";a="$RUN/activity_gate/$v";out="$RUN/fm/$v"
test -s "$a/fresh_activity.sha256";sha256sum -c "$a/fresh_activity.sha256";test -s "$d/netlist/design.v";grep -q '^V21_FM_PASS' "$out/fm.log"
lib=$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name tcbn28hpcplusbwp7t40p140tt0p9v25c.db -print -quit)
export DSM_PWR_SKU=ef1 DSM_PWR_CORNER=tt0p9v25c DSM_PWR_NETLIST="$d/netlist/design.v" DSM_PWR_SDC="$ROOT/asic/constraints/thermo5_asic_tx_top.sdc" DSM_PWR_LIB_DB="$lib" DSM_PWR_NAME_MAP=""
printf '%s\n' "$a" > "$out/activity_source.txt"
sed '/puts "THERMO5_V16_POWER_COMPLETE/i set_app_var power_clock_network_include_register_clock_pin_power false\nredirect -file $run/clock_network_without_register_pin.rpt {report_power -groups clock_network -nosplit}\nset_app_var power_clock_network_include_register_clock_pin_power true\nredirect -file $run/units.rpt {report_units}' "$ROOT/asic/power/run_pwr_thermo5_asic.tcl" > "$out/power.tcl"
for scene in active_256qam duty_50 duty_10 idle_muted high_papr;do
 export DSM_PWR_SCENARIO="$scene" DSM_PWR_SAIF="$a/$scene.saif" DSM_PWR_RUN_DIR="$RUN/power/top/$v/$scene";mkdir -p "$DSM_PWR_RUN_DIR";test ! -e "$DSM_PWR_RUN_DIR/pt.log"
 (cd "$DSM_PWR_RUN_DIR";pt_shell -f "$out/power.tcl" > pt.log 2>&1)
done
