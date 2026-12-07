// Scenario inputs are separate from the sampled FIFO/PA state.
class thermo5_reset_scenario_cfg;
  bit during_pa_stall;
  bit stop_before_traffic;
  int prefix_beats=16;
  int occupancy=-1;

  function new();
    during_pa_stall=$test$plusargs("THERMO5_RESET_DURING_PA_STALL");
    stop_before_traffic=$test$plusargs("THERMO5_STOP_BEFORE_TRAFFIC");
    if (during_pa_stall) begin
      void'($value$plusargs("THERMO5_RESET_STALL_PREFIX=%d",prefix_beats));
      void'($value$plusargs("THERMO5_RESET_STALL_OCCUPANCY=%d",occupancy));
    end
  endfunction

  function bit accepts_fifo_state(logic fifo_empty, logic fifo_full);
    return occupancy<0 || occupancy==(fifo_empty ? 0 : (fifo_full ? 2 : 1));
  endfunction
endclass
