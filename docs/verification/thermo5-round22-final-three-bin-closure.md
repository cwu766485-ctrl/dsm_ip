# Thermo5 Round 22 final three condition bins

Round 22 starts from DSM V1.4 merge `7f6548606a7d92e40ce151be37562d0be6d8d8f5` and inherits the EF2 evidence from `500dad40795c2f6e3ebace33d81977311c9e6a67`. The DUT retains ORDER=2, STEP=5120, one DPD tap, Generic FIFO, and centered cubic x2+x2. Production RTL and the 255 approved Round 21 exclusions are byte-for-byte unchanged by Round 22.

The historical EF2 checkpoint had Raw Condition **626/677 (92.47%)** and Approved Adjusted Condition **626/629 (99.52%)**. The merge moved the Product Top expression from L100 to L104 and changed downstream EF2 instance hierarchy. The historical adjusted score applies to the frozen Round 21 build. The Round 22 disposition CSV records the current instance paths and exact operand tuples.

## Outcome on the merged baseline

| Target | Current Native URG ID | Disposition | Evidence |
| --- | --- | --- | --- |
| C1 | Product Top L104 `1/0/1/1/1` | OPEN | No legal hit in 597 VDBs. Exact multiclock assertion inconclusive. |
| C2 | Gearbox L231 `0/1/1` | OPEN | No legal hit. Prefill and stream-start lemmas proved. FIFO visibility and the exact target remain inconclusive. |
| C3 | Stage 2 L66 `0/1` | OPEN | Standalone and real front-end chain covers hit. Full AXI product URG missed the bin. Separate irrelevance review requested below. |

| Native URG population | VDBs | Raw Condition | Adjusted with the same 255 entries |
| --- | ---: | ---: | ---: |
| Round 22, same regression policy as Round 21 | 503 | 626/677 (92.47%) | 626/629 (99.52%) |
| Round 22, legal positives only, including the directed phase campaign | 597 | 623/677 (92.02%) | 623/629 (99.05%) |

All six regression suites passed. The first row includes the two existing checker-confirmed error-injection VDBs for historical code coverage comparability. The second includes 501 regression positives and 96 passing public-interface directed cases. None of the targets received credit from either population. The directed runs vary AXI-Lite and source phase, packet length (32/64/96 beats), source gap and PA backpressure, and include three successive RUN/STOP episodes with a fully drained, idle, empty ingress before each restart. The independent four-plane scoreboard checks each completed directed stream.

A strict diagnostic replay of the original exclusion file raised eight unknown-instance warnings. An isolated copy inserts `g_tidsm_product` in precisely eight EF2 instance declarations and leaves their checksums and exclusion entries intact. Both replay populations pass strict URG with zero warnings. The exact-bin multiset audit compares source-aligned instance, metric, bin tuple and expression and matches **255/255** previously approved exclusions, with zero new keys and no loss of covered bins. The checked-in approval file remains unchanged. These are current-source replay results. All three target exclusions remain outside the approved set and 100% adjusted coverage has not been reached.

The [disposition CSV](data/thermo5-r22/thermo5_round22_bin_disposition.csv) and [evidence manifest](data/thermo5-r22/thermo5_round22_evidence_manifest.json) bind the results to the RTL and DV hashes.

## C3 · Stage 2 invalid Q1 marker

Full-width standalone Stage 2 accepts a legal frame prefix with a tail and a subsequent start marker. VC Formal reaches the requested two-entry pop without replacement at depth 7. It proves the sampled transition to `q_count == 1 && q0_start && q1_start` unboundedly and non-vacuously. The `q1_start` register holds its previous state while Q1 is invalid.

The composed proof uses the real frame gain, Stage 1, both metadata FIFOs, one-tap DPD, Stage 2, and EF2 with PA backpressure. Legal frame boundaries are selectable at seven-word core alignment. The exact target and its two-entry precursor cover at depth 31, with separate PA-stall and tail-drop witnesses at depths 26 and 30. The chain exposes the post-gearbox ready/valid interface. Its cover trace can schedule gaps at that boundary independently of the upstream 14:8 FIFO, so this trace establishes reachability at the chain boundary. The AXI-Lite/AXI-Stream phase sweep replays the witness ingredients with legal seven-word DSP frame alignment, bubbles, PA stalls and tail drops. The full product cover remains inconclusive and none of those replays hits C3.

The sequential miter clears only the invalid Q1 marker after the full-queue pop without replacement. It compares reference and generated variant for all input payloads, markers, enable and readiness. Equal queue occupancy preserves the ready/valid decisions, the valid Q1 marker is equal whenever Q1 is occupied, and both expressions that inspect it require a full queue. Future writes to a valid Q1 overwrite the marker. The formal-only variant is generated under `runs/`. The formal lemmas establish equality of queue count and valid Q1 start, all handshake and frame-marker outputs, arithmetic selectors, history samples and both samples of both queue slots for all 16 lanes and both I/Q paths. Each lemma proved independently from reset. The inputs to the identical combinational head-vector calculation are therefore equal at every step. Stage 2 has no tail output path. This gives an unbounded compositional argument for observable irrelevance. The separately checked, full-width output-bit assertion after lemma promotion remained inconclusive on the available engine budget.

