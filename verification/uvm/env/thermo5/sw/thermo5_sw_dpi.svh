// DPI-C bridge for the Thermo5 C reference driver (sw/thermo5_driver).
// Included in thermo5_sku_uvm_pkg only under +define+THERMO5_SW_DRIVER.
//
// HAL exports: t5_sv_write32 / t5_sv_read32 / t5_sv_wait_cycles start real
// transactions on the UVM AXI-Lite agent, so the monitor, RAL predictor,
// register predictor, coverage and scoreboards observe the driver's traffic.
// t5_sv_tb_hook only synchronizes with stimulus and runs testbench checks.
// Hook and scenario numbers must match sw/thermo5_driver/dpi/thermo5_dpi_scenarios.h.

localparam int T5_SC_INIT=0, T5_SC_PACKET=1, T5_SC_PARK=2, T5_SC_MISUSE=3;
localparam int T5_HOOK_WAIT_SOURCE_BEATS=0, T5_HOOK_WAIT_CFG_PENDING=1,
               T5_HOOK_WAIT_CORE_RANDOM=2, T5_HOOK_CHECK_DRAINED_RESTART=3,
               T5_HOOK_CHECK_COMMIT=4, T5_HOOK_WAIT_PACKET_TAIL=5,
               T5_HOOK_CHECK_DRAINED=6, T5_HOOK_HOLD_PA=7,
               T5_HOOK_COMMON_RESET=8, T5_HOOK_CHECK_QUIET=9;
localparam int T5_MISUSE_HW_REJECTS=0, T5_MISUSE_DRIVER_GUARDS=1,
               T5_MISUSE_RAW_RUN_TOGGLE=2, T5_MISUSE_RAW_RESTART=3;

thermo5_sku_env t5_sw_env;
virtual thermo5_sku_if t5_sw_vif;
int t5_sw_packet_beats;
int unsigned t5_sw_axil_writes, t5_sw_axil_reads, t5_sw_applied;
int unsigned t5_sw_resp_count[4];
// Last misuse outcome reported by C: whether the device returned to idle on
// its own, the STATUS polls used, and the OR of observed STATUS values.
bit t5_sw_obs_underflow, t5_sw_obs_protocol;
int t5_sw_outcome_kind=-1, t5_sw_outcome_self_idle, t5_sw_outcome_polls,
    t5_sw_outcome_status;

function automatic string t5_sw_result_name(int result);
  case (result)
    0: return "PASS";
    1: return "FAIL_DRIVER";
    2: return "FAIL_CHECK";
    3: return "FAIL_ARG";
    default: return $sformatf("UNKNOWN(%0d)",result);
  endcase
endfunction

task automatic t5_sv_write32(input int offset, input int value, output int resp);
  thermo5_axil_access_sequence access;
  access=thermo5_axil_access_sequence::type_id::create("sw_driver_write");
  access.is_write=1;
  access.addr=offset[7:0];
  access.data=value;
  access.strb=4'hf;
  access.aw_delay=$urandom_range(0,2);
  access.w_delay=$urandom_range(0,2);
  access.response_delay=$urandom_range(1,3);
  access.start(t5_sw_env.axil.sequencer);
  resp=int'(access.resp);
  t5_sw_axil_writes++;
  t5_sw_resp_count[access.resp]++;
endtask

task automatic t5_sv_read32(input int offset, output int value, output int resp);
  thermo5_axil_access_sequence access;
  access=thermo5_axil_access_sequence::type_id::create("sw_driver_read");
  access.is_write=0;
  access.addr=offset[7:0];
  access.data='0;
  access.strb=4'hf;
  access.response_delay=$urandom_range(1,3);
  access.start(t5_sw_env.axil.sequencer);
  value=int'(access.rdata);
  resp=int'(access.resp);
  t5_sw_axil_reads++;
  t5_sw_resp_count[access.resp]++;
endtask

task automatic t5_sv_wait_cycles(input int cycles);
  repeat (cycles) @(posedge t5_sw_env.axil.monitor.vif.aclk);
endtask

function automatic void t5_sv_outcome(input int kind, input int self_idle,
                                      input int polls, input int status_seen);
  t5_sw_outcome_kind=kind;
  t5_sw_outcome_self_idle=self_idle;
  t5_sw_outcome_polls=polls;
  t5_sw_outcome_status=status_seen;
  `uvm_info("SW_MISUSE_OUTCOME",$sformatf("kind=%0d self_idle=%0d polls=%0d status_seen=0x%0h",
    kind,self_idle,polls,status_seen),UVM_LOW)
endfunction

function automatic void t5_sv_log(input string message);
  `uvm_info("SW_DRIVER",message,UVM_MEDIUM)
endfunction

