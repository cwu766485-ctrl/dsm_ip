// DPI-C bridge for the Thermo5 C reference driver (sw/thermo5_driver).
// Included in thermo5_sku_uvm_pkg only under +define+THERMO5_SW_DRIVER.
//
// HAL exports: t5_sv_write32 / t5_sv_read32 / t5_sv_wait_cycles start real
// transactions on the UVM AXI-Lite agent, so the monitor, RAL predictor,
// register predictor, coverage and scoreboards observe the driver's traffic.
// t5_sv_tb_hook only synchronizes with stimulus and runs testbench checks.
// Hook and scenario numbers must match sw/thermo5_driver/dpi/thermo5_dpi_scenarios.h.

localparam int T5_SC_INIT=0, T5_SC_PACKET=1, T5_SC_PARK=2, T5_SC_MISUSE=3,
               T5_SC_FW_SEED=4, T5_SC_EXAMPLE=5, T5_SC_EXAMPLE_RECOVER=6;
localparam int T5_EX_RESET_IMAGE=1, T5_EX_EXPECT_FAULT=2, T5_EX_BUS_FAULTS=4,
               T5_EX_RESET_MIDCALL=8;
localparam int T5_HOOK_WAIT_SOURCE_BEATS=0, T5_HOOK_WAIT_CFG_PENDING=1,
               T5_HOOK_WAIT_CORE_RANDOM=2, T5_HOOK_CHECK_DRAINED_RESTART=3,
               T5_HOOK_CHECK_COMMIT=4, T5_HOOK_WAIT_PACKET_TAIL=5,
               T5_HOOK_CHECK_DRAINED=6, T5_HOOK_CHECK_QUIET=7,
               T5_HOOK_PREPARE_RESTART_FIFO=8, T5_HOOK_SAMPLE_RESTART_FIFO=9;
localparam int T5_FIFO_EMPTY=0, T5_FIFO_PARTIAL=1, T5_FIFO_FULL=2;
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
// Raw-restart FIFO preparation: the test's beat feeder sets feeder_done; the
// sample hook records the ingress FIFO occupancy at the raw RUN write.
bit t5_sw_feeder_done;
int t5_sw_restart_fifo_state=-1;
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

// Bus-error injection (V19-SW-18, thermo5_dpi.c): extra AW/W/B/R handshake
// cycles while injection is active, the injected faults by access class and
// kind, and the per-run totals. Faults are injected in the HAL, so the real
// bus must still see no SLVERR or DECERR (t5_sw_resp_count).
int t5_sw_bus_slow;
int unsigned t5_sw_bus_lost, t5_sw_bus_landed, t5_sw_bus_gaps, t5_sw_bus_gap_cycles,
             t5_sw_bus_errors, t5_sw_bus_runs;

class t5_sw_bus_fault_coverage;
  int access_class, kind;
  covergroup cg;
    option.per_instance=1;
    class_cp: coverpoint access_class {
      bins status_read={0}; bins shadow_read={1}; bins id_control_read={2};
      bins coeff_write={3}; bins commit_write={4}; }
    kind_cp: coverpoint kind { bins lost={1}; bins landed={2}; }
    class_x_kind: cross class_cp, kind_cp;
  endgroup
  function new();
    cg=new();
  endfunction
endclass
t5_sw_bus_fault_coverage t5_sw_bus_cov;

function automatic void t5_sv_bus_slow(input int extra_cycles);
  t5_sw_bus_slow=extra_cycles;
endfunction

function automatic void t5_sv_bus_fault(input int offset, input int is_write, input int kind);
  if (t5_sw_bus_cov==null) t5_sw_bus_cov=new();
  if (is_write) t5_sw_bus_cov.access_class=(offset==0) ? 4 : 3;
  else if (offset==4) t5_sw_bus_cov.access_class=0;
  else if (offset>=8'h08 && offset!=8'h0c) t5_sw_bus_cov.access_class=1;
  else t5_sw_bus_cov.access_class=2;
  t5_sw_bus_cov.kind=kind;
  t5_sw_bus_cov.cg.sample();
  `uvm_info("SW_BUS_FAULT",$sformatf("inject %s %s 0x%02h",kind==1 ? "lost" : "landed",
    is_write ? "write" : "read",offset),UVM_MEDIUM)
endfunction

function automatic void t5_sv_bus_result(input int lost, input int landed, input int gaps,
                                         input int gap_cycles, input int bus_errors);
  t5_sw_bus_lost+=lost;
  t5_sw_bus_landed+=landed;
  t5_sw_bus_gaps+=gaps;
  t5_sw_bus_gap_cycles+=gap_cycles;
  t5_sw_bus_errors+=bus_errors;
  t5_sw_bus_runs++;
  `uvm_info("SW_BUS_RESULT",$sformatf("lost=%0d landed=%0d gaps=%0d gap_cycles=%0d bus_errors=%0d",
    lost,landed,gaps,gap_cycles,bus_errors),UVM_LOW)
