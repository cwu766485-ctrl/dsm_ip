# Remaining open issues

This record applies to the final V1.8 portfolio evidence freeze.
The project retains its independent Academic/Portfolio ASIC release
and `DFT_QUALIFICATION_COMPLETE_OPEN` status.

| Issue | State | Remaining evidence |
| --- | --- | --- |
| Drained Restart endpoint | OPEN | Prove continuity from real drained STATUS to the accepted RUN for all legal traffic. The nonempty witness and proved local lemmas stand. |
| Parent common reset and CDC/RDC | OPEN | Review actual SoC reset tree, synchronized releases, held-data mailbox constraints and parent RDC treatment. |
| Mailbox Pending with idle request | NEED_MORE_EVIDENCE | Match the parent contract and reset-edge monitor sample. Preserve the independent partial-reset failure signature. |
| Instance-level coverage exclusions | INDEPENDENT_REVIEW_PENDING | 536 ready for review, two requiring evidence and two rejected. Approved exclusions are zero. |
| Remaining raw code and product cross bins | OPEN | Use the exact bin ledger for unresolved DPD Toggle, Interpolator Condition, AXI-Lite control, gearbox and other coverage items. |
| MASH11 FSM reset event in product URG | REACHABLE_IN_CORE_DIAGNOSTIC | The reset transition is counted by core URG. The integrated raw coverage populations still list a miss. |
| ASIC physical and electrical qualification | OPEN | Retain the ASIC issue register for final timing, electrical, backend and signoff requirements. |

[Final DV report](../V18_FINAL_DV_CLOSURE.md)
[ASIC open issues](../../../asic/release/known_issues/THERMO5_V18_OPEN_ISSUE_REGISTER.md)
