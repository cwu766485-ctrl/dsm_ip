# Thermo5 V1.5 Digital/RF Interface Specification

See the [Product Metrics](../evidence/PRODUCT_METRICS.md) for the current
EF1 and Pipelined MASH11 evidence and the scope of digital rate claims.

This contract applies to `thermo5_asic_tx_top` with compile-time EF1
(`DSM_ARCH=1`) or four-plane MASH11 (`DSM_ARCH=3`). Both pinouts are identical.
The two link formats carry different RF weight profiles.

## V1.8 implementation freeze

The selected implementations are the EF1 Round 1 Post-DFT netlist and
the MASH11 sized Post-DFT netlist. The compile-time product parameters,
functional pinout, clock rates, payload lane ordering, DSM arithmetic
and AXI-Lite protocol in this specification govern both candidates.
The ASIC uses one active DPD tap. The scan-pins supplement is
documented in the [DFT handoff](../asic/THERMO5_V18_GLS_HANDOFF.md).
The [V1.8 release manifest](../asic/data/thermo5-v18-release-manifest.json)
binds the implementations, verification scope and open items.

## Data path and cut

```text
AXI-Stream I/Q, frame marker, gain, TLAST
    -> Generic or FPGA FIFO + 14:8 asynchronous gearbox
    -> frame gain -> centered cubic x2 -> one-tap DPD -> centered cubic x2
    -> EF1 thermometric or MASH11 combined-level encoder + Fs/4 mapping
    -> four PA words -> existing continuous raw-64 word adapter -> 4 x 64 data
                                                               + payload/mute
                                                               + stream fault
        Existing FPGA parent: four GT Wizard RAW channels -> physical serial lanes
        ASIC Top: external RF serializer macro and RF switch/combining network
```

AXI-Lite retains its V1.4 addresses and commit protocol. The ASIC path selects
the Generic FIFO. The 14:8 gearbox is on the input side, where one accepted
14-complex-sample AXI beat contributes to an ordered stream of 8-complex-sample
DSP words. A 32-beat TLAST quantum represents 448 input complex samples and
56 core words. Each 8-complex-sample word becomes 32 complex samples after
the two interpolation stages, then 64 real Fs/4 sample positions. The four
planes describe the **same** real sample at each serial bit time.

| Quantity | Calculation or meaning |
| --- | --- |
| Complex input sample cadence | 14 × 125 MHz = 1.75 GS/s, also 8 × 218.75 MHz |
| Interpolated complex cadence | 32 × 218.75 MHz = 7 GS/s |
| Real RF sample cadence | 64 × 218.75 MHz = 14 GS/s |
| Nominal RF center | Fs/4 = 3.5 GHz |
| Raw wire bit rate | 14 Gb/s per serializer lane, 56 Gb/s aggregate wire traffic across four lanes |
| Parallel packing | Plane 0 in [63:0], plane 1 in [127:64], plane 2 in [191:128], plane 3 in [255:192] |
| Serialization | 64:1 nominal, bit 0 to bit 63 simultaneously on all four lanes; next word immediately follows bit 63 |

The FPGA RAW GT Tcl specifies 14.0 Gb/s, 64-bit TX user data and 125 MHz
reference. Existing FPGA simulation checks bit-zero-first and differential
TX polarity. At the ASIC cut each bit is a logical 0 or 1. Package lane swap,
polarity reversal and physical deskew are RF macro and integration
responsibilities. No automatic coding, scrambling or symbol insertion is
part of the payload. Plane numbers identify parallel logical DAC controls.
Each control maps to a separate physical serial lane. Time interleaving is
within each 64-bit word, with the I/Q LO sign sequence below.

## EF1 and MASH11 output meaning

For complex sample index (j) within a word, bit (2j) carries I and bit
(2j+1) carries Q. The ordered logical coding over two consecutive
complex samples is I-even, complement Q-even, complement I-odd, Q-odd.
The parity sequence repeats at each word because the word contains 32
complex samples.

- **EF1:** four independent first-order paths are fed saturated input offsets
  +3 × STEP, +STEP, −STEP and −3 × STEP. The switching paths have equal
  nominal amplitude. With (b_k) the four raw bits, the ideal normalized
  result is `(sum(2*b[k]-1))/4`. The per-plane offsets are digital
  thresholds.
- **Pipelined MASH11:** both quantizers run in the digital core. The core
  aligns their outputs before the encoder computes
  `L[n] = q1_aligned[n] + q2[n] - q2[n-1]`, with each quantizer term
  in {−1,+1}. The encoder initializes its previous Stage 2 term to −1.
  It emits the four valid levels below, including the first valid word
  after reset. [Encoder RTL](../../rtl/datapath/dsm/mash11/thermo5_mash_fourplane_encoder.sv)
  [Current code-domain proof](../evidence/v18-refresh/mash11_encoder_properties.txt)

| MASH level L | Asserted logical planes before LO complement |
| --- | --- |
| −3 | 0 |
| −1 | 1 |
| +1 | 2 |
| +3 | 3 |

