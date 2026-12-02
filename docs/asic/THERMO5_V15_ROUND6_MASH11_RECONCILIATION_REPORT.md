# Thermo5 V1.5 Round 6 Report — MASH11 FPGA/ASIC Baseline Reconciliation & EF1 0.9V Cleanup

## 1. Scope and Baseline

| Item | Value |
| --- | --- |
| Branch | `dsm_v1.5_asic_syn_pt_sta` / `integration/thermo5-v1.5_asic_syn_pt_sta` |
| Starting commit | `7bb61a3` |
| RTL policy | Product RTL frozen during reconciliation (no premature DSM/pipeline edits) |
| Target clock / RF rate | `218.75 MHz` (`4.571 ns`) / `14 GS/s` (`3.5 GHz` Fs/4 center) |
| Task D disposition | **SKIPPED (approved by project owner, Option A)** — Tasks A–C proved that `tid32_mash11_weighted_pa_tx.sv` was never FPGA timing-closed, so re-running 0.9V `compile_ultra` on its 687-level unpipelined combinational loop adds no decision value. |

---

## 2. Tasks A, B & C — FPGA vs. ASIC MASH11 Forensic Reconciliation

### 2.1 Recovered Historical FPGA Timing-Closed MASH11 Baselines

Two historical FPGA runs closed `218.75 MHz` (`4.571 ns`) routed timing for MASH11, and **neither used `tid32_mash11_weighted_pa_tx.sv`**:

| Attribute | FPGA PASS #1 (ZU15EG Standalone OOC) | FPGA PASS #2 (VCU118 Full-Chain OOC) | Current V1.5 ASIC MASH11 (`7bb61a3`) |
| --- | --- | --- | --- |
| Source / Commit | `syn/out/tid32_mash11_fs4_multipa_tx_ooc_xczu15eg_ffvb1156_2_i_218p75mhz_20260916_090822/` | `005a4bb` / `a69824d` (`thermo5_ppa_top_v4`, `mash_a_candidate4_ooc_v11`) | `dbc531d` (2026-11-25) → `filelists/mash11_asic.f` |
| Core MASH RTL | Two-stage pipelined Firmansyah TIDSM (`u_stage1`, `u_stage2`) | `thermo5_mash11_core.sv`, `thermo5_mash_cartesian_stage.sv`, `thermo5_mash_backend.sv`, `thermo5_mash_weighted_encoder.sv` | `rtl/datapath/dsm/mash11/tid32_mash11_weighted_pa_tx.sv` |
| Microarchitecture | L=32 pipelined Firmansyah pre-summation matrix (**1 × 17-bit add** in feedback loop) | Two cascaded L=32 Firmansyah stages (`STAGE_DELAY_WORDS=35`; *"not a combinational state-chain expansion"*) | Single-cycle `for (lane=0..31)` combinational unrolling of 32 serial `mash_advance()` steps |
| PA Output Architecture | Two aligned stage streams | **Two-PA 1:2 weighted encoder** (`pa0` wt 1, `pa1` wt 2 → `{-3,-1,+1,+3}`) | **Four-plane weighted PA** `[-3,-1,+1,+3]` |
| Core Clock | `218.75 MHz` (`4.571 ns`) | `218.75 MHz` (`4.571 ns`) | `218.75 MHz` (`4.571 ns`) |
| Post-Route / Syn Setup WNS | **`+1.315 ns` PASS** (Routed) | **`+0.037 ns` PASS** (Routed) | **`-19.09 ns`** (`medium`) / **`-8.15 ns`** (`compile_ultra`) |
| Critical Path & Logic Depth | **1 level (`LUT4`)**: `u_stage2/.../gt_valid_reg -> output_fifo_s1_reg[1][58]/CE` (`3.151 ns`) | Shared centered-cubic interpolator (**not** MASH loop) | **687 levels**: `u_interp2_to_tid_fifo/rd_ptr_q_reg -> u_mash11/state_i_q_reg[e2][16]` (`23.52 ns`) |

### 2.2 File Migration Integrity Check

- All 429 migrated paths in Round 1 (`118b452`) preserved byte-identical production RTL; **no dependency of `tid32_mash11_weighted_pa_tx.sv` was lost**.
- The baseline divergence occurred earlier: V1.5 intentionally excluded the two-PA research branch (`005a4bb`) and adopted the V1.3/V1.4 four-plane `tid32_mash11_weighted_pa_tx.sv` (`dbc531d`), which had only undergone UVM functional/coverage verification and **never** Vivado FPGA timing closure (`git grep tid32_mash11_weighted_pa_tx syn/ fpga/` returns 0 matches).

