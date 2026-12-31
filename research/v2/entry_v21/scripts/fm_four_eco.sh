#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd);RUN=$(realpath "$1");v=$2;ref=${v%_eco};d="$RUN/synthesis/four/$v";out="$RUN/fm_four/$v"
mkdir -p "$out";test ! -f "$out/fm.log"
# Use the same elaboration parameters as the four-branch DC run. The reference
# wrapper is a generated research copy because Formality elaborates defaults.
python3 - "$RUN/bindings/$ref/wrapper.sv" "$out/wrapper_ref.sv" <<'PY'
import sys
from pathlib import Path
s=Path(sys.argv[1]).read_text();assert s.count('parameter int STEP = 5120')==1 and s.count('parameter int TIDSM_ORDER = 2')==1
Path(sys.argv[2]).write_text(s.replace('parameter int STEP = 5120','parameter int STEP = 7168').replace('parameter int TIDSM_ORDER = 2','parameter int TIDSM_ORDER = 1'))
PY
printf '%s\n' rtl/rf_interface/gt_tx_user_bridge.sv rtl/rf_interface/gt_tx_raw64_boundary.sv rtl/datapath/dsm/ef1/tid32_cartesian_fs4_gt_tx.sv "$out/wrapper_ref.sv" > "$out/ref.f"
if [[ $ref != A0 ]];then printf '%s\n' research/v2/round2/sim/v20_prefix_core.sv >> "$out/ref.f";fi
export V21_ROOT="$ROOT" V21_FM_OUT="$out" V21_FM_DB=$(find /home/ray/pdk/TSMC28/standard_cell_rvt -name tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db -print -quit) V21_FM_SVF="$d/netlist/design.svf" V21_FM_NETLIST="$d/netlist/design.v" V21_FILELIST="$out/ref.f" V21_FM_REF_TOP=tid32_thermo5_fs4_multipa_tx V21_FM_IMPL_TOP=$(cat "$d/top.txt")
(cd "$out";set +e;fm_shell -f "$ROOT/research/v2/entry_v21/scripts/fm.tcl" > fm.log 2>&1;echo $? > exit.txt)