endfunction

// Mid-call reset (V19-SW-20, thermo5_dpi.c): a common reset between two
// driver accesses, the source start deferred to source_ready() so no beat
// is in flight, and the outcome per run.
int unsigned t5_sw_midcall_resets;
bit t5_sw_source_go, t5_sw_example_done;
int t5_sw_reset_window=-1, t5_sw_reset_k, t5_sw_reset_injected, t5_sw_reset_status,
    t5_sw_reset_rc, t5_sw_reset_next;

class t5_sw_reset_coverage;
  int window, outcome;
  covergroup cg;
    option.per_instance=1;
    window_cp: coverpoint window { bins configuration={0}; bins end_of_epoch={1}; }
    // E_TIMEOUT comes only from a reset during start's RUN_ACTIVE poll,
    // which neither window reaches (host sweep only).
    outcome_cp: coverpoint outcome {
      bins harmless={0}; bins reported_lost={1}; illegal_bins reported_timeout={2};
      bins next_call={3}; }
    window_x_outcome: cross window_cp, outcome_cp {
      // A reset in the configuration window is read back by the verify
      // after COMMIT (STATUS last), so it is never left for a next call.
      ignore_bins cfg_next=binsof(window_cp) intersect {0} && binsof(outcome_cp) intersect {3};
      // At the end of the epoch C1 differs from the reset image, so a reset
      // is never harmless there.
      ignore_bins end_harmless=binsof(window_cp) intersect {1} && binsof(outcome_cp) intersect {0};
      }
  endgroup
  function new();
    cg=new();
  endfunction
endclass
t5_sw_reset_coverage t5_sw_reset_cov;

