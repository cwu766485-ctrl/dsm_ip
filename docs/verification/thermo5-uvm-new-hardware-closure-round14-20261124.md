# Thermo5 UVM New-Hardware Coverage Addendum — Round 14

**Result: targeted UVM closure PASS; full verification signoff remains OPEN.**

This addendum records what was missing from the current Thermo5 product UVM
suite and the checks added for the centered-cubic x2+x2 path. Product RTL,
algorithm parameters, and interfaces were not changed. No merge was performed.

## Identified gap and changes

The AXI-Lite product suite had a two-frame `frame_replacement` test, but the
main product regression did not run it. The test checked all four PA planes
against the Python-generated oracle but did not require the centered-cubic
synthetic tail transaction to traverse both interpolation stages.

The UVM interface and top now expose read-only probes for stage-1 tail
generation, stage-2 tail acceptance and removal, and each stage's `q1_tail`
assertion context. The two-frame product test now requires exactly two tail
generations, two accepts, and two removals for its two frames; it also fails if
an observed assertion context has an incorrect `q1_tail` value. The AXI-Lite
product regression now generates the 112-word vectors and runs this test.

The AXI-Lite URG merge previously combined legal tests with expected-negative
fault tests. Their intentional assertion failures could therefore appear in
the legal report. The legal report now merges legal runs only; a separate
negative report retains the illegal-frame and mailbox-fault evidence.

## Executed results

| Scope | Result | Evidence |
|---|---|---|
| Generic FIFO UVM regression | PASS: 6 legal tests and 1 expected-negative test | `runs/thermo5_uvm_round14/generic/` |
| AXI-Lite Product Top regression | PASS: 8 legal tests, 2 expected-negative tests, parameter guard, and separate legal/negative URG merges | `runs/thermo5_uvm_round14/product_final/` |
| New two-frame tail case | PASS: 64 source beats, 112 bit-true four-plane outputs, 2 generated / 2 accepted / 2 discarded tail markers | `thermo5_sku_axil_frame_replacement_test_seed420113.log` |
| Legal product assertion report | PASS with 0 assertion failures; both product `q1_tail` assertions remain without attempts | `product_final/product_coverage/asserts.html` |
| Expected-negative assertion report | PASS as expected-negative: each interpolator `q1_tail` assertion fired once in the illegal-frame test | `product_final/negative_coverage/asserts.html` |

The new test reports zero `q1_tail` assertion contexts at both stages. The
legal assertion report confirms zero attempts and zero failures for both
assertions. The negative-only report confirms that the checker can fire when
the deliberately illegal frame metadata is applied. This is not evidence that
the legal assertion antecedents are reachable.

## Remaining gaps

- **OPEN:** the two legal `q1_tail` assertions still have zero attempts. The
  test now verifies legal tail transaction flow through both stages, but does
  not force an illegal internal metadata state to obtain assertion coverage.
- **OPEN:** the queue single-entry pop/push optimization witness was not hit in
  the 112-word run. The full bit-true frame/tail contract passed.
- **OPEN:** Round 13's 13,955 uncovered Raw code bins remain the previous
  official baseline. This targeted run is not a fresh full Raw/Adjusted
  coverage signoff and does not change any waiver or exclusion.
- **NOT RUN:** the full historical 232-VDB matrix, real XPM simulation model,
  GT parent-board integration, physical CDC/STA, Vivado routed checks, and
  formal reproof were not part of this UVM update.

An initial exploratory run used a one-frame-start vector with a test that
requires the generator's default three frame starts and timed out at the DPD
configuration boundary. That run was discarded as invalid stimulus setup. The
corrected default-metadata suite and the separate 112-word tail test both
passed.

## Evidence and source

The machine-readable manifest contains source hashes, vector hashes, raw VCS
log hashes, commands, tool environment, and per-scope status:
[`thermo5_uvm_frame_tail_closure_manifest.json`](data/thermo5-r14/thermo5_uvm_frame_tail_closure_manifest.json).

The tests used VCS V-2023.12-SP1_Full64 under the current WSL2 Linux kernel,
with `VCS_ARCH_OVERRIDE` unset. The product configuration was AXI-Lite,
Generic FIFO, centered-cubic x2+x2, EF2 ORDER=2 / STEP=5120, and one-tap
identity DPD.
