#!/usr/bin/env bash
# Reproduce stages in an isolated RUN. Never alters product sources or Git refs.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd)
cd "$ROOT"
R=research/v2/round2
stage=${1:?preflight|baseline|capture|align|x1|x2|step|dem|report|all|resume}
RUN=$(realpath -m "${2:?new or existing run directory}")
KIT=${KIT:-$ROOT/runs/v20_round2_input}
[[ $(git branch --show-current) == dsm_v2.0_research ]]
mkdir -p "$RUN"
if [[ -f "$RUN/handoff/DSM_V20_Round2_Feedback.zip" && ( "$stage" == all || "$stage" == resume ) ]];then
 python3 - "$ROOT" "$RUN" <<'PYV'
import hashlib,json,sys,zipfile
from pathlib import Path
root,run=map(Path,sys.argv[1:]);zpath=run/'handoff/DSM_V20_Round2_Feedback.zip'
with zipfile.ZipFile(zpath) as z:
 assert z.testzip() is None; m=json.loads(z.read('manifest.json'))
 for name,digest in m['source_hashes'].items():assert hashlib.sha256((root/name).read_bytes()).hexdigest()==digest,('source changed; use new RUN',name)
 for name,digest in m['artifact_sha256'].items():assert hashlib.sha256(z.read(name)).hexdigest()==digest,name
print(zpath,hashlib.sha256(zpath.read_bytes()).hexdigest())
PYV
 exit 0
