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

convert_activity() {
  local mode=$1 start_fs stop_fs
  local log="$out/$1.log"
  local saif="$out/${sku}_$1.saif"
  start_fs=$(sed -nE "s/^THERMO5_ASIC_ACTIVITY_START mode=$mode time=([0-9]+) checked=[0-9]+$/\1/p" "$log")
  stop_fs=$(sed -nE "s/^THERMO5_ASIC_ACTIVITY_STOP mode=$mode time=([0-9]+) checked=[0-9]+$/\1/p" "$log")
  if [[ ! $start_fs =~ ^[0-9]+$ || ! $stop_fs =~ ^[0-9]+$ ]] || (( stop_fs <= start_fs )); then
    printf 'Invalid activity window in %s\n' "$log" >&2
    return 1
  fi
  test -s "$out/${sku}_$mode.fsdb"
  "$fsdb2saif_bin" "$out/${sku}_$mode.fsdb" \
    -bt "${start_fs}fs" -et "${stop_fs}fs" -o "$saif" \
    -logdir "$out/fsdb2saifLog"
  grep -Fqx '(TIMESCALE 1 fs)' "$saif"
  grep -Fqx "(DURATION $((stop_fs - start_fs)))" "$saif"
}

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
convert_activity active_256qam

"$out/simv" -no_save \
  +ACTIVITY_MODE=idle_muted \
  "+FSDB_OUT=$out/${sku}_idle_muted.fsdb" \
  -l "$out/idle_muted.log"

grep -q 'THERMO5_ASIC_IDLE_ACTIVITY_PASS' "$out/idle_muted.log"
convert_activity idle_muted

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
    convert_activity "$mode"
  done
fi

echo "THERMO5_V16_ACTIVITY_GEN_PASS SKU=$sku OUT=$out"
