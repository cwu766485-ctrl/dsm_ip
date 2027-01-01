# V2.3 spectrum-aware STEP research

**Decision: retain STEP 7168.** Neither offset topology met the frozen
blind gate across both high-amplitude groups. Uniform STEP 5120 at 100 MHz
passed the digital gate with a hypothetical filter. The real RF mask,
measured filter S-parameters and PA characterization are unavailable.
R2 candidate RTL, DC, PrimeTime, Formality and mapped activity were not
triggered.

The independent branch `dsm_v2.3_spectrum_aware_step` starts at frozen V2.2
`f1960da1c1132212966ae399cc419c25e4cad1d2`. The product G8 STEP 7168 guard,
A0 and DPD idle-hold defaults were preserved. The planning source is
`DSM_V2x_Roadmap_CN.pdf`, pages 4–6 and 13. The companion
`DSM_V2.3_R0_Codex.md` and `DSM_STEP_Lab.html` were not located.
V2.1 physical and equivalence open items and V2.2 measured RF remain
outside this experimental result.

## R0 historical replay and attribution

The local V2.0 archive supplied 256 original VCS D0/D1/D4 captures for
128 baseline/candidate-gain pairs. Its SHA-256 was
`51ee08dffd8eb9783cd71a7fe3252104889cf5b16eece7cfbffe0b490c4f536f`.
Only 1,024 selected D0, D1, D4 and metadata members were extracted.
The captured 7168 D4 words matched the serial integer EF1 oracle across
77,070,336 bits. The vectorized front-end model matched every captured
D1 I/Q value. Paired D0 bytes, measured quantities and historical
normalization also agreed with the Round 2 ZIP and historical paired CSV.
Alternative STEP spectra were computed from actual D1. The candidate-gain
D4 in that archive is an actual STEP 7168 trace.

D0 is the quantized AXIS input. Frame gain precedes centered-cubic x2,
identity DPD and a second centered-cubic x2. D1 is the accepted, unbiased
signed-16 I/Q after x4. D4 is four equal-weight bipolar EF1 planes.
The capture checks accepted IDs, 32 words of `0x6666666666666666` startup
fill and D1/D4 cycle continuity over the analysis interval. Each original
frame has 9,408 D0 positions and starts after reset. The 448-position guard
and 448-position cyclic prefix precede the 8,192-position OFDM window.
The integer EF1 retains state through the guard and prefix. The phases
are +I, −Q, −I, +Q at modeled Fs = 14 GS/s, and the rectangular FFT uses
65,536 points.

Occupied power uses positive RF-bin amplitudes on active subcarriers
and excludes the empty center bin. The near band lies beyond the
highest occupied bin offset `d` through `3d` on either side. Far is the rest
of the real one-sided out-of-band spectrum. Integrated powers weight DC
and Nyquist once and other bins twice. Historical squared-amplitude
normalization is retained separately. The D0 error includes the front-end.
The D1 error isolates the DSM. Both have raw and single-complex-coefficient
fit values in the frame ledger.

The clipping term is the average saturated branch input minus D1. The
quantization term is bipolar D4 minus each phase-aligned, normalized
saturated branch input. The band ledger retains their cross term.
The branch ledger retains six complex pair integrals and checks that
four auto powers plus twice the real cross powers, divided by 16, recover
the combined spectrum in every bin. The maximum historical combined
spectrum closure error was `1.39e-17`. The maximum Parseval discrepancy
was `5.55e-17`. Neither D1 nor the available D4 prefix had a failing sample.

### First reproduction point

20 MHz, RMS 6500, seed 2000. The 7168 common linear interval is
[−11264, 11263]. The 5120 interval is [−17408, 17407].

| STEP / gain Q14 | Full-frame branch clip events | Main change | Worst-side ACLR change | Weighted OOB change |
| --- | ---: | ---: | ---: | ---: |
| 7168 / 16384 | 5087 | baseline | baseline | baseline |
| 5120 / 16384 | 667 | +0.14224 dB | +13.95975 dB | +16.43% |
| 5120 / 16096 | 598 | −0.00992 dB | +15.33997 dB | +16.11% |

