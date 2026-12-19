#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
cd "$root"
out=$(realpath -m "${1:?new output directory}")
if [[ -e "$out/compile.log" ]]; then
  printf "Refusing to overwrite prior VCS run: %s\n" "$out" >&2
  exit 2
fi
mkdir -p "$out"
python3 research/analysis/clipping.py generate "$out"
"${VCS:-vcs}" -full64 -sverilog -kdb -debug_access+all -f filelists/ef1_asic.f integration/rf_stub/thermo5_rf_serializer_model.sv asic/power/tb_thermo5_asic_power.sv research/analysis/capture_sat.sv -top tb_thermo5_asic_power -Mdir="$out/csrc" -o "$out/simv" -l "$out/compile.log"
for vectors in "$out"/vectors/*; do
  name=$(basename "$vectors")
  "$out/simv" +ACTIVITY_MODE=active_256qam +VECTORS="$vectors" +WORDS=224 +PACKETS=1 +CAPTURE="$out/$name.csv" -l "$out/$name.log"
  grep -q THERMO5_ASIC_PAYLOAD_PASS "$out/$name.log"
done
python3 research/analysis/clipping.py summarize "$out"
