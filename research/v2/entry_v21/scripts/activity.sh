#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd);cd "$ROOT";RUN=$(realpath "$1");v=$2
out="$RUN/activity/$v";mode_compile=${3:-rtl};if [[ $mode_compile == gate ]];then out="$RUN/activity_gate/$v";fi;mkdir -p "$out"
if [[ $mode_compile == gate ]];then
 exec 9>"$out/fresh_activity.lock";flock -x 9
 if [[ -s "$out/fresh_activity.sha256" ]] && (cd "$ROOT";sha256sum -c "$out/fresh_activity.sha256") && [[ $(find "$out" -maxdepth 1 -name '*.saif' | wc -l) == 5 ]];then
  echo "V21_SAME_RUN_ACTIVITY_REUSE $out";exit 0
 fi
 if [[ -e "$out/compile.log" ]];then
  attempt="$RUN/failed_attempts/top_gate_${v}_$(date +%Y%m%d_%H%M%S)";mkdir -p "$attempt"
  find "$out" -mindepth 1 -maxdepth 1 ! -name fresh_activity.lock -exec mv -t "$attempt" {} +
 fi
fi
qam="$RUN/rf/vectors/qam";words=$(cat "$RUN/rf/vectors/qam_words")
if [[ ! -f "$RUN/activity/high_papr/tid32_thermo5_frontend_pa0.mem" ]];then
 python3 - "$RUN" <<'PY'
import sys
from pathlib import Path
import numpy as np
sys.path.insert(0,'verification/uvm/refmodel/python')
from dsm_refmodel.thermo5 import run_centered_cubic_frontend,write_vectors
run=Path(sys.argv[1]);ref=np.load('runs/dsm_v20_round2/20261219-231112-e470bad-r2/comm/stress_high_papr/reference.npz');x=ref['source'];i=x[:,0].reshape(-1,8).tolist();q=x[:,1].reshape(-1,8).tolist();st=[1]+[0]*(len(i)-1);g=[16384]*len(i);p=run_centered_cubic_frontend(i,q,st,g,step=7168,tidsm_order=1);write_vectors(run/'activity/high_papr',i,q,st,g,p)
PY
fi
python3 - "$out" <<'PY'
from pathlib import Path
import sys
s=Path('asic/power/tb_thermo5_asic_power.sv').read_text().replace('always #2285.714 core_clk = ~core_clk;', 'initial forever begin for(int k=0;k<7;k++) begin #(k<5?2285.714:2285.715) core_clk=~core_clk; end end').replace('checked == 16','checked == 64').replace('repeat (words - 16)','repeat (words - 64)').replace('repeat (9 * (words - 16))','repeat (9 * (words - 64))')
(Path(sys.argv[1])/'tb.sv').write_text(s)
PY
sources=(-f "$RUN/bindings/$v/asic.f")
if [[ $mode_compile == gate ]];then
 cell=$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name tcbn28hpcplusbwp7t40p140.v -print -quit)
 sources=(+delay_mode_zero +notimingcheck "$cell" "$RUN/synthesis/top/$v/netlist/design.v")
fi
vcs -full64 -sverilog -kdb -debug_access+all "${sources[@]}" integration/rf_stub/thermo5_rf_serializer_model.sv "$out/tb.sv" -top tb_thermo5_asic_power -Mdir="$out/csrc" -o "$out/simv" -l "$out/compile.log"
for scene in active_256qam duty_50 duty_10 idle_muted high_papr;do
 mode=$scene;vec=$qam;n=$words
 if [[ $scene == high_papr ]];then mode=active_256qam;vec="$RUN/activity/high_papr";n=1176;fi
 "$out/simv" +ACTIVITY_MODE="$mode" +VECTORS="$vec" +WORDS="$n" +PACKETS=1 +FSDB_OUT="$out/$scene.fsdb" -l "$out/$scene.log"
 grep -Eq 'THERMO5_ASIC_(PAYLOAD|IDLE_ACTIVITY)_PASS' "$out/$scene.log"
 ! grep -Eq 'Fatal:|DIFF ' "$out/$scene.log"
 a=$(sed -nE 's/^THERMO5_ASIC_ACTIVITY_START.*time=([0-9]+) checked=[0-9]+$/\1/p' "$out/$scene.log")
 b=$(sed -nE 's/^THERMO5_ASIC_ACTIVITY_STOP.*time=([0-9]+) checked=[0-9]+$/\1/p' "$out/$scene.log")
 [[ $a =~ ^[0-9]+$ && $b =~ ^[0-9]+$ && $b -gt $a ]]
 fsdb2saif "$out/$scene.fsdb" -bt "${a}fs" -et "${b}fs" -o "$out/$scene.saif" -logdir "$out/fsdb2saifLog" > "$out/$scene.convert.log" 2>&1
 grep -Fqx "(DURATION $((b-a)))" "$out/$scene.saif"
done

if [[ $mode_compile == gate ]];then
 sha256sum "$RUN/synthesis/top/$v/netlist/design.v" "$out/tb.sv" "$out"/*.saif "$out"/active_256qam.log "$out"/duty_50.log "$out"/duty_10.log "$out"/idle_muted.log "$out"/high_papr.log "$RUN/rf/vectors/qam/"*.mem "$RUN/activity/high_papr/"*.mem > "$out/fresh_activity.sha256"
fi
