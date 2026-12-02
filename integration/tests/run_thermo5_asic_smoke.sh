#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$root"
sku=${1:?expected ef1 or mash11}
out=${2:?expected a fresh output directory}
mkdir -p "$out"
out=$(cd "$out" && pwd)
python=${PYTHON:-python3.12}
vcs=${VCS:-vcs}
case "$sku" in
  ef1) order=1; step=7168; mode=tidsm ;;
  mash11) order=2; step=5120; mode=mash11 ;;
  *) printf 'Unknown SKU %s\n' "$sku" >&2; exit 2 ;;
esac
"$python" verification/uvm/refmodel/python/generate_thermo5_frontend_vectors.py \
  --output-dir "$out/directed_vectors" --words 112 --seed 130212 \
  --interp-mode centered_cubic --dpd-profile identity --tidsm-order "$order" \
  --step "$step" --dsm-mode "$mode" --frame-start-words 1,57 --frame-gains 16384,16384
qam_words=$("$python" integration/tests/make_qam_smoke_vectors.py "$sku" "$out/qam_vectors")
"$vcs" -full64 -sverilog -f "filelists/${sku}_asic.f" \
  integration/rf_stub/thermo5_rf_serializer_model.sv integration/tests/tb_thermo5_asic_tx_top.sv \
  -top tb_thermo5_asic_tx_top -Mdir="$out/csrc" -o "$out/simv" -l "$out/compile.log"
"$out/simv" -no_save "+VECTORS=$out/directed_vectors" +WORDS=112 +PACKETS=2 -l "$out/directed.log"
grep -q 'THERMO5_ASIC_PAYLOAD_PASS' "$out/directed.log"
grep -q 'THERMO5_ASIC_RESET_UNDERFLOW_PASS' "$out/directed.log"
grep -q 'THERMO5_ASIC_LINK_LOSS_PASS' "$out/directed.log"
"$out/simv" -no_save "+VECTORS=$out/qam_vectors" "+WORDS=$qam_words" +PACKETS=1 -l "$out/qam.log"
grep -q 'THERMO5_ASIC_PAYLOAD_PASS' "$out/qam.log"
