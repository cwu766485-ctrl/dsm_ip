#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd);RUN=$(realpath "$1");scope=$2;v=$3;out="$RUN/synthesis/$scope/${v}_eco";orig="$RUN/synthesis/$scope/$v"
python3 "$ROOT/research/v2/entry_v21/scripts/fanout_eco.py" "$RUN" "$scope" "$v"
export V21_ECO_OUT="$out" V21_ECO_SDC="$orig/netlist/design.sdc" V21_ECO_SCOPE="$scope" V21_ECO_VARIANT="${v}_eco" V21_LIB=$(dirname "$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db -print -quit)")
if [[ $scope == top ]];then export V21_ECO_SDC="$ROOT/asic/constraints/thermo5_asic_tx_top.sdc";fi
(cd "$out";set +e;dc_shell -f "$ROOT/research/v2/entry_v21/scripts/fanout_eco.tcl" > dc.log 2>&1;echo $? > exit.txt)
cp "$orig/netlist/design.svf" "$out/netlist/design.svf"
