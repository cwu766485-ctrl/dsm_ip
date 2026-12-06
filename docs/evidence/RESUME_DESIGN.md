# Résumé evidence — design and implementation

- Integrated two Thermo5 digital transmitter ASIC SKUs, EF1 and
  Pipelined MASH11, behind a shared AXI-Lite/AXI-Stream front end.
  The Digital/RF interface produces four synchronized 64-bit planes per
  218.75 MHz design word clock. [Source binding](PRODUCT_BASELINE.json)
  [Digital/RF interface](../interface/THERMO5_DIGITAL_RF_INTERFACE_SPEC.md)
- Compared original and clock-gated 28 nm pre-layout mappings using
  matched SAIF windows. Typical-corner idle total power changed from
  131.6 to 26.3 mW (EF1) and from 82.5 to 22.4 mW (Pipelined MASH11).
  These are PrimePower results for Pre-CG and Post-CG, respectively.
  [Frozen power results](../../asic/release/signoff_summary/THERMO5_V18_FINAL_PPA.md)
  [Stage identities and RTL digests](PRODUCT_BASELINE.json)
- Validated each current ASIC RTL with a four-plane digital reference
  and an ideal serializer over a 1,232-word 256-QAM stream, comparing
  78,848 serial bits per lane. [Product Metrics](PRODUCT_METRICS.md#current-rtl-measurements)
  [Case evidence and RTL digests](PRODUCT_METRICS.json)

- Benchmarked EF1 and Pipelined MASH11 over four matched 256-QAM OFDM
  seeds and 224,256 uncoded bits per SKU in an ideal digital model. Mean
  EVM fell from 3.267% to 2.491% and mean SNDR rose from 29.718 to
  32.072 dB. [Matched benchmark](V18_SPECIAL_A_B.md#a-ef1-versus-pipelined-mash11)

Use the numerical scope and implementation stage shown with each claim.
Physical RF, post-layout signoff, measured Fmax and Post-DFT power remain
outside the recorded results.
