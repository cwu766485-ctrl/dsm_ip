#!/usr/bin/env bash
# Independent candidate RTL, mutation tests, group arithmetic and STEP replay.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd);cd "$ROOT"
RUN=$(realpath "$1");R=research/v2/round2
sources=(rtl/rf_interface/gt_tx_user_bridge.sv rtl/rf_interface/gt_tx_raw64_boundary.sv rtl/datapath/dsm/ef1/tid32_cartesian_fs4_gt_tx.sv rtl/datapath/ti_duc/tid32_thermo5_fs4_multipa_tx.sv)
mkdir -p "$RUN/prefix" "$RUN/faults" "$RUN/shared" "$RUN/group_compare" "$RUN/step_rtl"
if [[ ! -f "$RUN/prefix/input.mem" ]];then
 python3 - "$RUN" <<'PY'
import csv,sys
from pathlib import Path
r=Path(sys.argv[1]);src=next((r/'reprobe/R07').glob('*.d1.csv'))
with src.open() as f,(r/'prefix/input.mem').open('w') as o:
 for row in csv.DictReader(f):o.write(' '.join(''.join(f'{int(row[f"{a}{i}"])&65535:04x}' for i in reversed(range(32))) for a in 'iq')+'\n')
PY
fi
if [[ ! -x "$RUN/prefix/simv" ]];then vcs -full64 -sverilog "${sources[@]}" "$R/sim/v20_prefix_core.sv" "$R/tests/tb_prefix.sv" -top tb_prefix -Mdir="$RUN/prefix/csrc" -o "$RUN/prefix/simv" -l "$RUN/prefix/compile.log";fi
if [[ ! -f "$RUN/prefix/run.log" ]];then "$RUN/prefix/simv" +INPUT="$RUN/prefix/input.mem" -l "$RUN/prefix/run.log";fi
grep -q V20_PREFIX_PASS "$RUN/prefix/run.log"
if [[ ! -f "$RUN/prefix/ofdm.log" ]];then
 python3 - "$RUN" <<'PY'
import csv,sys
from pathlib import Path
r=Path(sys.argv[1]);p=r/'comm'/'b20_r4500_s1000_g16384'/'d1_packed.csv';(r/'prefix/ofdm.mem').write_text(''.join(x['i']+' '+x['q']+'\n' for x in csv.DictReader(p.open())))
PY
 "$RUN/prefix/simv" +INPUT="$RUN/prefix/ofdm.mem" -l "$RUN/prefix/ofdm.log"
fi
if [[ ! -x "$RUN/faults/simv" ]];then vcs -full64 -sverilog +define+V20_MUTATION "${sources[@]}" "$R/sim/v20_prefix_core.sv" "$R/tests/tb_prefix.sv" -top tb_prefix -Mdir="$RUN/faults/csrc" -o "$RUN/faults/simv" -l "$RUN/faults/compile.log";fi
for fault in Q GROUP STALL SIGN;do
 if [[ ! -f "$RUN/faults/$fault.log" ]];then "$RUN/faults/simv" +INPUT="$RUN/prefix/input.mem" +FAULT_$fault -l "$RUN/faults/$fault.log" || true;fi
 grep -q 'DIFF word' "$RUN/faults/$fault.log"
done
for pair in 'shared tb_shared' 'group_compare tb_group_compare'; do
 read -r folder top <<< "$pair"
 if [[ ! -x "$RUN/$folder/simv" ]];then vcs -full64 -sverilog "$R/sim/v20_shared_group.sv" "$R/tests/$top.sv" -top "$top" -Mdir="$RUN/$folder/csrc" -o "$RUN/$folder/simv" -l "$RUN/$folder/compile.log";fi
 if [[ ! -f "$RUN/$folder/run.log" ]];then "$RUN/$folder/simv" -l "$RUN/$folder/run.log";fi
 done
if [[ ! -x "$RUN/step_rtl/simv" ]];then vcs -full64 -sverilog "${sources[@]}" "$R/tests/tb_step.sv" -top tb_step -Mdir="$RUN/step_rtl/csrc" -o "$RUN/step_rtl/simv" -l "$RUN/step_rtl/compile.log";fi
if [[ ! -f "$RUN/step_rtl.csv" ]];then python3 "$R/models/replay_step.py" "$RUN";fi
