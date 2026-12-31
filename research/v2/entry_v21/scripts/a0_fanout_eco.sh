#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd);RUN=$(realpath "$1");out="$RUN/synthesis/four/A0_eco"
python3 "$ROOT/research/v2/entry_v21/scripts/a0_fanout_eco.py" "$RUN"
export V21_ECO_OUT="$out" V21_ECO_SDC="$RUN/synthesis/four/A0/netlist/design.sdc" V21_LIB=$(dirname "$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db -print -quit)")
(cd "$out";set +e;dc_shell -f "$ROOT/research/v2/entry_v21/scripts/a0_fanout_eco.tcl" > dc.log 2>&1;echo $? > exit.txt)
# The ECO adds only identity buffers. Use original fresh DC guidance for LEC.
cp "$RUN/synthesis/four/A0/netlist/design.svf" "$out/netlist/design.svf"
