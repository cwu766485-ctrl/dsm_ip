#!/usr/bin/env bash
# V1.9 DV refactor equivalence gate.
#
# Usage: tools/dv/run_refactor_equivalence.sh <baseline_dir> <out_dir> [rev] [map_key]
#
# Checks out <rev> (default HEAD) in a detached worktree so that uncommitted
# edits do not leak into the evidence, then runs:
#   Gate 1  structural: inventory check, V1.8 traceability audit, V1.9 testpoints
#   Gate 4/5 product: 78-case native regression + per-bin URG text comparison
#   Gate 3b  supplementary: product tests outside the base, on the same builds
#   Gate 6   approved V1.8 exclusions in strict URG mode, adjusted text equal
#   Gate 9  software: 108-case V1.9 driver regression + per-case comparison
#   Gate 11 RTL freeze: no change under rtl/, configs/ or filelists/ vs baseline rev
# <baseline_dir> must hold base/ and sw/ produced by the same runners at the
# baseline revision recorded in <baseline_dir>/REVISION.
set -euo pipefail

root=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
baseline=$(realpath "$1")
out=$(realpath -m "$2")
rev=${3:-HEAD}
map_key=${4:-v19_dv_refactor}
python=${PYTHON:-python3.12}

sha=$(git -C "$root" rev-parse "$rev")
base_sha=$(cat "$baseline/REVISION")
mkdir -p "$out"
wt="$root/runs/wt_equiv_${sha:0:7}"
if [ ! -d "$wt" ]; then
  git -C "$root" worktree add --detach "$wt" "$sha" >/dev/null
fi
echo "$sha" > "$out/REVISION"
status=0

echo "== Gate 11: RTL freeze against $base_sha"
if git -C "$root" diff --quiet "$base_sha" "$sha" -- rtl configs filelists; then
  echo "PASS rtl/ configs/ filelists/ unchanged" | tee "$out/gate11.txt"
else
  git -C "$root" diff --stat "$base_sha" "$sha" -- rtl configs filelists | tee "$out/gate11.txt"
  status=1
fi

echo "== Gate 1: structure"
(cd "$wt" && "$python" tools/dv/build_dv_inventory.py --check \
  && "$python" tools/hw/audit_v18_vplan_traceability.py --check --no-write \
  && "$python" tools/hw/check_v19_testpoints.py) > "$out/gate1.log" 2>&1 \
  && echo "PASS" || { echo "FAIL (see $out/gate1.log)"; status=1; }
git -C "$wt" checkout -- docs/verification/v18-audit/COMPLETENESS_AUDIT.json 2>/dev/null || true

echo "== Gate 4/5: product regression"
(cd "$wt" && "$python" verification/regression/run_v18_product_refresh.py "$out/base") \
  > "$out/base.console" 2>&1 || { echo "product regression FAIL"; status=1; }
(cd "$wt/verification/regression" && "$python" compare_product_runs.py \
  "$baseline/base" "$out/base" "$out/product_comparison.json" --map-key "$map_key") \
  && echo "PASS native URG text equal" || { echo "FAIL product comparison"; status=1; }

echo "== Gate 3b: supplementary product cases"
if [ -f "$wt/verification/regression/run_supplementary_cases.py" ]; then
  (cd "$wt/verification/regression" && "$python" run_supplementary_cases.py "$out/supplementary" \
    --build-root "$out/base" --urg "${VCS_HOME:+$VCS_HOME/bin/}urg") > "$out/supplementary.console" 2>&1 \
    && echo "PASS $(grep -c '^PASS' "$out/supplementary.console") cases" \
    || { echo "FAIL (see $out/supplementary.console)"; status=1; }
fi

echo "== Gate 6: approved exclusions in strict mode"
"$python" "$root/tools/dv/check_adjusted_coverage.py" "$baseline/base" "$out/base" "$out/gate6" \
  --urg "${VCS_HOME:+$VCS_HOME/bin/}urg" > "$out/gate6.console" 2>&1 \
  && echo "PASS strict URG, adjusted text equal in four scopes" \
  || { echo "FAIL (see $out/gate6.console)"; status=1; }

echo "== Gate 9: V1.9 software regression"
(cd "$wt" && "$python" verification/regression/run_v19_sw_driver.py "$out/sw") \
  > "$out/sw.console" 2>&1 || { echo "software regression FAIL"; status=1; }
"$python" "$root/tools/dv/compare_sw_runs.py" "$baseline/sw" "$out/sw" "$out/sw_comparison.json" \
  || status=1

echo "== Result: $([ $status -eq 0 ] && echo PASS || echo FAIL) for ${sha:0:7}"
exit $status
