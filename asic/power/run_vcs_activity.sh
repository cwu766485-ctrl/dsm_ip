#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$root"

sku=${1:?expected ef1 or mash11}
out=${2:-"$root/runs/v16_power/activity/$sku"}
mkdir -p "$out"
out=$(cd "$out" && pwd)

python=${PYTHON:-python3.12}
vcs=${VCS:-vcs}
fsdb2saif_bin=${FSDB2SAIF:-fsdb2saif}
unset VCS_ARCH_OVERRIDE

case "$sku" in
  ef1|mash11) ;;
  *) printf 'Unknown SKU %s\n' "$sku" >&2; exit 2 ;;
esac

qam_words=$("$python" integration/tests/make_qam_smoke_vectors.py "$sku" "$out/qam_vectors")

"$vcs" -full64 -sverilog -kdb -debug_access+all \
  -f "filelists/${sku}_asic.f" \
  integration/rf_stub/thermo5_rf_serializer_model.sv \
  asic/power/tb_thermo5_asic_power.sv \
  -top tb_thermo5_asic_power \
  -Mdir="$out/csrc" -o "$out/simv" -l "$out/compile.log"

"$out/simv" -no_save \
  +ACTIVITY_MODE=active_256qam \
  "+VECTORS=$out/qam_vectors" \
  "+WORDS=$qam_words" \
  +PACKETS=1 \
  "+FSDB_OUT=$out/${sku}_active_256qam.fsdb" \
  -l "$out/active_256qam.log"

grep -q 'THERMO5_ASIC_PAYLOAD_PASS' "$out/active_256qam.log"
grep -q 'THERMO5_ASIC_ACTIVITY_STOP' "$out/active_256qam.log"
test -s "$out/${sku}_active_256qam.fsdb"

"$fsdb2saif_bin" "$out/${sku}_active_256qam.fsdb" \
  -o "$out/${sku}_active_256qam.saif" \
  -logdir "$out/fsdb2saifLog"
test -s "$out/${sku}_active_256qam.saif"

"$out/simv" -no_save \
  +ACTIVITY_MODE=idle_muted \
  "+FSDB_OUT=$out/${sku}_idle_muted.fsdb" \
  -l "$out/idle_muted.log"

grep -q 'THERMO5_ASIC_IDLE_ACTIVITY_PASS' "$out/idle_muted.log"
grep -q 'THERMO5_ASIC_ACTIVITY_STOP' "$out/idle_muted.log"
test -s "$out/${sku}_idle_muted.fsdb"

"$fsdb2saif_bin" "$out/${sku}_idle_muted.fsdb" \
  -o "$out/${sku}_idle_muted.saif" \
  -logdir "$out/fsdb2saifLog"
test -s "$out/${sku}_idle_muted.saif"

if [[ "${INCLUDE_DUTY_CYCLES:-0}" == "1" ]]; then
  for mode in duty_50 duty_10; do
    "$out/simv" -no_save \
      "+ACTIVITY_MODE=$mode" \
      "+VECTORS=$out/qam_vectors" \
      "+WORDS=$qam_words" \
      +PACKETS=1 \
      "+FSDB_OUT=$out/${sku}_${mode}.fsdb" \
      -l "$out/${mode}.log"
    grep -q 'THERMO5_ASIC_PAYLOAD_PASS' "$out/${mode}.log"
    grep -q 'THERMO5_ASIC_ACTIVITY_STOP' "$out/${mode}.log"
    test -s "$out/${sku}_${mode}.fsdb"
    "$fsdb2saif_bin" "$out/${sku}_${mode}.fsdb" \
      -o "$out/${sku}_${mode}.saif" \
      -logdir "$out/fsdb2saifLog"
    test -s "$out/${sku}_${mode}.saif"
  done
fi

echo "THERMO5_V16_ACTIVITY_GEN_PASS SKU=$sku OUT=$out"
