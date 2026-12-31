#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd);cd "$ROOT";RUN=$(realpath "$1");v=$2
base="$RUN/gate_activity/$v";out="$RUN/gate_activity_delay/$v";d="$RUN/synthesis/four/$v"
mkdir -p "$out";sdf="$RUN/pt/four/$v/tt0p9v25c/delay.sdf"
while [[ ! -f "$RUN/pt/four/$v/tt0p9v25c/exit.txt" ]];do sleep 15;done
[[ -s "$sdf" ]] || { echo 'BLOCKED: no TT pre-layout delay SDF';exit 3; }
cell=$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name tcbn28hpcplusbwp7t40p140.v -print -quit)
lib=$(dirname "$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name tcbn28hpcplusbwp7t40p140tt0p9v25c.db -print -quit)")
python3 - "$base/tb.sv" "$out/tb.sv" "$sdf" <<'PYTB'
from pathlib import Path
import sys
src=Path(sys.argv[1]).read_text();sdf=Path(sys.argv[3]).as_posix();assert '"' not in sdf
Path(sys.argv[2]).write_text(src.replace('endmodule',f'initial $sdf_annotate("{sdf}",dut);\nendmodule'))
PYTB
vcs -full64 -sverilog -kdb -debug_access+all +notimingcheck +sdfverbose "$cell" "$d/netlist/design.v" "$out/tb.sv" -top tb_four_gate -Mdir="$out/csrc" -o "$out/simv" -l "$out/compile.log"
"$out/simv" +WORDS="$(cat "$base/high_papr.words")" +DUTY=100 +VEC="$base/high_papr" +FSDB="$out/high_papr.fsdb" -l "$out/high_papr.log"
grep -q V21_GATE_PASS "$out/high_papr.log";! grep -Eq 'Fatal:|DIFF |SDF Error' "$out/high_papr.log"
a=$(sed -nE 's/^V21_ACTIVITY_START time=([0-9]+) checked=[0-9]+$/\1/p' "$out/high_papr.log");b=$(sed -nE 's/^V21_ACTIVITY_STOP time=([0-9]+) checked=[0-9]+$/\1/p' "$out/high_papr.log")
[[ $a =~ ^[0-9]+$ && $b =~ ^[0-9]+$ && $b -gt $a ]]
fsdb2saif "$out/high_papr.fsdb" -bt "${a}fs" -et "${b}fs" -o "$out/high_papr.saif" -logdir "$out/fsdb2saifLog" > "$out/high_papr.convert.log" 2>&1
grep -Fqx "(DURATION $((b-a)))" "$out/high_papr.saif"
export V21_PWR_TOP=$(cat "$d/top.txt") V21_PWR_NETLIST="$d/netlist/design.v" V21_PWR_SDC="$d/netlist/design.sdc" V21_PWR_DB="$lib/tcbn28hpcplusbwp7t40p140tt0p9v25c.db" V21_PWR_SAIF="$out/high_papr.saif" V21_PWR_OUT="$RUN/power/four/$v/high_papr_sdf"
mkdir -p "$V21_PWR_OUT";(cd "$V21_PWR_OUT";pt_shell -f "$ROOT/research/v2/entry_v21/scripts/power_four.tcl" > pt.log 2>&1)