Use signed encoded weights `w = [-3,-1,+1,+3]` in a common unit.
`sum(w[k]*b[k])` reconstructs L. The weights sum to zero, so complementing
all four bits changes the sign. For bipolar
switching (2b-1), the equivalent weights are w/2. This defines effective
amplitude and polarity, with the circuit implementation and calibration
owned by RF. Equal weighting cannot reproduce the existing MASH mapping.
A single physical RF implementation can serve both only if it supports
the two calibrated weight/polarity profiles. A digital recoding for
equal unit cells would change the output encoding and needs a separate
architecture review. Weight error changes decoded level and can convert
shaped quantization energy into in-band error. Lane skew means bits from
different serial sample times can be combined, creating transient code
errors and RF spectral degradation. Measured allowable amplitude error
and skew are TBD.

## Ports, clocks and reset

| Top ports | Domain and function |
| --- | --- |
| `s_axil_*` | Existing AXI-Lite byte address and 32-bit register transactions; 100 MHz system-owned clock and active-low reset |
| `s_axis_*` | Existing 14 × 16-bit signed I and Q vectors, start/gain and TLAST; 125 MHz system-owned clock and active-low reset |
| `core_clk`, `core_aresetn` | 218.75 MHz RF/core word clock input and active-low common-epoch release |
| `rf_link_ready` | RF/clock owner qualification, synchronized externally to core_clk; true after clock, serializer reset and lane alignment are stable |
| `rf_parallel_data[255:0]` | Registered core-clock raw word, consumed every word clock |
| `rf_payload`, `rf_mute_request` | Word-aligned payload qualification and active-high logical RF mute request, core domain |
| `rf_stream_fault`, `core_underflow`, `core_protocol_error` | Core-domain fault status. The first aggregates serializer-side, link-epoch and core faults |
| `cfg_busy`, `cfg_done`, `cfg_error` | AXI-Lite-domain configuration status, also readable through STATUS |

AXI-Lite, AXI-Stream and core clocks retain independent phase relationships.
The RF serializer samples the same 218.75 MHz word cadence and supplies a
phase-related high-speed 14 Gb/s bit cadence. ASIC Top receives the core clock
from a parent RF/clock provider. It generates neither a PLL nor a new clock.
Digital-to-RF capture is synchronous to the selected parallel clock, with the
clock phase and insertion budget defined at signoff.

The parent asserts a common reset epoch across all three active-low reset
ports, and synchronizes release to each port clock. The existing Generic
FIFO/gearbox preserves its internal two-flop local releases. Before RUN,
hold RF muted until the PLL/word clock, serializer and lane alignment are
qualified. Reset during payload or STOP discards the in-flight epoch,
resets serializer transport to idle, and requires fresh qualification,
prefill and RUN. Independent partial reset during live traffic is outside
this contract. The RF parent must provide fail-safe physical mute on a
missing clock or PLL unlock, including when the digital word clock stops.

## Continuous output, STOP and fault behavior

1. Source data may prefill before initial RUN. The existing core waits
   for the synchronized two-beat prefill threshold and datapath validity.
   The test campaign preserves deeper prefill for its sustained cases.
2. The raw adapter consumes four valid words together, with constant
   ready on the core side. The RF boundary has no ready signal. It
   presents the first real payload after its inherited one-word
   registered boundary latency.
3. During graceful STOP, AXI ingress finishes the open legal TLAST
   packet. RUN_ACTIVE remains asserted through drain. The raw adapter
   continues payload until drain completes. Software waits for idle
   before restart, and the core prefills again.
4. While idle, resetting, or waiting for payload, the word adapter
   transports `64'hAAAA_AAAA_AAAA_AAAA` per lane with RF mute requested.
   The alternating word is deterministic transport. It is safe only
   subject to the separate physical RF blanking requirement.
5. A gap within a 56-word raw quantum, disagreement among plane valid
   bits, core underflow, protocol error or loss of qualified link while
   active causes mute and a sticky fault. A gap at a quantum boundary
   is transported as muted idle when the inherited core has no fault.
   A return of link-ready alone cannot reopen a faulted epoch. Reset
   and requalification are required. The parent must handle word/physical
   mute alignment at lock loss and in-flight serializer data.

## Round 2 physical constraint inputs

| Input | Status and owner |
| --- | --- |
| Word launch and RF capture clocks | Shared nominal 218.75 MHz. RF supplies generated-clock relationship, phase, insertion and clock availability. |
| Setup, hold and output stable window | PROVISIONAL until RF supplies macro arcs, word sampling edge and aperture. |
| Clock jitter and uncertainty | TBD by clock/PLL owner, including conditional lock and operating corners. |
| Lane-to-lane and word-to-mute skew | TBD by RF serializer and switching network. Confirm through relock and all PVT corners. |
| Output load, transition and max capacitance | TBD from RF Liberty timing model or agreed boundary abstraction. |
| AXI I/O and reset timing | SoC budgets and common reset/CDC contract required, including the held-data config mailbox. |
| PVT, libraries and derating | ASIC integration selects process/library revisions, operating points, OCV model and permitted corners. |
| Physical calibration and test | Separate RF policy for DAC path weights, polarity, deskew, loopback and safe mute. DPD config remains AXI-Lite. |

Evidence sources include the product SKU manifests, weighted MASH recurrence
in `rtl/datapath/dsm/mash11/`, EF1 offsets in `rtl/datapath/ti_duc/`,
the FPGA raw serializer contract, and the Round 1 VCS comparison against
the shared Python oracle. The RF stub verifies ideal digital serialization
and combining, without physical RF timing or eye/BER models.
