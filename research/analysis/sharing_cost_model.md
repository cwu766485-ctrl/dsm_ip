# Sharing cost model

**THEORETICAL** — candidate operation and state counts only. The actual 28 nm mapped baseline is in `../baseline/area_breakdown.csv`. No candidate area, timing, dynamic power or energy prediction is presented as synthesis evidence.

## Exact arithmetic

For signed input `x[k]`, branch offset `o` and independent 16-bit residual `r[b]`, define

- `u[b,k] = clip(x[k]+o, -32768, 32767)+32768`.
- `P[b,k] = sum(u[b,0:k+1]) mod 131072`.
- `v[b,k] = (P[b,k]+r[b]) mod 131072`.
- `y[b,0] = v[b,0][16]`, `y[b,k] = v[b,k][16] XOR v[b,k-1][16]`.
- `r_next[b] = v[b,31] mod 65536`.

The carry parity equals the serial unsigned 16-bit accumulator carry because each biased lane lies in `[0,65535]`. The signed RTL stores the same 17-bit bit pattern. I/Q residuals are distinct and the four EF1 branches retain eight independent states. The original Fs/4 lane inversion is preserved in `models/original_matrix.py`.

All offsets (`21504,7168,-7168,-21504`) and the bias 32768 are divisible by 1024. For `l[k]=(x[k]+32768) mod 1024`, the unsaturated branch low slices are identical. For saturation the low slice becomes 1023 (positive rail) or 0 (negative rail). Define `d[b,k] = (u[b,k] mod 1024)-l[k]`, and `h[b,k] = floor(u[b,k]/1024)`. Then the exact prefix is

`P[b,k] = (1024*sum(h[b,0:k+1]) + sum(l[0:k+1]) + sum(d[b,0:k+1])) mod 131072`.

The common low sum needs at most 15 bits (32*1023 = 32736), the signed correction sum needs 16 bits (±32736), and the high prefix can wrap at 7 bits. The final join and feedback arithmetic use 17-bit modular addition. The correction applies to every prefix, including groups that contain a clipping event. An all-zero correction group can bypass its correction datapath under an eventual exact valid/enable contract. Group-level flag probabilities are empirical and cannot remove the required worst-case hardware.

## Counted architecture

A0 uses 31 matrix diagonal additions per axis/branch and 32 feedback additions, plus eight physical feedback replicas where applicable. Mapped storage is 16,880 matrix bits per axis/branch (1056 16-bit and 992 17-bit rows across I and Q). Four-branch baseline matrix bits per axis = 67,520; 248 matrix diagonal additions across four branches and I/Q. Feedback arithmetic, input registers, output boundary and saturation logic are excluded from the comparison below because candidate schedules remain open.

B1 implements local doubling scan over G lanes, then doubling scan over M=32/G local totals, then a join. C0 implements that same scan independently on each branch's low and high slices. C1 implements one shared low scan, four signed correction scans and four high scans, followed by exact joins.

For power-of-two n, `S(n)=n log2(n)-n+1`. The explicit scan operations per axis/branch are `A = M*S(G)+S(M)+(M-1)*G`. A conservative fully registered schedule retains `R = 32*(log2(G)+log2(M)+[M>1])+M*log2(M)` scalar slots per scan, including delays for local results and group totals. No latency preservation or timing closure is assumed. Redundant joins to group endpoints can be removed in a future implementation. The upper-bound bit-adder work multiplies each addition by operand width. Split joins are counted as 17-bit additions per lane, one for C0 and two for C1. Bit slots include join registers. Per axis, all four branches:

| G | Scan additions A | B1 bit-adder work | B1 bit slots | C0 bit-adder work | C0 bit slots | C1 bit-adder work | C1 bit slots |
| --: | --: | --: | --: | --: | --: | --: | --: |
| 2 | 95 | 6460 | 17408 | 10536 | 24704 | 14517 | 31744 |
| 4 | 85 | 5780 | 14688 | 9656 | 21184 | 13447 | 27464 |
| 8 | 97 | 6596 | 13600 | 10712 | 19776 | 14731 | 25752 |
| 16 | 115 | 7820 | 13192 | 12296 | 19248 | 16657 | 25110 |
| 32 | 129 | 8772 | 10880 | 13528 | 16256 | 18155 | 21472 |

Recompute the table with `python3 research/analysis/complexity_counts.py`. A0's corresponding axis-wide diagonal work is 2108 bit-adders, and its mapped matrix storage is 67520 bits. B1 has a large storage reduction opportunity even after accounting for group delays. C0's 15+7=22-bit intermediate width exceeds the 17-bit monolithic ring. C1's generic exact correction creates a ninth scan versus C0's eight, plus four extra recombination additions per lane. Width growth, correction generation, comparators, branch clipping, fanout, clock gating, buffering, RTL pipeline alignment and routing costs remain to be characterized. The cost table gives no guarantee of PPA improvement.

## Saturation implications

Offsets allow all branches to avoid clipping exactly when `-11264 <= x <= 11263`. The two inner branches permit the larger common interval `[-25600,25599]`. The upper and lower extreme branches cannot clip simultaneously on one axis; two adjacent branches can clip together near either rail. `clipping_statistics.csv` enumerates the 16 joint masks and observed group probabilities for each axis, including joint I/Q probabilities. A clipped sample whose low bits already equal the rail can require no low correction, so both clipping and low-correction absence are reported. A zero net correction at the end of a group is insufficient to skip all intermediate prefix corrections.

**Decision:** B1 is the strongest Phase 1 candidate. C1 has a valid exact identity, but its unconditional implementation is structurally more expensive than B1 and C0 by these counts. Its opportunity is workload-dependent correction gating or a narrower correction representation, not algebraic sharing alone. C0 is useful as the isolated bit-slicing comparison. No EF1 low-share result transfers automatically to the two serial MASH11 stages.