task automatic t5_sv_midcall_reset();
  t5_sw_env.control.reset_both(0,1'($urandom_range(0,1)));
  wait(t5_sw_vif.src_rst_n && t5_sw_vif.core_rst_n && t5_sw_env.axil.monitor.vif.aresetn);
  repeat(4) @(posedge t5_sw_env.axil.monitor.vif.aclk);
  t5_sw_midcall_resets++;
  `uvm_info("SW_MIDCALL_RESET",$sformatf("common reset between driver accesses at %0t",$time),UVM_LOW)
endtask

function automatic int t5_sv_source_done();
  return t5_sw_env.source.monitor.accepted_beats>=2*t5_sw_packet_beats;
endfunction

function automatic void t5_sv_reset_result(input int window, input int k, input int injected,
    input int status, input int last_rc, input int next_verify);
  t5_sw_reset_window=window;
  t5_sw_reset_k=k;
  t5_sw_reset_injected=injected;
  t5_sw_reset_status=status;
  t5_sw_reset_rc=last_rc;
  t5_sw_reset_next=next_verify;
  if (t5_sw_reset_cov==null) t5_sw_reset_cov=new();
  t5_sw_reset_cov.window=window;
  t5_sw_reset_cov.outcome=(status!=0) ? ((last_rc==-4) ? 2 : 1) : ((next_verify!=0) ? 3 : 0);
  t5_sw_reset_cov.cg.sample();
  `uvm_info("SW_RESET_RESULT",$sformatf("window=%0d k=%0d injected=%0d status=%0d last_rc=%0d next_verify=%0d outcome=%0d",
    window,k,injected,status,last_rc,next_verify,t5_sw_reset_cov.outcome),UVM_LOW)
endfunction

task automatic t5_sv_write32(input int offset, input int value, output int resp);
  thermo5_axil_access_sequence access;
  access=thermo5_axil_access_sequence::type_id::create("sw_driver_write");
  access.is_write=1;
  access.addr=offset[7:0];
  access.data=value;
  access.strb=4'hf;
  access.aw_delay=$urandom_range(0,2+t5_sw_bus_slow);
  access.w_delay=$urandom_range(0,2+t5_sw_bus_slow);
  access.response_delay=$urandom_range(1,3+t5_sw_bus_slow);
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
  if (t5_sw_bus_slow!=0) access.aw_delay=$urandom_range(0,t5_sw_bus_slow);
  access.response_delay=$urandom_range(1,3+t5_sw_bus_slow);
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

// Constrained-random firmware coverage: driver call x lifecycle phase x
// return code. The ignore_bins mirror t5_fw_allowed() in
// sw/thermo5_driver/thermo5_fw_random.c (the C model checks every call).
class t5_sw_fw_coverage;
  int op, phase, rc;
  int unsigned calls;
  covergroup cg;
    option.per_instance=1;
    op_cp: coverpoint op {
      bins set_taps_legal={0}; bins set_taps_bad={1}; bins coeff_bad_index={2};
      bins coeff_bad_tap={3}; bins coeff_null={4}; bins coeff_random={5};
      bins readback={6}; bins commit_request={7}; bins commit_wait={8};
      bins start={9}; bins stop_request={10}; bins wait_idle={11};
      bins read_status={12}; bins clear_errors={13}; }
    phase_cp: coverpoint phase {
      bins idle={0}; bins idle_pending={1}; bins running={2}; bins draining={3}; }
    rc_cp: coverpoint rc {
      bins ok={0}; bins e_inval={-1}; bins e_state={-2}; bins e_busy={-3}; }
    op_x_phase: cross op_cp, phase_cp {
      ignore_bins idle_only=binsof(op_cp) intersect {0,5,6,13} &&
                            binsof(phase_cp) intersect {2,3};
      ignore_bins coeff_parked=binsof(op_cp) intersect {5} && binsof(phase_cp) intersect {1};
      ignore_bins commit_req=binsof(op_cp) intersect {7} && binsof(phase_cp) intersect {0,2};
      ignore_bins start_ok=binsof(op_cp) intersect {9} && binsof(phase_cp) intersect {0,1};
      ignore_bins stop_ok=binsof(op_cp) intersect {10} && binsof(phase_cp) intersect {2};
      ignore_bins idle_ok=binsof(op_cp) intersect {11} && binsof(phase_cp) intersect {3};
      ignore_bins status_run=binsof(op_cp) intersect {12} && binsof(phase_cp) intersect {2}; }
  endgroup
  function new();
    cg=new();
  endfunction
endclass
t5_sw_fw_coverage t5_sw_fw_cov;

function automatic void t5_sv_fw_op(input int op, input int phase, input int rc);
  if (t5_sw_fw_cov==null) t5_sw_fw_cov=new();
  t5_sw_fw_cov.op=op;
  t5_sw_fw_cov.phase=phase;
  t5_sw_fw_cov.rc=rc;
  t5_sw_fw_cov.cg.sample();
  t5_sw_fw_cov.calls++;
endfunction

// Performance probes (V1.9 step 5): simulation time in ns and one summary
// line per drained packet, parsed by run_v19_sw_driver.py.
function automatic int t5_sv_time_ns();
  return int'($realtime/1ns);
endfunction

function automatic void t5_sv_perf(input int packet, input int start_ns,
    input int start_polls, input int parked_ns, input int parked_polls,
    input int runtime_ns, input int runtime_polls, input int drain_ns,
    input int drain_polls);
  `uvm_info("SW_PERF",$sformatf(
    "THERMO5_SW_PERF packet=%0d start_ns=%0d start_polls=%0d parked_commit_ns=%0d parked_polls=%0d runtime_commit_ns=%0d runtime_polls=%0d drain_ns=%0d drain_polls=%0d",
    packet,start_ns,start_polls,parked_ns,parked_polls,runtime_ns,runtime_polls,
    drain_ns,drain_polls),UVM_LOW)
endfunction

// Optional HAL hooks (thermo5_hal_t.read_faults / common_reset): the SoC
// fault pins and the common reset of all three domains, as the example
// application and thermo5_recover() use them.
int unsigned t5_sw_common_resets;
int t5_sw_example_status=-1, t5_sw_example_packets, t5_sw_example_faults,
    t5_sw_example_fault_packet, t5_sw_example_recoveries;

function automatic int t5_sv_read_faults(output int faults);
  faults=0;
  if ($isunknown(t5_sw_vif.underflow) || $isunknown(t5_sw_vif.protocol_error))
    return 1;
  faults=int'({t5_sw_vif.protocol_error,t5_sw_vif.underflow});
  return 0;
endfunction

task automatic t5_sv_common_reset(output int status);
  t5_sw_env.control.reset_both(0,1'($urandom_range(0,1)));
  wait(t5_sw_vif.src_rst_n && t5_sw_vif.core_rst_n && t5_sw_env.axil.monitor.vif.aresetn);
  repeat(4) @(posedge t5_sw_env.axil.monitor.vif.aclk);
  t5_sw_common_resets++;
  status=0;
endtask

function automatic void t5_sv_example_result(input int status, input int packets_done,
    input int faults, input int fault_packet, input int recoveries);
  t5_sw_example_status=status;
  t5_sw_example_packets=packets_done;
  t5_sw_example_faults=faults;
  t5_sw_example_fault_packet=fault_packet;
  // thermo5_init() restarts the driver statistics, so keep the maximum.
  if (recoveries>t5_sw_example_recoveries) t5_sw_example_recoveries=recoveries;
  `uvm_info("SW_EXAMPLE",$sformatf("status=%0d packets_done=%0d faults=0x%0h fault_packet=%0d recoveries=%0d",
    status,packets_done,faults,fault_packet,recoveries),UVM_LOW)
endfunction

function automatic void t5_sv_log(input string message);
  `uvm_info("SW_DRIVER",message,UVM_MEDIUM)
endfunction

function automatic int t5_sw_fifo_state();
  return t5_sw_vif.fifo_empty ? T5_FIFO_EMPTY : (t5_sw_vif.fifo_full ? T5_FIFO_FULL : T5_FIFO_PARTIAL);
endfunction

task automatic t5_sv_tb_hook(input int kind, input int arg0, input int arg1,
                             output int status);
  int beat_start;
  status=0;
  beat_start=arg0*t5_sw_packet_beats;
  case (kind)
    T5_HOOK_WAIT_SOURCE_BEATS: begin
      t5_sw_source_go=1;          // a deferred source starts here
      wait(t5_sw_env.source.monitor.accepted_beats>=arg0);
    end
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
      // arg1=2: a mid-call reset restarted the scoreboards; only the drain
      // state and the X-free, clear diagnostics are checked.
      if (arg1==2) begin
        if (!t5_sw_vif.gearbox_empty || !t5_sw_vif.fifo_generic_pointers_equal ||
            t5_sw_vif.underflow!==1'b0 || t5_sw_vif.protocol_error!==1'b0) begin
          `uvm_error("SW_DRAIN",$sformatf("Not drained after a mid-call reset: gearbox_empty=%b fifo_equal=%b underflow=%b protocol_error=%b",
            t5_sw_vif.gearbox_empty,t5_sw_vif.fifo_generic_pointers_equal,
            t5_sw_vif.underflow,t5_sw_vif.protocol_error))
          status=1;
        end
      end else begin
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
    end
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
    T5_HOOK_PREPARE_RESTART_FIFO: begin
      int n;
      if (arg0==T5_FIFO_EMPTY) begin
        // Let the legal prefix drain to PA (checked bit-true), then hold PA.
        t5_sw_env.cfg.manual_pa_ready=1'b0;
        for (n=0;n<20000 && !(t5_sw_feeder_done && t5_sw_vif.fifo_empty);n++)
          @(posedge t5_sw_vif.core_clk);
        t5_sw_env.pa_sink.set_ready(4'h0);
      end else if (arg0==T5_FIFO_FULL) begin
        for (n=0;n<20000 && !(t5_sw_feeder_done && t5_sw_vif.fifo_full);n++)
          @(posedge t5_sw_vif.core_clk);
      end else begin
        for (n=0;n<20000 && !t5_sw_feeder_done;n++) @(posedge t5_sw_vif.core_clk);
      end
      if (t5_sw_fifo_state()!=arg0) begin
        `uvm_error("SW_RESTART_FIFO",$sformatf(
          "FIFO occupancy %0d did not reach target %0d (feeder_done=%b accepted=%0d pa_words_checked=%0d pa_ready=%b pa_valid=%b gearbox_empty=%b src_ready=%b)",
          t5_sw_fifo_state(),arg0,t5_sw_feeder_done,t5_sw_env.source.monitor.accepted_beats,
          t5_sw_env.scoreboard.checked,t5_sw_vif.pa_ready,t5_sw_vif.pa_valid,
          t5_sw_vif.gearbox_empty,t5_sw_vif.src_ready))
        status=1;
      end
    end
    T5_HOOK_SAMPLE_RESTART_FIFO: begin
      t5_sw_restart_fifo_state=t5_sw_fifo_state();
      if (t5_sw_restart_fifo_state!=arg0) begin
        `uvm_error("SW_RESTART_FIFO",$sformatf("FIFO occupancy changed to %0d before the raw RUN (target %0d)",
          t5_sw_restart_fifo_state,arg0))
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
export "DPI-C" function t5_sv_fw_op;
export "DPI-C" function t5_sv_time_ns;
export "DPI-C" function t5_sv_perf;
export "DPI-C" function t5_sv_read_faults;
export "DPI-C" task t5_sv_common_reset;
export "DPI-C" function t5_sv_example_result;
export "DPI-C" function t5_sv_bus_slow;
export "DPI-C" function t5_sv_bus_fault;
export "DPI-C" function t5_sv_bus_result;
export "DPI-C" task t5_sv_midcall_reset;
export "DPI-C" function t5_sv_source_done;
export "DPI-C" function t5_sv_reset_result;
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