task automatic t5_sv_tb_hook(input int kind, input int arg0, input int arg1,
                             output int status);
  int beat_start;
  status=0;
  beat_start=arg0*t5_sw_packet_beats;
  case (kind)
    T5_HOOK_WAIT_SOURCE_BEATS:
      wait(t5_sw_env.source.monitor.accepted_beats>=arg0);
    T5_HOOK_WAIT_CFG_PENDING: begin
      for (int n=0;n<4000 && !t5_sw_vif.cfg_pending_valid;n++) @(posedge t5_sw_vif.core_clk);
      if (!t5_sw_vif.cfg_pending_valid) begin
        `uvm_error("SW_CFG_PENDING",$sformatf(
          "commit never reached the core pending bank: cfg_busy=%b cfg_ack_core=%b active_config=%0d active_C1=%0d dpd_active_taps=%0d",
          t5_sw_vif.cfg_busy,t5_sw_vif.cfg_ack_core,t5_sw_env.event_bus.active_config_id,
          t5_sw_vif.cfg_active_payload[383:320],t5_sw_vif.dpd_active_taps))
        status=1;
      end
    end
    T5_HOOK_WAIT_CORE_RANDOM:
      repeat($urandom_range(arg0,arg1)) @(posedge t5_sw_vif.core_clk);
    T5_HOOK_CHECK_DRAINED_RESTART:
      if (t5_sw_env.source.monitor.accepted_beats!=beat_start ||
          !t5_sw_vif.gearbox_empty || !t5_sw_vif.fifo_generic_pointers_equal) begin
        `uvm_error("SW_RESTART",$sformatf(
          "Source advanced or FIFO occupied before drained restart: beats=%0d expected=%0d",
          t5_sw_env.source.monitor.accepted_beats,beat_start))
        status=1;
      end
    T5_HOOK_CHECK_COMMIT: begin
      if (t5_sw_env.event_bus.active_config_id!=arg0 ||
          t5_sw_vif.cfg_active_payload[383:320]!==64'(arg1[15:0])) begin
        `uvm_error("SW_COMMIT",$sformatf(
          "expected config=%0d C1=%0d observed config=%0d C1=%0d",arg0,arg1,
          t5_sw_env.event_bus.active_config_id,t5_sw_vif.cfg_active_payload[383:320]))
        status=1;
      end
      t5_sw_applied++;
    end
    T5_HOOK_WAIT_PACKET_TAIL:
      wait(t5_sw_env.source.monitor.accepted_beats>=beat_start+t5_sw_packet_beats-arg1);
    T5_HOOK_CHECK_DRAINED: begin
      // arg1=1 (characterization only): a sticky underflow is recorded
      // instead of failing; every other condition is still required.
      if (arg1) t5_sw_obs_underflow|=(t5_sw_vif.underflow===1'b1);
      if (t5_sw_env.source.monitor.accepted_beats!=(arg0+1)*t5_sw_packet_beats ||
          t5_sw_env.scoreboard.checked!=(arg0+1)*t5_sw_packet_beats*7/4 ||
          !t5_sw_vif.gearbox_empty || !t5_sw_vif.fifo_generic_pointers_equal ||
          $isunknown(t5_sw_vif.underflow) ||
          (!arg1 && t5_sw_vif.underflow) || t5_sw_vif.protocol_error) begin
        `uvm_error("SW_DRAIN",$sformatf(
          "Driver idle disagrees with beats=%0d words=%0d gearbox_empty=%b fifo_equal=%b underflow=%b protocol_error=%b",
          t5_sw_env.source.monitor.accepted_beats,t5_sw_env.scoreboard.checked,
          t5_sw_vif.gearbox_empty,t5_sw_vif.fifo_generic_pointers_equal,
          t5_sw_vif.underflow,t5_sw_vif.protocol_error))
        status=1;
      end
    end
    T5_HOOK_HOLD_PA:
      if (arg0) t5_sw_env.pa_sink.set_ready(4'h0);
      else t5_sw_env.cfg.manual_pa_ready=1'b0; // back to the random PA sink
    T5_HOOK_COMMON_RESET:
      t5_sw_env.control.reset_both(0,1'($urandom_range(0,1)));
    T5_HOOK_CHECK_QUIET: begin
      // X on PA valid or the sticky diagnostics is always an error. With
      // arg0=1 the sticky diagnostics must also be clear; otherwise they are
      // recorded as observations of out-of-contract behavior.
      t5_sw_obs_underflow|=(t5_sw_vif.underflow===1'b1);
      t5_sw_obs_protocol|=(t5_sw_vif.protocol_error===1'b1);
      if ($isunknown(t5_sw_vif.pa_valid) || $isunknown(t5_sw_vif.underflow) ||
          $isunknown(t5_sw_vif.protocol_error) ||
          (arg0 && (t5_sw_vif.underflow || t5_sw_vif.protocol_error))) begin
        `uvm_error("SW_QUIET",$sformatf("pa_valid=%b underflow=%b protocol_error=%b strict=%0d",
          t5_sw_vif.pa_valid,t5_sw_vif.underflow,t5_sw_vif.protocol_error,arg0))
        status=1;
      end
    end
    default: begin
      `uvm_error("SW_HOOK",$sformatf("Unknown hook %0d",kind))
      status=1;
    end
  endcase
endtask

export "DPI-C" task t5_sv_write32;
export "DPI-C" task t5_sv_read32;
export "DPI-C" task t5_sv_wait_cycles;
export "DPI-C" task t5_sv_tb_hook;
export "DPI-C" function t5_sv_log;
export "DPI-C" function t5_sv_outcome;
import "DPI-C" context task t5_sw_run(input int scenario, input int arg0,
                                      input int arg1, input int arg2,
                                      output int result);

task automatic t5_sw_call(input string label, input int scenario,
                          input int arg0=0, input int arg1=0, input int arg2=0);
  int result;
  t5_sw_run(scenario,arg0,arg1,arg2,result);
  if (result!=0)
    `uvm_fatal("SW_DRIVER_SCENARIO",$sformatf("%s returned %s",label,t5_sw_result_name(result)))
endtask