At unity gain, I/Q entire-frame clip rates fell from 6.68%/6.84%
to 0.48%/1.29%. Longest clipping runs went from 386/380 to 180/201
accepted D1 positions. Mean-branch clipping RMS fell from 184.35/293.64
to 24.63/53.87 LSB. At matched gain the main-band clipping error power
fell from `3.60e-5` to `3.13e-7`. Near-band total power fell from
`1.40e-5` to `4.22e-7`. Far-band quantization power rose from
0.18190 to 0.21123. Far-band summed branch auto power rose from
2.89789 to 3.36026 and the cross contribution rose from 0.01253 to
0.01941 before division by 16. Reduced clipping explains the near
improvement. Increased far quantization explains the total OOB rise.

### Independent R0 evaluation

| BW MHz / RMS | Historical matched | Historical near / total OOB median | New R0 matched | New R0 near / total OOB median |
| --- | ---: | ---: | ---: | ---: |
| 20 / 2800 | — | — | 16/16 | +42.45% / +15.48% |
| 100 / 2800 | — | — | 16/16 | +29.94% / +15.32% |
| 20 / 4500 | 30/32 | −91.14% / +15.79% | 15/16 | −88.96% / +16.04% |
| 100 / 4500 | 32/32 | −14.80% / +9.95% | 16/16 | −15.59% / +9.92% |
| 20 / 6500 | 30/32 | −98.50% / +15.75% | 16/16 | −96.46% / +15.66% |
| 100 / 6500 | 32/32 | −65.39% / +15.99% | 16/16 | −64.40% / +16.01% |

Historical misses were 20 MHz seeds 2013/2018 at RMS 4500 and seeds
2010/2025 at RMS 6500. The new miss was 20 MHz, RMS 4500, seed 31002.
The two RMS 2800 counterexamples use STEP 5120 at unity gain. Across
124 historical matches, near power decreased in 123 and total OOB
increased in all 124. With 40 dB hypothetical far attenuation, the tally
was 62/62 high-amplitude and 9/62 middle-amplitude historical wins.
The worst required attenuation for new high-amplitude R0 frames was
34.43 dB at 20 MHz and 32.80 dB at 100 MHz. A historical 100 MHz
middle-amplitude frame had a near-band increase, precluding a sustained
win at high far attenuation.

The sensitivity sweep uses 20–65 dB ideal far attenuation and five
finite impulse responses. The latter use 40 dB power stopband rejection,
a 16,385-tap Hann-truncated impulse, 0.6d transition, pass edges at
2d/3d/4d and carrier shifts of −0.1d/0/+0.1d. These spectra use
linear weighting of a periodic analysis window. PA nonlinearity,
physical carrier power, measured ripple and mask compliance are
unqualified.

## R1 frozen controls and blind outcome

Each 20/100 MHz and RMS 2800/4500/6500 group used 16 new training seeds
(32000–32015) and 64 separate holdout seeds (42000–42063). R0 used
31000–31015 independently. D0 SHA-256 disjointness was checked across
the OFDM splits and historical captures. Historical source scale defines
the group amplitude calibration. Holdout used fixed gains and presets.
The frozen file contains candidate parameters, training scores, selected
comparators and the primary FIR assumption. Its SHA-256 is
`93aabfa7b44836955244fe37e188b809b0405aa332f92cb8d9102176e1c68203`.

Controls include 7168/unity, 7168 at candidate gains, strong gain
backoff, uniform 4096/5120/6144/7168 and nonuniform `(A,B)` equal to
(15360,4096), (15360,5120), (15360,7168) and (17408,6144). The
`A=15360` points include a common gain from the 5120 training choice.
Unity and individually trained gains are also retained. Training requires
16/16 power matches, a nonincreasing raw error median, and a
nonincreasing assumed-filter OOB median. Worst-side ACLR P10 ranks the
eligible settings. The holdout gate requires at least 61/64 matches
within ±0.05 dB occupied power, at least +1 dB paired ACLR P10,
nonincreasing median raw error and a nonpositive upper 95% bootstrap
limit on the median paired filtered OOB difference. The paired CSV
retains all 64 frames, including the misses.

