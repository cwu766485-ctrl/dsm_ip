#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd);cd "$ROOT";RUN=$(realpath "$1")
R2="$ROOT/runs/dsm_v20_round2/20261219-231112-e470bad-r2"
mkdir -p "$RUN/standalone" "$RUN/continuation" "$RUN/fault"
python3 - "$RUN" <<'PY'
from pathlib import Path
import csv,sys
r=Path(sys.argv[1]);s=Path('research/v2/round2/tests/tb_prefix.sv').read_text().replace('k==1?2:k==2?4:2','k==1?8:k==2?4:2')
assert 'k==1?8:k==2?4:2' in s
(r/'standalone/tb.sv').write_text(s)
(r/'continuation/tb.sv').write_text(s.replace('for(int j=0;j<n;j++) begin','for(int j=0;j<n+40;j++) begin\n   if(j==n) begin @(negedge clk);in_valid=0;pa_ready=15;repeat(4)@(negedge clk);end'))
rows=csv.DictReader(next((r/'uvm/A0/R07').glob('*.d1.csv')).open());(r/'standalone/random.mem').write_text(''.join(' '.join(''.join(f'{int(row[f"{a}{i}"])&65535:04x}' for i in reversed(range(32))) for a in 'iq')+'\n' for row in rows))
rows=csv.DictReader((r/'comm/A0/b20_r4500_s2000_g16384/d1_packed.csv').open());(r/'standalone/ofdm.mem').write_text(''.join(row['i']+' '+row['q']+'\n' for row in rows))
PY
sources=(rtl/rf_interface/gt_tx_user_bridge.sv rtl/rf_interface/gt_tx_raw64_boundary.sv rtl/datapath/dsm/ef1/tid32_cartesian_fs4_gt_tx.sv rtl/datapath/ti_duc/tid32_thermo5_fs4_multipa_tx.sv research/v2/round2/sim/v20_prefix_core.sv)
for case in standalone continuation fault;do
 d="$RUN/$case";bench="$d/tb.sv";defs=();if [[ $case == fault ]];then bench="$RUN/standalone/tb.sv";defs=(+define+V20_MUTATION);fi
 vcs -full64 -sverilog "${defs[@]}" "${sources[@]}" "$bench" -top tb_prefix -Mdir="$d/csrc" -o "$d/simv" -l "$d/compile.log"
 case $case in
 standalone) for input in random ofdm;do "$d/simv" +INPUT="$d/$input.mem" -l "$d/$input.log";grep -q V20_PREFIX_PASS "$d/$input.log";! grep -Eq 'Fatal:|DIFF ' "$d/$input.log";done;;
 continuation) "$d/simv" +INPUT="$RUN/standalone/ofdm.mem" -l "$d/run.log";grep -q V20_PREFIX_PASS "$d/run.log";! grep -Eq 'Fatal:|DIFF ' "$d/run.log";;
 fault) "$d/simv" +INPUT="$RUN/standalone/random.mem" +FAULT_STALL -l "$d/stall.log" || true;grep -q 'DIFF word' "$d/stall.log";! grep -q V20_PREFIX_PASS "$d/stall.log";;
 esac
done
