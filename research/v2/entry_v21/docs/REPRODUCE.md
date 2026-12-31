# V2.1 architecture-entry reproducibility

Run from the existing `dsm_v2.0_research` worktree. Source packaging and evidence paths are local. Keep the frozen product checkout and Round 2 run in place.

```bash
cd /home/ray/workspace/dsm_ip_v2_research
bash -ilc 'bash research/v2/entry_v21/run_entry.sh'
```

Each run uses a new `runs/dsm_v21_entry/entry.XXXXXXXX` directory. Run selected steps from a Synopsys-configured login shell after setting `RUN` to a new run path and running `prepare.py` and `generate.py`.

```bash
S=research/v2/entry_v21/scripts
python3 "$S/uvm.py" "$RUN" A0      # repeat G8 and K4
python3 "$S/align.py" "$RUN"
python3 "$S/case_audit.py" "$RUN"
bash "$S/sim_rf.sh" "$RUN" A0   # repeat G8 and K4
python3 "$S/comm.py" "$RUN" A0   # repeat G8 and K4, A0 first
bash "$S/standalone.sh" "$RUN"
python3 "$S/step_audit.py" "$RUN"
bash "$S/synth.sh" "$RUN" single G4  # single: A0 G8 K4 G4 K8
bash "$S/synth.sh" "$RUN" four A0    # four/top: A0 G8 K4
bash "$S/synth.sh" "$RUN" top A0
bash "$S/pt.sh" "$RUN" four A0       # single/four/top; five corners
bash "$S/activity.sh" "$RUN" A0      # repeat G8/K4
bash "$S/fm_four.sh" "$RUN" A0       # repeat G8/K4; four-branch RTL-to-own-netlist LEC
bash "$S/power_four.sh" "$RUN" A0    # repeat G8/K4
bash "$S/power_top.sh" "$RUN" A0     # repeat G8/K4
python3 "$S/handoff.py" "$RUN" --summary-only
python3 "$S/handoff.py" "$RUN"       # only after all independent jobs finish
```

For formal component proofs set `VC_STATIC_HOME=/opt/Synopsys/vc_formal/V-2023.12-SP2`, `V21_ROOT` to the worktree, and `V21_FORMAL_OUT` to a fresh directory. From the directory run `vc_static_shell -f "$V21_ROOT/research/v2/entry_v21/scripts/formal.tcl"`. Repeat using `formal_group32.tcl` in a separate directory for full G8 lane-prefix composition and reset/restart/stall abstract tag proofs. Formality RTL-to-own-netlist verification runs inside `power_top.sh` and produces its own status before name mapping. Four-branch gate simulation validates the fresh mapped netlist with real D1/D4 vectors using the existing TSMC28 cell model and zero propagation-delay simulation.

The actual current run used concurrent fresh DC jobs, with A0/G8/K4 ASIC-top DC launched independently from the sequential four and single queues. The current run also started the G8 mapped top activity capture in parallel with its independent Formality job; same-run gate activity is reused only after validating the new netlist, vector, SAIF and log SHA256 set under a per-case lock. Separate follow-up jobs waited for the corresponding `exit.txt` and explicit completion marker, and ran PrimeTime or activity power. The G8/K4 four-branch runs also attempt a TT pre-layout SDF high-PAPR activity measurement separately when SDF is available. The first G8 gate-test compile rejected a dynamic SDF filename; its original compile report is retained in `failed_attempts`, and the retry uses a generated statically named annotation bench. Each filelist, build command, input SHA, result, report path, and tool log is recorded in the run or indexed by the handoff. Stage outputs are never loaded from Round 2 synthesis caches. Round 2 traces supply the fixed-gain comparison inputs to the STEP audit and real high-PAPR stimulus. The UVM vector generator reruns for each case.

Input source: user supplied chapter 3 screenshots and `docs/DSM_V20_STEP_Paired_Audit.csv` in the neighboring release checkout. The exact named Markdown was unavailable. The CSV was copied read-only into backup before use. PDK DB and Verilog models must be installed locally; no library, product RTL copy, gate netlist, or waveform is included in the feedback ZIP.

## Gate-only fanout ECO follow-up

The initial A0 four-branch and K4 ASIC top mappings were retained. Their actual 2 reset-net and 43 DPD output-net fanout violations were targeted in separate `A0_eco` and `K4_eco` directories. The exact driver/load sets and source/edited netlist digests are recorded in `eco_manifest.json`. This is a gate-netlist buffer ECO, without product RTL edits. The updated maps are read back into DC, independently checked by five-corner PT, verified against their own RTL references in Formality, and re-simulated with the same real load windows.

```bash
bash "$S/a0_fanout_eco.sh" "$RUN"
bash "$S/pt.sh" "$RUN" four A0_eco
bash "$S/fm_four_eco.sh" "$RUN" A0_eco
bash "$S/power_four.sh" "$RUN" A0_eco
bash "$S/fanout_eco.sh" "$RUN" top K4
# Use the existing K4 RTL-reference ASIC filelist for K4_eco.
bash "$S/pt.sh" "$RUN" top K4_eco
bash "$S/power_top.sh" "$RUN" K4_eco
```

The same-run G8 top gate activity ended with a shell marker-write error when the running runner was edited. All five independently generated simulations, SAIF durations, and input/netlist hashes were verified; only the redundant retry compile process was stopped, and its artifacts were retained in `failed_attempts/`. The valid fresh gate SAIF was processed by `power_top_existing.sh`, without rerunning the successful simulations.