| High-amplitude blind comparison | Power matches | ACLR P10 | Median raw error change | Filtered OOB 95% upper bound | Disposition |
| --- | ---: | ---: | ---: | ---: | --- |
| 20 MHz uniform 4096 training choice vs 7168 | 56/64 | +14.674 dB | −1.136 percentage points | −9.42e−6 | Power match failed |
| 20 MHz (15360,7168) vs uniform 4096 | 64/64 | −9.808 dB | +0.102 percentage points | −2.05e−6 | ACLR and raw error failed |
| 100 MHz uniform 5120 vs 7168 | 64/64 | +4.266 dB | −1.147 percentage points | −1.52e−5 | Hypothetical filter only |
| 100 MHz (15360,7168) vs uniform 5120 | 64/64 | −0.139 dB | +0.023 percentage points | −4.10e−7 | ACLR and raw error failed |

The selected A/B lowers the hypothetical filtered OOB median in both high
groups, but loses the ACLR and raw-error comparisons. The 20 MHz A/B
matches 58/64 frames against the original 7168 unity control, versus
64/64 against the uniform training choice. The worst ACLR losses versus
the uniform comparators occur at seeds 42059 (20 MHz) and 42008 (100 MHz).
At 100 MHz the selected uniform STEP 5120 uses Q14 gain 16068. It gives
−65.32% median near power and +16.24% median unfiltered OOB, with
−32.60% under the assumed FIR. These figures cannot establish a PA or
filter specification. No lower-amplitude group has an eligible A/B
candidate. At 20 MHz and RMS 2800, the top unqualified A/B gives
−1.467 dB ACLR P10 and higher assumed filtered OOB at 64/64 matches.

Stress uses seed 51000 for mute, 51001 for two-tone, 51002 for high PAPR
and 51003 for exact boundary and rail values. Eight indexed scenarios
cover both high-amplitude bandwidths and contain six unique D0 hashes
because mute and boundary waveforms are shared. Reported ratios for mute
are undefined and numerical floor sentinels in the CSV have no signal
interpretation. The 20 MHz uniform 4096 model emits normalized mute
OOB power 0.125 versus 0.03125 for the baseline. The 20 MHz two-tone A/B
raises ACLR from 46.11 to 62.61 dB, increases raw D0 error from 0.717%
to 2.080% and misses power match. The 20 MHz high-PAPR D0 input clips
1.26% before D1. The 20 MHz boundary A/B cuts branch clip events from
63,372 to 40,338 while raw D0 error increases from 39.70% to 51.57%.
The stress cases do not influence ranking or the blind gate.

## Evidence and reproducibility

The local evidence root is `runs/v23_capture_20270101/`. Raw traces,
logs and tool builds remain in that ignored directory.

| Evidence | Path under the evidence root |
| --- | --- |
| Historical clip, quantization, six cross spectra, closure and validated captures | `historical/{clip,components,cross_pairs,closure,captures}.csv` |
| Historical sentinels and both normalizations | `historical/sentinel_*.npz`, `historical/pairs.csv` |
| R0 frame-level results and filter robustness | `r0/{measurements,components,cross_pairs,closure,clips}.csv`, `groups.csv`, `assumed_filters.csv` |
| Training settings, exact hash and per-phase source provenance | `train/freeze.json`, `train/freeze.sha256`, each split's `frames.csv` and `manifest.json` |
| Blind gates and all paired records | `holdout/{gate,gate_pairs,measurements}.csv` |
| Pressure cases and direct RTL correlation | `stress_recheck/stress/measurements.csv`, `stress_recheck/rtl/capture_index.csv` |
| Native XSim without and with PA-ready backpressure | `xsim_no_links/xsim_local_native_logs/console_xsim.log`, `xsim_tracked/console_xsim.log` |
| Fresh G8 and uniform A0 behavioral RTL | `r0_rtl/capture_index.csv`, `holdout_rtl/capture_index.csv`, `rtl_sentinels/results.csv`, `holdout_uniform_rtl/results.csv` |
| Historical native VCS and UVM license failures | `comm/build.escalated.console`, `uvm_vcs.console` |