**Individual review request for C3 only.** Review the observable-irrelevance argument and its exact Stage 2 scope before approving any exclusion for L66 `0/1`. The observed queue state itself is reachable in the chain. The disposition stays OPEN pending independent review and approval. No exclusion is requested for C1 or C2.

## C2 · Gearbox before the first frame starts

The control FPV job selects only the C2 properties in the real integrated DUT. It includes the actual product prefill counter and epoch clear, Generic FIFO Gray-pointer and empty logic, source-ready gating, and gearbox. There are no blackboxes or promoted assumptions. Source acceptance equals a FIFO write and the saturated prefill count is checked against separately counted, accepted FIFO writes. First-marker transfer sets `stream_started_q`, which holds for the rest of the reset epoch. The target is checked independently from the first-frame and monotonicity properties. Both nominal clock runs prove four lemmas unboundedly. First-marker transfer covers at depths 10 and 7. The first-visible-word and prefill-to-FIFO-visibility assertions remain inconclusive at depths 35 and 31. The exact assertion remains inconclusive at depths 15 and 16, and the exact cover at depths 35 and 31.

The registered FIFO empty decision adds one read clock after the two-stage pointer synchronizer, while the prefill flag crosses in two stages. At 125 MHz source and 218.75 MHz core, two consecutive source writes are separated by more than one core period. Before any read, a stable digital sampling model therefore offers a core edge at which the first pointer value can already be visible to stage 1 before the second write can be sampled into the prefill synchronizer. The first-pop, reset release, and enable cases still need to be linked to that comparison across the supported startup and lifecycle envelope. The sampled phase runs and this timing argument leave the full product property open unless its exact assertion and applicability are established.

## C1 · Ingress-close and a nonempty gearbox

The C1 assertion and cover use the exact five-term tuple at L104. They impose no `core_draining` qualifier. A second cover looks specifically for a stale synchronized ingress close after the source-level closed indication has fallen. The product harness requests RUN/STOP over AXI-Lite, polls the public STATUS register, and drives packet and DSP frame markers on AXI-Stream. It covers RUN and four-plane transfer in both phase models. Formal restart remained inconclusive. The public UVM phase campaign completed two consecutive restarts per three-packet case. Formal proves that FIFO visibility, nonzero residual and gearbox output occupancy exhaust the nonempty cases, and that a source write on the first reopened cycle launches both the new Gray pointer and the ingress-close clear. The reopening assertion proved in the split job, with inconclusive vacuity and cover. The exact C1 assertion is inconclusive at depth 19 in both nominal phase runs and at depth 24 in the split job.

On restart, with an empty gearbox and no outstanding frontend word, first write pointer publication and ingress reopening occur through related source-domain paths. The FIFO's two pointer synchronizer stages plus its registered empty flag and the three close synchronizer stages must be compared on the same core edges. This argument covers only that scenario. Nonzero gearbox residuals during drain, output-valid gating while the core is disabled, and outstanding accounting require distinct cases. Fixed-period phase experiments cannot establish those relationships for all relative phases or models of synchronizer delay.

## Reproduction and evidence

The VC Formal entry point is `dv/uvm/formal/run_thermo5_round22_fpv.tcl`. Set `THERMO5_FORMAL_REPO`, `THERMO5_FORMAL_OUT`, and `THERMO5_ROUND22_SCOPE` to `cubic`, `chain`, `miter`, `cdc`, or `product`. Multiclock jobs use 70:56:32 ticks for 100/125/218.75 MHz and two initial phase offsets. Reset checks run at error severity. For the full product jobs the simulator advances the actual local reset synchronizers with the external traffic drivers idle, then releases the inputs before formal starts. This covers a legal idle startup prefix and does not prove startup traces with earlier AXI-Lite transactions.

The simulation entry points are `dv/uvm/sim/run_thermo5_code_coverage_closure.py` and `dv/uvm/sim/run_thermo5_round22_directed.py`. The directed runner records case arguments, individual run results, public monitor traces, and VDB paths. Use the raw current-source URG report for exact bin mapping. Tool logs and native traces remain in `runs/thermo5_round22/`; the tracked evidence manifest records their paths and hashes.

The required licensed VCS/URG replay completed on the current merged RTL. The long EF2 corner regression uses a start marker and TLAST per 32-beat packet, as required by the merged UVM test. The run generated fresh Python vectors and all VDBs locally. The 47 existing Python hardware-tool tests passed. Windows PowerShell/XSim and Vivado OOC are unavailable on this host and remain NOT_RUN.
