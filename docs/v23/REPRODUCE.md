# Reproduce the V2.3 study

Run from the independent V2.3 worktree on frozen V2.2. Use Python
3.12.13 and NumPy 2.5.5 for the archived numerical comparison. Set
`archive`, `feedback` and `pair_audit` to the original local V2.0 research
tarball, Round 2 feedback ZIP and historical
`DSM_V20_STEP_Paired_Audit.csv` respectively. Use a fresh ignored output
directory for each run. Only selected historical members are extracted.
Spectral and stress outputs below stay within the V2.3 worktree.

```bash
export PYTHONDONTWRITEBYTECODE=1 OPENBLAS_NUM_THREADS=1
run="$PWD/runs/v23_replay_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$run"
sha256sum "$archive" > "$run/archive_sha256.txt"
python3 tools/v23/historical.py "$archive" "$run/archive/comm"
python3 tools/v23/campaign.py historical "$run/historical" \
  --captures "$run/archive/comm" --feedback "$feedback" --pair-audit "$pair_audit"
python3 tools/v23/campaign.py r0 "$run/r0" \
  --historical-settings "$run/historical/settings.json"
python3 tools/v23/summarize.py "$run"
python3 tools/v23/campaign.py train "$run/train" \
  --historical-settings "$run/historical/settings.json"
chmod a-w "$run/train/freeze.json"
sha256sum "$run/train/freeze.json" > "$run/train/freeze.sha256"
python3 tools/v23/campaign.py holdout "$run/holdout" \
  --historical-settings "$run/historical/settings.json" --freeze "$run/train/freeze.json"
python3 tools/v23/campaign.py stress "$run/stress_recheck/stress" \
  --historical-settings "$run/historical/settings.json" --freeze "$run/train/freeze.json"
sha256sum -c "$run/train/freeze.sha256"
```

Use a timing-capable Verilator 5.054 and GCC 14 or compatible C++20
compiler. The current lab build needs explicit C++20 and pthread flags.
The linked frontend simulation is G8 with STEP 7168; the four-STEP
simulation checks the independent A0 implementation against integer vectors.

```bash
mkdir -p "$run/verilator"
verilator --binary --timing -j 2 -CFLAGS -std=c++20 -LDFLAGS -pthread -Wno-fatal \
  -f filelists/ef1_fpga.f verification/v21/tb_frontend.sv --top-module tb_frontend \
  -GEF1_IMPL=1 --Mdir "$run/verilator/frontend"
verilator --binary --timing -j 2 -CFLAGS -std=c++20 -LDFLAGS -pthread -Wno-fatal \
  -f filelists/ef1_backend.f research/v2/round2/tests/tb_step.sv --top-module tb_step \
  --Mdir "$run/verilator/uniform"
front="$run/verilator/frontend/Vtb_frontend"
uniform="$run/verilator/uniform/Vtb_step"
python3 tools/v23/capture.py --frames "$run/r0/frames.csv" \
  --simulator "$front" --out "$run/r0_rtl"
python3 tools/v23/capture.py --frames "$run/holdout/frames.csv" \
  --freeze "$run/train/freeze.json" --simulator "$front" --out "$run/holdout_rtl"
python3 tools/v23/capture.py --frames "$run/stress_recheck/stress/frames.csv" \
  --freeze "$run/train/freeze.json" --simulator "$front" --uniform-sim "$uniform" \
  --out "$run/stress_recheck/rtl"
python3 tools/v23/replay_checks.py "$run" "$front" "$uniform" "$run/rtl_sentinels"
python3 tools/v23/replay_checks.py "$run" "$front" "$uniform" \
  "$run/holdout_uniform_rtl" --holdout-uniform
```

The captured D0 and D1 hashes use signed-16 little-endian sample-major
I/Q. Captured CSV hashes use the exact simulator file bytes. A comparison
fails on the first D1 component or D4 word/plane/bit discrepancy. The
retained D4 trace includes startup fill and covers all observable payload
words. As in the original capture, the final 32 pipeline inputs have no
observable D4 payload in the truncated trace and are outside the FFT
window. The existing long-frame bench leaves `core_enable` asserted
through capture exit and can report `tail_underflow=1` after accepting
all AXIS beats. Its count, prefix and window checks cover the retained
payload. The native XSim lane-stall check is separate.

