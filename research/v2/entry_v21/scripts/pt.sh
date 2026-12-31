#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd);RUN=$(realpath "$1");scope=$2;v=$3
lib=$(dirname "$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db -print -quit)")
d="$RUN/synthesis/$scope/$v";test -f "$d/netlist/design.v";grep -q 'V21_SYNTH_COMPLETE' "$d/dc.log"
export V21_PT_NETLIST="$d/netlist/design.v" V21_PT_TOP=$(cat "$d/top.txt") V21_PT_SDC="$d/netlist/design.sdc"
if [[ "$scope" == top ]];then export V21_PT_SDC="$ROOT/asic/constraints/thermo5_asic_tx_top.sdc";fi
export V21_PT_SCOPE="$scope" V21_PT_VARIANT="$v" V21_PT_ROOT="$ROOT"
for corner in ssg0p81vm40c ssg0p81v125c ffg0p99vm40c ffg0p99v125c tt0p9v25c;do
 export V21_PT_CORNER="$corner"
 export V21_PT_DB="$lib/tcbn28hpcplusbwp7t40p140${corner}.db" V21_PT_OUT="$RUN/pt/$scope/$v/$corner";mkdir -p "$V21_PT_OUT";test ! -e "$V21_PT_OUT/pt.log"
 (cd "$V21_PT_OUT";set +e;pt_shell -f "$ROOT/research/v2/entry_v21/scripts/pt.tcl" > pt.log 2>&1;echo $? > exit.txt)
done