The original A0 XSim 2026.1 directed test passed with 32 accepted AXIS
beats and 56 compared outputs each, with zero or 16 PA-ready stalls.
The initial VCS compile attempts failed during license checkout.
Verilator 5.054 two-state behavioral captures verified G8
STEP 7168 on 160 R0 configurations and 768 frozen blind configurations,
including the gains used for both sides of the blind decisions. Their
D1 data and 48,168,960 R0 / 231,211,008 blind D4 bits matched the
integer oracle. The eight indexed pressure cases passed 20 G8
configurations and the A0 four-STEP comparison. The separate A0
four-STEP bench exercised uniform 7168/6144/5120/4096 on 12
sentinel captures and all 64 blind 100 MHz/RMS 6500 frames at the
chosen Q14 gain. The blind check reconstructs D1 from the frozen inputs
and verifies its SHA-256 against fresh G8 captures before the A0 replay.
Across the four STEP settings, 77,070,336 A0 bits matched. Nonuniform
A/B has integer-model and scalar-recurrence evidence. The Linux
workspace had 590 GiB free and F: had 54 GiB free at preflight.
The local V2.3 evidence occupies about 681 MiB. Candidate hardware
and real RF qualification remain open.

All 948 fresh G8 long-frame capture logs report `tail_underflow=1`.
The existing harness keeps `core_enable` asserted after the final AXIS
beat and treats an underflow before all source beats are accepted as
fatal. The reported tail condition occurred after source acceptance
and before capture exit. The D1/D4 count, startup prefix and FFT-window
checks still passed. This qualifies continuous payload capture only.
Clean stop and drain are outside its scope, and the XSim PA-ready
stall results are separate directed evidence.

The training and holdout manifests record the same `campaign.py` hash.
The post-freeze pressure-scenario indexing correction and A0 replay
extension have their own source hashes in the recheck evidence. The
local freeze checksum was verified against the unchanged holdout and
stress-recheck controls hashes.

### Native front-end verification supplement

Native VCS V-2023.12-SP1 passed all seven centered-cubic EF1 cases at
STEP 7168 with the default three-frame UVM stimulus. The bit-true case
checked 32 accepted AXIS beats and all 56 output words on four planes.
The FIFO-empty case checked seven words before the expected sticky
underflow. The suite also passed bubble/backpressure, FIFO boundary,
reset, reset sweep and illegal-frame recovery. Each test reported zero
UVM errors and fatals. The licensed attempt with the original two-frame
XSim vectors reached the UVM frame-count check and failed that test
contract. Each simulator now uses its matching vectors.

The native VCS lifecycle runs passed on A0 and G8 for R11
stop/restart, R12 graceful stop, and R16 graceful stop with an identity
commit. All 24 common A0/G8 trace files matched byte-for-byte, with
identical vectors for each paired case. These explicit lifecycle tests
supplement the original continuous RTL capture.

The new native XSim 2026.1 runs each passed 32 accepted AXIS beats and
56 compared output words, with zero stalls in the baseline and 16 in
the backpressure run. The benches use the original two-frame directed
stimulus. `make v15-infrastructure` passed all 50 tests.

| Supplemental evidence | Local worktree path |
| --- | --- |
| VCS commands, exact working-tree inputs and pass log index | `runs/v23_native_dv_KHCoK2aR/verification_summary.json` and `source_manifest.json` in the same directory |
| UVM two-frame contract failure | `runs/v23_native_dv_KHCoK2aR/default_escalated.log` |
| A0/G8 lifecycle trace matches | `runs/v23_native_dv_KHCoK2aR/a0_g8_stop_drain_matches.json` |
| XSim baseline and PA-ready stall logs with input hashes | `runs/v23_xsim_supplement_JvjfsKPA/` |

## R1b independent high-amplitude convergence screen

The nonuniform offsets did not advance. The frozen uniform controls
passed the digital gates against STEP 7168 at 20 and 100 MHz under the
hypothetical filter. STEP 7168 remains the product setting. Measured RF
mask and chain-transfer data are still required for an implementation
decision.

