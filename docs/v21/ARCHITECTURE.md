# Native EF1 architecture selection

`EF1_IMPL=0` is the unchanged A0 implementation and the default. Values 1, 2 and 3 select G8, K4 and P2, respectively. P2 additionally requires the research compile define `THERMO5_V21_ALLOW_P2`. Nonzero selections require the fixed EF1 geometry and STEP 7168. The top, both frontend interfaces, and the four-plane wrapper carry the same compile-time selector. No CSR or run-time mux was added.

The original registered-ready FIFO, saturating four-branch offsets, DPD, interpolators and RF boundary remain in place. Candidate state comprises a registered input word, a wide prefix array, independent 16-bit I and Q residues, a 17-bit cumulative vector, and narrow compensation. Wide depths 2/8/2 imply 30/24/30 narrow stages for G8/K4/P2. P2 uses stride 1, 2 and 4 before the first register and stride 8 and 16 after it. All additions are modulo 131072.

When `tid_ready` is true, bank captures the qualified input and tid_valid captures the old bank. Arithmetic and compensation advance only when tid_ready and old bank are true. A full bridge stalls all state. The narrow reset word is 0x6666666666666666. Bridge data and valid retain original reset semantics. The four branches use the reduction AND of PA readiness. Sample mapping is bit 0 first, with I/Q alternating sign by lane.

The original A0 path `g_branch[b].g_order1.u_tid` remains available. Candidate path is `g_branch[b].g_order1_prefix.u_tid`, with `v[axis][lane]`, `residual[axis]`, `bank`, `stage` and `pad_word` on the shared candidate shell. The common probe binds at the product wrapper and the candidate probe binds to the actual new core. No research-wrapper substitution is used for RTL builds.
