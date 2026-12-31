#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd);cd "$ROOT";RUN=$(realpath "$1");v=$2
out="$RUN/rf/$v";mkdir -p "$out"
if [[ ! -e "$RUN/rf/vectors/directed/tid32_thermo5_frontend_pa0.mem" ]];then
 mkdir -p "$RUN/rf/vectors"
 python3 verification/uvm/refmodel/python/generate_thermo5_frontend_vectors.py --output-dir "$RUN/rf/vectors/directed" --words 112 --seed 130212 --interp-mode centered_cubic --dpd-profile identity --tidsm-order 1 --step 7168 --dsm-mode tidsm --frame-start-words 1,57 --frame-gains 16384,16384
 python3 integration/tests/make_qam_smoke_vectors.py ef1 "$RUN/rf/vectors/qam" > "$RUN/rf/vectors/qam_words"
fi
# No product files are edited; exact rational half-clock schedule in copied bench.
python3 - "$out" <<'PY'
from pathlib import Path
import sys
out=Path(sys.argv[1]);s=Path('integration/tests/tb_thermo5_asic_tx_top.sv').read_text().replace('always #2285.714 core_clk = ~core_clk;', 'initial forever begin for(int k=0;k<7;k++) begin #(k<5?2285.714:2285.715) core_clk=~core_clk; end end')
(out/'tb.sv').write_text(s)
PY
vcs -full64 -sverilog -f "$RUN/bindings/$v/asic.f" integration/rf_stub/thermo5_rf_serializer_model.sv "$out/tb.sv" research/v2/entry_v21/sim/rf_probe.sv -top tb_thermo5_asic_tx_top -Mdir="$out/csrc" -o "$out/simv" -l "$out/compile.log"
"$out/simv" +VECTORS="$RUN/rf/vectors/directed" +WORDS=112 +PACKETS=2 +V21_RF_TRACE="$out/directed_trace.csv" -l "$out/directed.log"
for marker in THERMO5_ASIC_PAYLOAD_PASS THERMO5_ASIC_RESET_UNDERFLOW_PASS THERMO5_ASIC_LINK_LOSS_PASS;do grep -q "$marker" "$out/directed.log";done
"$out/simv" +VECTORS="$RUN/rf/vectors/qam" +WORDS="$(cat "$RUN/rf/vectors/qam_words")" +PACKETS=1 +V21_RF_TRACE="$out/qam_trace.csv" -l "$out/qam.log"
grep -q THERMO5_ASIC_PAYLOAD_PASS "$out/qam.log"