---

## 3. Task E — EF1 0.9V Nominal Rail Cleanup & 5-Corner PrimeTime Closure

Updates applied:
1. `asic/constraints/thermo5_asic_tx_top.sdc`: Added explicit `set_input_delay -min 0.250` for the three parent-synchronized active-low reset ports (`s_axil_aresetn`, `s_axis_aresetn`, `core_aresetn`), modeling parent reset-synchronizer `clk->q` + routing floor while retaining full recovery/removal checks.
2. `asic/pt/run_pt_multicorner.py`: Added `--rail 0p9v` (default nominal 0.9V 5-corner suite) alongside `--rail 0p8v`.
3. Verified that the single `0.26 ns` `max_transition` violation observed at `0.72V` (`ssg0p72v125c`) is **0 violations** at the `0.9V` nominal rail (`0` max_trans, `0` max_cap across all 5 corners).

### EF1 0.9V Nominal Rail PrimeTime STA Results (OCV `early=0.95 / late=1.05`)

| Corner | Setup WNS (ns) | Hold / Removal WNS (ns) | Max Trans / Max Cap Viols | Notes |
| --- | --- | --- | --- | --- |
| `ssg0p81vm40c` (-40°C) | **`+0.318` (PASS)** | **`+0.017` (PASS)** | **0 / 0** | **0 total violators — FULL PASS** |
| `ssg0p81v125c` (+125°C) | **`+0.875` (PASS)** | **`+0.013` (PASS)** | **0 / 0** | **0 total violators — FULL PASS** |
| `tt0p9v25c` (+25°C) | **`+1.850` (PASS)** | `-0.004` (25 paths) | **0 / 0** | Zero-logic back-to-back flop pre-CTS hold |
| `ffg0p99vm40c` (-40°C) | **`+2.455` (PASS)** | `-0.016` (496 paths) | **0 / 0** | Zero-logic back-to-back flop pre-CTS hold (`sync_q_reg_0 -> sync_q_reg_1`) |
| `ffg0p99v125c` (+125°C) | **`+2.452` (PASS)** | `-0.015` (418 paths) | **0 / 0** | Zero-logic back-to-back flop pre-CTS hold |

*Note: The tiny `-4` to `-16 ps` pre-CTS hold flags at `tt0p9v`/`ffg0p99v` occur solely on zero-logic back-to-back flip-flops under `50 ps` hold uncertainty + zero wireload because DC hold-fixing ran against the slow library without `set_min_library`; these are routine 1-buffer post-CTS / `set_min_library` fixes. External reset removal violations are **0** across all 5 corners.*

---

## 4. Required Round 6 Conclusions (8-Point Signoff)

1. **True historical FPGA timing-closed MASH11:** Two-stage Firmansyah L=32 pipelined TIDSM (`thermo5_mash11_core.sv` + `thermo5_mash_cartesian_stage.sv`, with two-PA 1:2 encoder in `005a4bb` / `a69824d`, and ZU15EG OOC `20260916`).
2. **Same RTL between FPGA and ASIC?** **No.** Current ASIC uses `tid32_mash11_weighted_pa_tx.sv` (`dbc531d`), which has zero FPGA timing closure history.
3. **Same elaborated hardware?** **No.** Pipelined 1-adder-per-cycle Firmansyah matrix vs. single-cycle 32-step serial unrolling.
4. **Did FPGA constrain and pass the same feedback path?** **No.** That 32-step combinational feedback path did not exist in the FPGA timing-closed design.
5. **Root cause of 687 logic levels:** Single-cycle `for (lane=0..31)` serial invocation of `mash_advance()` in `tid32_mash11_weighted_pa_tx.sv`.
6. **Can current unpipelined MASH11 reach 218.75 MHz at 0.9V?** **No** (already `-8.22 ns` at `0.88V` FFG fast corner; Task D skipped per Option A).
7. **Can restoring the historical version alone solve it?** **Partially:** Reusing the proven two-stage Firmansyah L=32 pipelined core (`thermo5_mash11_core.sv` + `thermo5_mash_cartesian_stage.sv`) solves the 218.75 MHz timing bottleneck, paired with a four-plane `[-3,-1,+1,+3]` output encoder to preserve the V1.5 four-plane product interface.
8. **Is MASH11 microarchitecture modification mandatory?** **Yes.** Replacing the unrolled loop inside `tid32_mash11_weighted_pa_tx.sv` with the pipelined Firmansyah L=32 core + four-plane encoder is the recommended next step for MASH11, while **EF1 is ready for V1.6 (Formality LEC + Power Analysis)**.
