# V2.1 verification evidence and gates

| Gate | Evidence scope |
|---|---|
| Frozen A0 | 16-case native UVM from the committed source archive before product edits |
| Real four-way miter | Eight seeds, saturation sweep, short packets, 16 ready masks, reset, long stalls and independent scalar carry model |
| Mutation | Eight isolated compiled source mutations, explicit FIRST_DIFF and functional fatal |
| Native UVM | 64 cases, exact common trace comparison and independent scalar carry/transaction alignment |
| Long frames | 16 mandated real front-end data frames plus high-PAPR diagnostic per variant |
| RF boundary | ASIC top and serializer, directed and QAM per variant |
| Formal | Actual RTL SEC and arithmetic scope, with explicit proven/covered/inconclusive distinctions |
| PPA | Native single/four/top maps, same DC optimizer settings and independent PT corner checks |
| Power | Gate activity from matching map, exact scene-window and transaction counters |
| Physical | Actual stage checkpoints, with post-route evidence only when completed |

The comparable UVM coverage uses eight URG populations, one variant and interface mode per population. No coverage exclusions were added. Scores from different RTL structure have different executable denominators. Common pin and transaction coverage is inspected separately from implementation-specific prefix states. The mutation checker requires both a logged first difference and functional fatal because VCS returned zero on `$fatal` in this environment. The initial classifier result remains in the run.
