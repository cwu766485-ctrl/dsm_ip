#!/usr/bin/env bash
# Start in a login environment configured for VCS/DC/PT/VC Formal. Each experiment uses a new directory.
set -uo pipefail
ROOT=$(cd "$(dirname "$0")/../../.." && pwd);cd "$ROOT";S="$ROOT/research/v2/entry_v21/scripts"
[[ $(git branch --show-current) == dsm_v2.0_research ]] || exit 2
mkdir -p "$ROOT/runs/dsm_v21_entry";RUN=$(mktemp -d "$ROOT/runs/dsm_v21_entry/entry.XXXXXXXX");printf '%s\n' "$RUN"
python3 "$S/prepare.py" "$RUN" || exit 2
python3 "$S/generate.py" "$RUN" || exit 2
run_logged(){ local name=$1;shift; "$@" > "$RUN/$name.log" 2>&1;echo $? > "$RUN/$name.exit"; }
for v in A0 G8 K4;do run_logged "uvm_$v" python3 "$S/uvm.py" "$RUN" "$v" & done;wait
run_logged align python3 "$S/align.py" "$RUN";run_logged case_audit python3 "$S/case_audit.py" "$RUN"
for v in A0 G8 K4;do run_logged "rf_$v" bash "$S/sim_rf.sh" "$RUN" "$v";run_logged "comm_$v" python3 "$S/comm.py" "$RUN" "$v";done
run_logged standalone_driver bash "$S/standalone.sh" "$RUN"
run_logged step python3 "$S/step_audit.py" "$RUN"
mkdir "$RUN/formal_retry";export V21_ROOT="$ROOT" V21_FORMAL_OUT="$RUN/formal_retry" VC_STATIC_HOME=/opt/Synopsys/vc_formal/V-2023.12-SP2
(cd "$V21_FORMAL_OUT";vc_static_shell -f "$S/formal.tcl" > formal.log 2>&1) &
(mkdir "$RUN/formal_group32";export V21_FORMAL_OUT="$RUN/formal_group32";cd "$V21_FORMAL_OUT";vc_static_shell -f "$S/formal_group32.tcl" > formal.log 2>&1) &
# Start independent scopes. Candidate PPA can only be admitted after correctness PASS.
for v in A0 G8 K4;do run_logged "activity_$v" bash "$S/activity.sh" "$RUN" "$v";done &
for v in A0 G8 K4;do (run_logged "synth_top_$v" bash "$S/synth.sh" "$RUN" top "$v";if [[ $(cat "$RUN/synth_top_$v.exit") == 0 ]];then run_logged "pt_top_$v" bash "$S/pt.sh" "$RUN" top "$v";run_logged "power_top_$v" bash "$S/power_top.sh" "$RUN" "$v";fi) & done
(for v in A0 G8 K4;do run_logged "synth_four_$v" bash "$S/synth.sh" "$RUN" four "$v";if [[ $(cat "$RUN/synth_four_$v.exit") == 0 ]];then run_logged "pt_four_$v" bash "$S/pt.sh" "$RUN" four "$v";run_logged "power_four_$v" bash "$S/power_four.sh" "$RUN" "$v";fi;done) &
(for v in G4 K8 G8 K4 A0;do run_logged "synth_single_$v" bash "$S/synth.sh" "$RUN" single "$v";if [[ $(cat "$RUN/synth_single_$v.exit") == 0 ]];then run_logged "pt_single_$v" bash "$S/pt.sh" "$RUN" single "$v";fi;done) &
wait
for v in A0 G8 K4;do
 if grep -q '^V21_SYNTH_COMPLETE' "$RUN/synthesis/four/$v/dc.log" 2>/dev/null;then run_logged "fm_four_$v" bash "$S/fm_four.sh" "$RUN" "$v";fi
done
if grep -q '^V21_SYNTH_COMPLETE' "$RUN/synthesis/four/G8/dc.log" 2>/dev/null;then run_logged targeted_four_G8 bash "$S/targeted.sh" "$RUN" four G8;fi
if grep -q 'g_branch_0__g_order1_u_tid/n2919.*VIOLATED' "$RUN/synthesis/four/A0/reports/post_repair_constraints.rpt" && grep -q 'g_branch_0__g_order1_u_tid/n2922.*VIOLATED' "$RUN/synthesis/four/A0/reports/post_repair_constraints.rpt";then
 run_logged a0_fanout_eco bash "$S/a0_fanout_eco.sh" "$RUN"
 if grep -q '^V21_SYNTH_COMPLETE' "$RUN/synthesis/four/A0_eco/dc.log";then
  run_logged pt_four_A0_eco bash "$S/pt.sh" "$RUN" four A0_eco
  run_logged fm_four_A0_eco bash "$S/fm_four_eco.sh" "$RUN" A0_eco
  run_logged power_four_A0_eco bash "$S/power_four.sh" "$RUN" A0_eco
 fi
fi
for v in K4 A0;do
 report="$RUN/pt/top/$v/ssg0p81vm40c/constraints.rpt"
 if grep -q '^   max_fanout' "$report" 2>/dev/null && grep -q 'VIOLATED' "$report";then
  run_logged "fanout_eco_top_$v" bash "$S/fanout_eco.sh" "$RUN" top "$v"
  if grep -q '^V21_SYNTH_COMPLETE' "$RUN/synthesis/top/${v}_eco/dc.log";then
   mkdir -p "$RUN/bindings/${v}_eco";cp "$RUN/bindings/$v/asic.f" "$RUN/bindings/${v}_eco/asic.f"
   run_logged "pt_top_${v}_eco" bash "$S/pt.sh" "$RUN" top "${v}_eco"
   run_logged "power_top_${v}_eco" bash "$S/power_top.sh" "$RUN" "${v}_eco"
  fi
 fi
done
python3 "$S/handoff.py" "$RUN"
