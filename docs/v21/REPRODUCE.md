# DSM V2.1 native integration reproduction

Run in the integration worktree with the local Synopsys login environment. The original research and release worktrees must remain available and read-only for input copying. The source baseline is `e470bad01000c4dbb4340f4fbad98820c42a692e`; apply the feedback patch and copy every listed new source file. The product uses the native EF1 filelists, not generated replacement wrappers.

```bash
cd /home/ray/workspace/dsm_ip_v21_integration
export PYTHONDONTWRITEBYTECODE=1
export VC_STATIC_HOME=/opt/Synopsys/vc_formal/V-2023.12-SP2
SRC=/home/ray/workspace/dsm_ip_v2_research
RUN=$(mktemp -d "$PWD/runs/dsm_v21.integration.XXXXXXXX")
python3.12 tools/v21/run.py --phase preflight --out "$RUN" --source-root "$SRC" --fresh
python3.12 tools/v21/run.py --phase baseline --out "$RUN" --fresh
python3.12 tools/v21/run.py --phase model --out "$RUN" --fresh
python3.12 tools/v21/run.py --phase miter --out "$RUN" --fresh
python3.12 tools/v21/run.py --phase smoke --variant G8 --case R01 --out "$RUN" --fresh
```

The full native 16-case UVM and long-frame campaigns use `--phase uvm`, `--phase comm`, and `--phase rf` for each of A0/G8/K4/P2. The original 16-frame input files and additional high-PAPR input are copied into the phase0 input directory. The current first experiment was run under `runs/v21_integration`. Its frozen and native UVM attempts, direct miter, mutation results, SEC transcripts, raw waveform traces and EDA command-log manifests retain their original paths. Use a fresh output directory for a rerun, and keep prior failures available. Same-run reuse through run.py requires the stored content key and output artifact checksums.

```bash
python3.12 tools/v21/run.py --phase synth --variant G8 --scope four --out "$RUN" --fresh
python3.12 tools/v21/run.py --phase sta --variant G8 --scope four --out "$RUN" --fresh
python3.12 tools/v21/run.py --phase lec --variant G8 --scope four --out "$RUN" --fresh
python3.12 tools/v21/run.py --phase gls --variant G8 --scope four --out "$RUN" --fresh
python3.12 tools/v21/run.py --phase power --variant G8 --scope four --out "$RUN" --fresh
python3.12 tools/v21/run.py --phase pack --out "$RUN"
```

Use `--variant A0` to build the original implementation; the default is also A0. P2 requires a research build, as selected by the native runners. Do not run physical commands until matching physical technology, legal library and RC inputs have been confirmed. Check raw completion markers, meaningful output counts and actual timing violation reports before calling any phase passed.

## Isolated source reconstruction

The workspace parent is itself a separate Git repository. For an archive-based reconstruction, set `GIT_CEILING_DIRECTORIES` to the parent directory of the new temporary source tree so `git apply` operates on the correct tree. The archive materializes PowerShell files with CRLF, and the patch uses normalized text. Use `git apply --check --ignore-space-change changes/tracked.patch` followed by `git apply --ignore-space-change changes/tracked.patch`. Restore the CRLF representation for paths whose `.gitattributes` declare CRLF and verify each reconstructed source digest. Copy `changes/new/` into the reconstructed root. The initial isolated retry skipped the patch due to discovery of the unrelated parent Git repository, and the second patch check exposed CRLF context differences. Both failed attempts are recorded in the rollback evidence; the corrected reconstruction checked the product RTL and filelist file hashes byte for byte.

## Full campaign and focused evidence

```bash
python3.12 tools/v21/run.py --phase all --out "$RUN" --source-root "$SRC" --resume
python3.12 tools/v21/run.py --phase sta_project --variant G8 --scope four --out "$RUN" --resume
python3.12 tools/v21/run.py --phase audit --out "$RUN" --fresh
python3.12 tools/v21/run.py --phase coverage --out "$RUN" --fresh
python3.12 tools/v21/run.py --phase feedback --variant G8 --out "$RUN" --fresh
python3.12 asic/v21/power_sensitivity.py "$RUN" G8
python3.12 asic/v21/power.py "$RUN" four G8 --timed-sensitivity
python3.12 tools/v21/sdf_export.py "$RUN" G8
python3.12 asic/v21/power.py "$RUN" top G8 --timed-sensitivity
python3.12 tools/v21/structural.py "$RUN"
python3.12 tools/v21/run.py --phase physical --variant G8 --scope top --out "$RUN" --fresh
python3.12 tools/v21/run.py --phase pack --out "$RUN"
python3.12 tools/v21/rebuild_verify.py "$RUN/handoff/DSM_V21_Integration_Feedback.zip"
```

