// Common dataflow knobs shared by the parallel and AXI-Lite packet suites.
class thermo5_random_scenario_cfg;
  int unsigned gap_max_cycles;
  int unsigned prefill_beats=16;
  int unsigned pa_stall_percent=25;

  function new();
    void'($value$plusargs("THERMO5_RANDOM_PREFILL_BEATS=%d",prefill_beats));
    void'($value$plusargs("THERMO5_RANDOM_PA_STALL_PERCENT=%d",pa_stall_percent));
    void'($value$plusargs("THERMO5_RANDOM_SOURCE_GAP_MAX=%d",gap_max_cycles));
  endfunction

  function bit legal_dataflow_bounds();
    return pa_stall_percent<=80 && gap_max_cycles<=8;
  endfunction
endclass