fi
preflight() {
 (cd "$KIT" && sha256sum -c SHA256SUMS)
 printf '%s  %s\n' d2398d70cc0a41d0edc35c855041a67eb6c8920291be0c5537922859f8a294a0 "$KIT/DSM_V2_Screening.zip" | sha256sum -c -
 test "$(git rev-parse HEAD)" = e470bad01000c4dbb4340f4fbad98820c42a692e
 git diff --exit-code HEAD -- rtl verification configs filelists fpga models asic release
 if [[ ! -f "$RUN/protected_before.sha256" ]];then
  git status --short --branch > "$RUN/git_before.txt"
  git ls-files rtl verification configs filelists fpga models asic release | xargs -d '\n' sha256sum > "$RUN/protected_before.sha256" 2> "$RUN/protected_symlink_dirs.log" || true
  { python3 -VV;python3 -c 'import numpy; print(numpy.__version__)';make --version | head -1; } > "$RUN/tool_versions.txt"
 fi
 if [[ ! -e "$RUN/local_cases.csv" ]];then python3 -B "$KIT/cases.py" "$ROOT" > "$RUN/local_cases.csv";fi
 cmp "$KIT/expected_cases.csv" "$RUN/local_cases.csv"
 if [[ ! -e "$RUN/screening/SHA256SUMS" ]];then
  python3 -m zipfile -e "$KIT/DSM_V2_Screening.zip" "$RUN/screening"
  (cd "$RUN/screening" && sha256sum -c SHA256SUMS && bash run.sh) > "$RUN/pilot.log" 2>&1
 fi
}
baseline() { mkdir -p "$RUN/reprobe"; cp -n "$RUN/local_cases.csv" "$RUN/reprobe/" || true; python3 "$R/scripts/baseline.py" "$RUN/reprobe" --stage baseline "${@:1}"; }
align() { python3 "$R/models/align.py" "$RUN/reprobe"/R??; }
capture() {
 mkdir -p "$RUN/comm"
 if [[ ! -x "$RUN/comm/simv" ]];then vcs -full64 -sverilog -f filelists/ef1_fpga.f "$R/tests/tb_frontend.sv" -top tb_frontend -Mdir="$RUN/comm/csrc" -o "$RUN/comm/simv" -l "$RUN/comm/compile.log";fi
}
step() {
 capture
 for b in 20 100;do for a in 2800 4500 6500;do
  if [[ ! -f "$RUN/step_pairs_${b}_${a}.csv" || $(wc -l < "$RUN/step_pairs_${b}_${a}.csv") -ne 361 ]];then python3 "$R/models/communication.py" "$RUN" --bucket "$b,$a";fi
  if [[ ! -f "$RUN/gain_control_${b}_${a}.csv" || $(wc -l < "$RUN/gain_control_${b}_${a}.csv") -ne 41 ]];then python3 "$R/models/gain_control.py" "$RUN" "$b,$a";fi
 done;done
 if [[ ! -f "$RUN/communication_stress.csv" ]];then python3 "$R/models/communication.py" "$RUN" --stress;fi
}
x1() { python3 "$R/models/architectures.py" "$RUN"; }
x2() { python3 "$R/models/x2_communication.py" "$RUN"; }
dem() { python3 "$R/models/dem.py" "$RUN"; python3 "$R/models/dem_step.py" "$RUN"; }
report() { python3 "$R/scripts/audit.py" "$RUN"; python3 "$R/scripts/summarize.py" "$RUN"; python3 "$R/scripts/package.py" "$RUN"; }
case $stage in
 preflight) preflight;; baseline) preflight; baseline "${@:3}";; capture) capture;; align) align;; x1) x1;; x2) x2;; step) step;; dem) dem;; report) report;;
 all|resume) preflight
  # Complete prior runs are resumed by verifying original evidence; stage outputs are never overwritten by a product run.
  if [[ $(find "$RUN/reprobe" -mindepth 2 -maxdepth 2 -name alignment_scalar.json 2>/dev/null | wc -l) -lt 16 ]];then baseline; align;fi
  for id in R01 R02;do
   if [[ ! -f "$RUN/reprobe/${id}_repeat/alignment_scalar.json" ]];then
    python3 "$R/scripts/baseline.py" "$RUN/reprobe" --stage replay --case "$id" --suffix _repeat
    python3 "$R/models/align.py" "$RUN/reprobe/${id}_repeat"
   fi
  done
  if [[ ! -f "$RUN/x1.csv" ]];then x1;fi
  step
  "$R/scripts/rtl_checks.sh" "$RUN"
  if [[ ! -f "$RUN/x2_communication.csv" ]];then x2;fi
  if [[ ! -f "$RUN/dem_step_pairs.csv" ]];then dem;fi
  if [[ ! -f "$RUN/synthesis/A0/exit.txt" ]];then "$R/scripts/synth.sh" "$RUN";fi
  if [[ ! -f "$RUN/pre_fifo.csv" ]];then
   mkdir -p "$RUN/preprobe";cp -n "$RUN/local_cases.csv" "$RUN/preprobe/" || true
   python3 "$R/scripts/baseline.py" "$RUN/preprobe" --stage resume
   python3 "$R/scripts/check_pre_fifo.py" "$RUN"
  fi
  if [[ ! -f "$RUN/holdout_repeat.json" ]];then python3 "$R/models/check_communication.py" "$RUN";fi
  if [[ ! -f "$RUN/step_rtl_selected.csv" ]];then python3 "$R/models/replay_step.py" "$RUN" --selected;fi
  if [[ ! -f "$RUN/dem_common_control.csv" ]];then python3 "$R/models/dem_step.py" "$RUN";fi
  if [[ ! -f "$RUN/faults/minimized/results.csv" ]];then python3 "$R/models/minimize_faults.py" "$RUN";fi
  if [[ ! -f "$RUN/trace_replay/R16.log" ]];then
   mkdir -p "$RUN/trace_replay"
   for c in "$RUN/reprobe"/R??;do name=$(basename "$c");d1=$(find "$c" -maxdepth 1 -name '*.d1.csv' -print -quit);python3 "$RUN/screening/trace.py" "$RUN/trace_replay/$name" "$d1" > "$RUN/trace_replay/$name.log";done
  fi
  "$R/scripts/group_synth.sh" "$RUN"
  git ls-files rtl verification configs filelists fpga models asic release | xargs -d '\n' sha256sum > "$RUN/protected_after.sha256" 2> "$RUN/protected_symlink_dirs.log" || true
  cmp "$RUN/protected_before.sha256" "$RUN/protected_after.sha256"
  if [[ ! -f "$RUN/protected_symlinks.txt" ]];then git ls-files -s rtl verification configs filelists fpga models asic release | awk '$1==120000' > "$RUN/protected_symlinks.txt";fi
  report;;
 *) echo "Unknown stage $stage" >&2;exit 2;;
esac
