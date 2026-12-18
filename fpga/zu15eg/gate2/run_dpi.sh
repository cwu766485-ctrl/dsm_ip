#!/usr/bin/env bash
set -euo pipefail
if [[ $# != 2 ]]; then
    echo 'usage: run_dpi.sh ef1|mash11 fresh_output_directory' >&2
    exit 2
fi
sku=$1
case "$sku" in
    ef1) arch=1; order=1; step=7168 ;;
    mash11) arch=3; order=2; step=5120 ;;
    *) exit 2 ;;
esac
here=$(cd -- "$(dirname -- "$0")" && pwd)
repo=$(cd -- "$here/../../.." && pwd)
driver=$repo/sw/thermo5_driver
mkdir -- "$2"
out=$(cd -- "$2" && pwd)
python3 "$here/../gate1a/golden.py" "$sku" "$out"
cd "$repo"
vcs -full64 -sverilog -timescale=1ns/1ps -ignore initializer_driver_checks +define+GATE2_DPI \
    -CFLAGS "-I$driver -I$driver/examples -I$here/fw" \
    -f "filelists/${sku}_fpga.f" "$here"/thermo5_gate2_{logic,epoch,stage,status}.sv \
    "$here"/../gate1b/thermo5_gate1b_{harness,reset}.sv "$here/tb_gate2.sv" \
    "$here/gate2_dpi.c" "$driver/thermo5_drv.c" "$driver/examples/tx_basic.c" \
    -top tb_gate2 -pvalue+tb_gate2.ARCH="$arch" -pvalue+tb_gate2.ORDER="$order" \
    -pvalue+tb_gate2.STEP="$step" -Mdir="$out/csrc" -o "$out/simv" -l "$out/build.log"
cd "$out"
./simv -l simulate.log
grep -q '^GATE2_DPI_PASS' simulate.log
python3 "$here/compare.py" "$sku" "$out" "$out/soc_capture.csv" dpi | tee golden_compare.log
