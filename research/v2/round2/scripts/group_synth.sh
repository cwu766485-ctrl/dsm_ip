#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd);RUN=$(realpath "$1")
export R2_ROOT="$ROOT" R2_LIB=${R2_LIB:-$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db -print -quit)}
for g in 4 8;do for share in 0 1;do
 out="$RUN/group_synthesis/G${g}_S${share}";mkdir -p "$out/work";if [[ -e "$out/exit.txt" ]];then continue;fi
 (cd "$out";export R2_G=$g R2_SHARE=$share;set +e;dc_shell -f "$ROOT/research/v2/round2/scripts/synth_group.tcl" > dc.log 2>&1;echo $? > exit.txt)
done;done
