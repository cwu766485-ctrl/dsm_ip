# Independent waiver review package

The 540 historical candidates originate at `14114ba`. Candidate IDs,
SKU RTL hashes, exact source hashes, URG scope, evidence and independent
approval fields are in the accompanying CSV. The review status describes
readiness for the next reviewer. Actual approvals recorded are zero.
[Instance-level review](WAIVER_REVIEW.csv)
[Native artifacts and hashes](EVIDENCE.json)

| Root cause | Review result | Items |
| --- | --- | ---: |
| Parallel identity DPD clamp and saturation toggles | READY_FOR_REVIEW | 512 |
| MASH11 legacy weighted levels and startup code | READY_FOR_REVIEW | 14 |
| Generic FIFO read-empty/read-valid complementary conditions | READY_FOR_REVIEW | 8 |
| Mailbox Pending and ACK mutual exclusion | READY_FOR_REVIEW | 2 |
| Mailbox Pending with idle synchronized request | NEED_MORE_EVIDENCE | 2 |
| MASH11 alignment FSM reset transition | REJECTED | 2 |

The DPD mapping is 128 Line, 64 Branch and 64 Toggle per Parallel SKU,
across 16 I and 16 Q clamp instances per SKU. The review scope binds
one tap, real C1=16,384 and all other coefficients equal to zero. The
programmable AXI-Lite modes can reach clamp paths under legal
coefficients and keep their raw checks.

The MASH11 covergroup compares the four-plane valid payload after the
same Fs/4 polarity removal used by the 64-lane encoder proof. The seven
raw misses per mode retain the historical even levels and dual-bit
startup code. The FIFO conditions apply only to the elaborated Generic
FIFO. In that configuration `rd_valid` and `rd_empty` are complementary
views of the same read-domain register.

The mailbox coverage callback samples at core reset assertion. The
Pending/ACK pair is exclusive in the core state and both bits clear
in the same reset process. The Pending/idle candidate requires
independent parent-contract and monitor-sample evidence. Its
independent partial-reset witness remains valid at the block boundary.

The FSM reset waiver is rejected because the exact production core
reached `1→0` on asynchronous reset and the scoped VCS/URG report
counted the transition. The unbounded live-clock proof still applies
between resets. The four product raw populations retain the observed
FSM miss because this diagnostic uses a separate core-only VDB.
[Final coverage matrix](../COVERAGE_FINAL_MATRIX.csv)
