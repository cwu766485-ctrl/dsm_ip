#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$root"
sku=${1:?expected ef1 or mash11}
out=${2:?expected a fresh output directory}
# Optional third argument "parent": run through the reference SoC parent
# reset (asic/integration/thermo5_soc_reset_ref.sv, V18-SYS-07) with
# SOC_RESET_SEEDS random release phases (default 4).
reset_mode=${3:-ip}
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
extra=()
case "$reset_mode" in
  ip) ;;
  parent) extra=(+define+THERMO5_SOC_RESET_REF asic/integration/thermo5_soc_reset_ref.sv) ;;
  *) printf 'Unknown reset mode %s\n' "$reset_mode" >&2; exit 2 ;;
esac
"$vcs" -full64 -sverilog -f "filelists/${sku}_asic.f" "${extra[@]}" \
  integration/rf_stub/thermo5_rf_serializer_model.sv integration/tests/tb_thermo5_asic_tx_top.sv \
  -top tb_thermo5_asic_tx_top -Mdir="$out/csrc" -o "$out/simv" -l "$out/compile.log"
if [ "$reset_mode" = parent ]; then
  for seed in $(seq 1 "${SOC_RESET_SEEDS:-4}"); do
    log="$out/parent_seed${seed}.log"
    "$out/simv" -no_save "+ntb_random_seed=$seed" "+VECTORS=$out/directed_vectors" +WORDS=112 +PACKETS=2 -l "$log"
    for marker in THERMO5_ASIC_PAYLOAD_PASS THERMO5_ASIC_RESET_UNDERFLOW_PASS \
                  THERMO5_ASIC_LINK_LOSS_PASS THERMO5_SOC_RESET_REF_PASS; do
      grep -q "$marker" "$log"
    done
  done
  exit 0
fi
"$out/simv" -no_save "+VECTORS=$out/directed_vectors" +WORDS=112 +PACKETS=2 -l "$out/directed.log"
grep -q 'THERMO5_ASIC_PAYLOAD_PASS' "$out/directed.log"
grep -q 'THERMO5_ASIC_RESET_UNDERFLOW_PASS' "$out/directed.log"
grep -q 'THERMO5_ASIC_LINK_LOSS_PASS' "$out/directed.log"
"$out/simv" -no_save "+VECTORS=$out/qam_vectors" "+WORDS=$qam_words" +PACKETS=1 -l "$out/qam.log"
grep -q 'THERMO5_ASIC_PAYLOAD_PASS' "$out/qam.log"