The original training and holdout manifests share the same campaign
source hash. The later pressure-scenario index and A0 replay updates
have separate source hashes in the recheck manifest. Use the recorded
freeze hash when correlating either phase to the blind decision.

Generate separate vector sets from the unchanged project oracle. The
directed XSim runner accepts the two-frame stimulus. The native VCS/UVM
suite expects three frame starts, with the generator defaults at words
1, 15 and 36 and Q14 gains 16384, 14336 and 12288. Both suites use seed
230101, centered-cubic interpolation and first-order EF1 at STEP 7168.

```bash
python3.12 verification/uvm/refmodel/python/generate_thermo5_frontend_vectors.py \
  --output-dir "$run/xsim_vectors" --words 56 --seed 230101 \
  --interp-mode centered_cubic --tidsm-order 1 --step 7168 \
  --frame-start-words 1,29 --frame-gains 16384,16096

python3.12 verification/uvm/refmodel/python/generate_thermo5_frontend_vectors.py \
  --output-dir "$run/uvm_vectors" --words 56 --seed 230101 \
  --interp-mode centered_cubic --tidsm-order 1 --step 7168
VCS_HOME=/opt/Synopsys/vcs/V-2023.12-SP1 \
  make -C verification/uvm/sim thermo5-vcs-regression \
  PYTHON=python3.12 THERMO5_OUT="$run/uvm_vcs" THERMO5_VECTORS="$run/uvm_vectors" \
  THERMO5_TIDSM_ORDER=1 THERMO5_STEP=7168 THERMO5_CENTERED_CUBIC=1

export VCS_HOME=/opt/Synopsys/vcs/V-2023.12-SP1
for variant in A0 G8; do
  python3.12 tools/v21/run.py --phase uvm --variant "$variant" \
    --case R11 --case R12 --case R16 --out "$run/stop_drain_$variant"
done
```

Run the local XSim wrapper from PowerShell using Windows-visible paths.
It copies canonical sources into a unique Windows temporary directory,
uses the repository directed runner, and retains compile/elaboration/
simulation logs at the output path. Set `$vectors` to the generated
`xsim_vectors` directory. Pass `-StressPaReady` for a separate stall run.
On the current WSL host, invoking ordinary Windows PowerShell through
`/init` gave the native command access to the Vivado installation.

```powershell
.\tools\v23\run_xsim.ps1 -Vectors $vectors -Results $xsimOutput
.\tools\v23\run_xsim.ps1 -Vectors $vectors -Results $xsimStallOutput -StressPaReady
```

## Independent R1b offset screen

Use the original R1 evidence directory for the historical source scales
and D0 hash ledgers. R1b has separate preregistration, training and blind
phases. Registration binds the policy, prior artifacts and source files.
Training writes and seals `freeze.json` before evaluation of the blind
seeds. The blind command verifies the registered and frozen digests and
the training outputs. The original R1 outcomes do not enter the ranking.

```bash
export PYTHONDONTWRITEBYTECODE=1 OPENBLAS_NUM_THREADS=1
prior="$PWD/runs/v23_capture_20270101"
run=$(mktemp -d "$PWD/runs/v23_r1b_replay_XXXXXXXX")
python3.12 tools/v23/r1b.py register "$run" "$prior" &&
python3.12 tools/v23/r1b.py train "$run" "$prior" &&
python3.12 tools/v23/r1b.py blind "$run" "$prior"
```

Repeat all three phases in a fresh run directory to compare
`registration.json`, `train/{frames.csv,gain_search.csv,measurements.csv,freeze.json}`
and every file under `blind/` byte-for-byte. The frame ledgers and
`blind/pairs.csv` preserve power-match misses and the full per-frame
deltas. The preregistration records the fixed gain bounds and the complete
offset grid. `blind/sensitivity.csv` reports matched-pair statistics for
unfiltered near, far and total OOB power and all five hypothetical FIRs.
