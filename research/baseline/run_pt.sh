#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
source_root=${PH0_SOURCE_ROOT:?set original evidence checkout}
lib_dir=${PH0_LIB_DIR:?set 28nm RVT NLDM library directory}
pt=${PT_SHELL:-pt_shell}
sku=${1:?ef1 or mash11}
mode=${2:?power or timing}
out=${3:?new output directory}
if [[ -e "$out/pt.log" ]]; then
  printf "Refusing to overwrite prior PT run: %s\n" "$out" >&2
  exit 2
fi
mkdir -p "$out"
cd "$out"
export PH0_MODE=$mode
export PH0_NETLIST="$source_root/runs/v16p1_cg/dc/$sku/netlist/thermo5_asic_${sku}_cg_syn.v"
export PH0_SDC="$root/asic/constraints/thermo5_asic_tx_top.sdc"
if [[ $mode == power ]]; then
  corner=tt0p9v25c
  export PH0_MAP="$source_root/runs/v16p1_cg/fm/$sku/reports/fm_primepower_saif_map.tcl"
  export PH0_SAIF="$source_root/runs/v16p1_final_audit.6nQQVI/${sku}_active_256qam.saif"
else
  corner=ssg0p81vm40c
fi
export PH0_DB="$lib_dir/tcbn28hpcplusbwp7t40p140${corner}.db"
"$pt" -f "$root/research/baseline/query_pt.tcl" > pt.log 2>&1
grep -q PHASE0_QUERY_COMPLETE pt.log