The preregistered search covered 20 and 100 MHz at RMS 6500 using
historical source scales. Each group used training seeds 62000–62031 and
blind seeds 72000–72063. All 64 training and 128 blind D0 hashes were
distinct from one another and the 710 distinct hashes in the historical
captures and original V2.3 split ledgers. The candidate offset grid
crossed A in {12288, 13824, 15360} with B in {4096, 5120, 6144, 7168}.
The uniform pairs (12288, 4096) and (15360, 5120) were evaluated only as
uniform controls. The uniform set covered STEP 4096, 4608, 5120 and 6144.
STEP 7168 supplied the unity baseline and a separately tuned non-unity
gain-only control.

The training search maximized the count of ±0.05 dB matches, then
minimized P95 absolute occupied-power deviation among the tested Q14
gains. Eligibility required 32/32 matches and nonincreasing paired
medians for raw D0 error and OOB through the primary FIR. The A/B
ranking used both the unity baseline and the frozen best eligible
uniform control. The best scored A/B served as a diagnostic when
training found no eligible candidate. The blind gate required at least
61/64 power matches, at least +1 dB paired ACLR P10, a nonpositive matched
median raw D0 error delta, and a nonpositive upper 97.5th percentile
from 2,000 bootstrap resamples of the matched median primary-filter OOB
delta. A/B would have needed to pass against both comparators in both
groups.

| Bandwidth | Frozen comparison | Candidate Q14 gain | Blind power matches | ACLR P10 change (dB) | Median raw D0 error change (pp) | Primary OOB upper bound | Disposition |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| 20 MHz | A/B (13824,7168) vs STEP 6144 | 16062 | 64/64 | +5.746 | −0.298 | −1.41e−6 | Diagnostic, 31/32 in training |
| 20 MHz | A/B (13824,7168) vs STEP 7168 unity | 16062 | 57/64 | +11.016 | −1.192 | −1.03e−5 | Diagnostic, failed blind power matching |
| 20 MHz | STEP 6144 vs STEP 7168 unity | 16154 | 64/64 | +3.769 | −0.932 | −8.56e−6 | Conditional model pass |
| 100 MHz | A/B (13824,6144) vs STEP 4608 | 16067 | 64/64 | −0.104 | −0.001 | −4.91e−7 | Failed ACLR gate |
| 100 MHz | A/B (13824,6144) vs STEP 7168 unity | 16067 | 64/64 | +4.476 | −1.219 | −1.60e−5 | Conditional model pass against unity |
| 100 MHz | STEP 4608 vs STEP 7168 unity | 16067 | 64/64 | +4.360 | −1.226 | −1.52e−5 | Conditional model pass |

The gain-only control chose Q14 16383 in both groups and was ineligible
because its paired median raw D0 error increased in training. The two
uniform controls reduced median unfiltered near power by 70.76% at
20 MHz and 67.85% at 100 MHz. Median unfiltered total OOB rose by
9.15% and 18.81%, respectively. Across all five assumed FIRs, median
filtered OOB fell by 25.77–28.03% at 20 MHz and 30.74–32.91% at 100 MHz.
Against the uniform controls, the 20 MHz diagnostic A/B increased
unfiltered total OOB by 7.15%, while the 100 MHz A/B reduced it by 0.84%
and missed the ACLR threshold. The sensitivity ledger retains all five
FIR results, unfiltered near, far and total OOB, and absolute bootstrap
bounds for each comparator.

The evidence is in `runs/v23_r1b_y5ceBlHZ/`. The canonical `campaign/`
and independent `replay/` produced 12 byte-identical artifacts.
`reproduction_checks.json` records the sealed registration and freeze,
30 gain configurations and 512 independently checked blind pairs.
`campaign/blind/pairs.csv` retains every power-match miss.
The invalid-freeze test stopped before blind frame generation.
`make v15-infrastructure` passed all 50 checks. This sweep used the
existing bit-true model with no new candidate RTL or RF measurements.

See [reproduction commands](REPRODUCE.md).
