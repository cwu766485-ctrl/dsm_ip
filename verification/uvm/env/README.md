# Thermo5 Environment

The thermo5_sku_uvm_pkg.sv package assembles the shared environment for
EF1, Pipelined MASH11 and experimental EF2. The environment wires the
source and AXI-Lite agents, PA sink, control BFM and analysis subscribers.

- Monitors sample CDC, DSP and model-boundary events.
- Scoreboards check ordered accepted source and four-plane data.
- Predictor and RAL track accepted register accesses.
- Coverage, event bus and trace collect observed lifecycle, flow, reset
  and coefficient events.

Transaction order follows valid/ready handshakes across the elastic
datapath. The separate mash11 package serves the scoped MASH11 backend bench.