The five PVT project analysis profiles and the DC optimization guardband profile are evaluated independently against the same mapped netlist. The physical flow uses all five local NDM PVT views with typical extracted RC, a diagnostic configuration pending signoff RC-corner mapping. It applies the same physical rule budget to each candidate. The physical timing output retains the DC fanout requirement for PrimeTime because ICC2 does not implement `set_max_fanout`.

For an already exported routed design, the original project analysis can also be run independently using `python3.12 tools/v21/postroute_project.py "$RUN/physical/four/G8/U"` (or the corresponding top/mode directory). The script verifies the resolved guard-value anchors, preserves the routed I/O and propagated clock settings, and reads the same five actual extracted SPEFs. The strict optimizer profile remains in `postroute_pt`. Post-route activity uses the exported TT SDF max field and TT extracted SPEF; timing checks are disabled in the activity-only VCS run, and each captured business output must still pass the gate scoreboard.

When a host interruption leaves a verified `floorplan`, `placed` or `cts` checkpoint, archive the complete existing attempt, copy it to the canonical mode directory, and prepare the checked continuation with `python3.12 tools/v21/physical_resume.py "$RUN/physical/top/G8/U" "$RUN/failed_attempts/host_restart_20261221/top_G8_U/U" cts` (or `placed` for the P2 four checkpoint). The helper checks the archived database and transcript hashes, preserves the stale master lock outside the copied database, and the normal physical runner continues from the saved block. Keep the original transcript and separate actual continuation transcript. This continuation was exercised after the actual 2026-12-21 host restart and for the resource-interrupted A0 floorplan on 2026-12-22. No fresh synthesis or pre-layout result is substituted for a physical checkpoint.

After the second host interruption, the A0 F continuation uses `--checkpointed` on the prepare command to save the native `place_initial`, `place_drc`, `place_opto`, `place_final`, `cts_build`, `cts_route` and `signal_route` stages, preserving all five place and all three clock stages in the original order with the same mapped design, constraints, technology and core dimensions. The per-command boundary is an explicit recovery configuration. If interrupted, archive the complete attempt and prepare a fresh copy from the latest actually marked saved checkpoint, for example `place_initial`. Never promote partial coarse placement to a completed legal placement. The native ICC2 documentation confirms the `-from/-to` stage selectors.

The A0 F and U baseline inputs coincide: the same mapped area determines the same core outline, and A0 has the same unconstrained initial pin placement rule in both modes. Once F has an actual completed and checksum-verified physical run, U references that identical baseline through `same_run_alias.json`. The physical summary counts the independent run once and identifies both matrix points. Other variants use independent F/U runs with the corresponding different floorplan inputs. Explicitly requesting U alone before a completed F runs the actual U flow.

The `--timed-sensitivity` power option requires the corresponding primary five-scene result and TT SDF. It independently simulates the high-PAPR scene with typical annotated delay and writes to `power_timed_sensitivity/`, preserving the primary zero-delay results. The existing top PT flow exports slow/fast SDF for GLS, so `sdf_export.py` separately emits TT SDF against the same mapped netlist, SDC and library, checks the prior TT setup/hold summary for exact agreement and records the SDF checksum. Compare the vector/netlist hashes, payload count and exact duration before interpreting the power difference. Run these commands in the Synopsys login shell so the Verdi FSDB converter and PrimeTime are on the executable search path. The initial A0 top activity attempt from a non-login shell failed at conversion and its waveform was retained; the login-shell retry succeeded for all five scenes.

For the optional paired scan experiment after the current top-level pre-DFT mappings have completed:

```bash
python3.12 tools/v21/dft.py "$RUN" A0
python3.12 tools/v21/dft.py "$RUN" G8
```

These runs use the existing EF1 48-chain configuration and current mapped DDC, with a run-local top-name substitution in the existing DFT launcher. They preserve the released scan flow and its frozen inputs. Scan-chain audit and functional gate-to-gate LEC are separate from the pre-DFT PPA results.

After all selected tools stop and the evidence files are stable, `V21_REPORT_HARDLINK_STABLE=1 python3.12 tools/v21/run.py --phase pack --out "$RUN"` optionally shares local raw-report and vector data blocks in the extracted handoff directory on the same filesystem to avoid an additional multi-GiB copy. The ZIP still contains independent, verified file contents and the source patch is copied independently. Use the normal copy mode if the raw evidence will be edited in place or resides on another filesystem. The option does not remove previous artifacts.
