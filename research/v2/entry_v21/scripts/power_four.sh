#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd); cd "$ROOT";RUN=$(realpath "$1");v=$2
out="$RUN/gate_activity/$v"; d="$RUN/synthesis/four/$v"
python3 "$ROOT/research/v2/entry_v21/scripts/four_gate.py" "$RUN" "$v"
cell=$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name tcbn28hpcplusbwp7t40p140.v -print -quit)
lib=$(dirname "$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name tcbn28hpcplusbwp7t40p140tt0p9v25c.db -print -quit)")
vcs -full64 -sverilog -kdb -debug_access+all +delay_mode_zero +notimingcheck "$cell" "$d/netlist/design.v" "$out/tb.sv" -top tb_four_gate -Mdir="$out/csrc" -o "$out/simv" -l "$out/compile.log"
for scene in active_real_ofdm duty_50 duty_10 idle_muted high_papr;do
 vec=normal; duty=100;case $scene in duty_50) duty=50;; duty_10) duty=10;; idle_muted) duty=0;; high_papr) vec=high_papr;;esac
 "$out/simv" +WORDS="$(cat "$out/$vec.words")" +DUTY="$duty" +VEC="$out/$vec" +FSDB="$out/$scene.fsdb" -l "$out/$scene.log"
 grep -q V21_GATE_PASS "$out/$scene.log";! grep -Eq 'Fatal:|DIFF ' "$out/$scene.log"
 a=$(sed -nE 's/^V21_ACTIVITY_START time=([0-9]+) checked=[0-9]+$/\1/p' "$out/$scene.log");b=$(sed -nE 's/^V21_ACTIVITY_STOP time=([0-9]+) checked=[0-9]+$/\1/p' "$out/$scene.log")
 [[ $a =~ ^[0-9]+$ && $b =~ ^[0-9]+$ && $b -gt $a ]]
 fsdb2saif "$out/$scene.fsdb" -bt "${a}fs" -et "${b}fs" -o "$out/$scene.saif" -logdir "$out/fsdb2saifLog" > "$out/$scene.convert.log" 2>&1
 grep -Fqx "(DURATION $((b-a)))" "$out/$scene.saif"
 export V21_PWR_TOP=$(cat "$d/top.txt") V21_PWR_NETLIST="$d/netlist/design.v" V21_PWR_SDC="$d/netlist/design.sdc" V21_PWR_DB="$lib/tcbn28hpcplusbwp7t40p140tt0p9v25c.db" V21_PWR_SAIF="$out/$scene.saif" V21_PWR_OUT="$RUN/power/four/$v/$scene"
 mkdir -p "$V21_PWR_OUT";(cd "$V21_PWR_OUT";pt_shell -f "$ROOT/research/v2/entry_v21/scripts/power_four.tcl" > pt.log 2>&1)
done
if [[ $v != A0 ]];then
 bash "$ROOT/research/v2/entry_v21/scripts/power_four_delay.sh" "$RUN" "$v" > "$out/high_papr_sdf_driver.log" 2>&1 || true
fi
