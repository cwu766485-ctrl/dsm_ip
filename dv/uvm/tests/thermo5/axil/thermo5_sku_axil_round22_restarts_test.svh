// Three public-interface RUN/STOP episodes with complete per-packet drain.
// The Python oracle supplies a continuous four-plane reference across RUNs.
class thermo5_sku_axil_round22_restarts_test extends thermo5_sku_axil_base_test;
  `uvm_component_utils(thermo5_sku_axil_round22_restarts_test)

  int packet_beats = 32;
  int packet_words;
  int prefill_beats = 4;
  int stall_cycles = 9;
  int stall_offset = 0;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  virtual function void configure_case();
    super.configure_case();
    void'($value$plusargs("PACKET_BEATS=%d", packet_beats));
    void'($value$plusargs("ROUND22_PREFILL_BEATS=%d", prefill_beats));
    void'($value$plusargs("ROUND22_PA_STALL_CYCLES=%d", stall_cycles));
    void'($value$plusargs("ROUND22_PA_STALL_OFFSET=%d", stall_offset));
    packet_words = packet_beats * 7 / 4;
    if (!(packet_beats inside {32, 64, 96}) || cfg.core_words != 3 * packet_words ||
        prefill_beats < 2 || prefill_beats > 16 ||
        stall_cycles < 1 || stall_cycles > 128 || stall_offset < 0 || stall_offset > 15)
      `uvm_fatal("ROUND22_CONFIG", "Invalid packet, prefill, or stall configuration")
    cfg.expect_pa = 1;
    cfg.frame_starts = cfg.core_words / 7;
  endfunction

  task run_phase(uvm_phase phase);
    bit [1:0] response;
    bit [31:0] status;
    phase.raise_objection(this);
    fork
      begin
        fork
          send_source(cfg.source_beats);
          begin
            wait(vif.src_rst_n && vif.core_rst_n);
            wait_axil_reset_release();
            wait(env.source.monitor.accepted_beats >= prefill_beats);
            for (int packet = 0; packet < 3; packet++) begin
              if (packet != 0 && (!vif.fifo_empty ||
                  env.source.monitor.accepted_beats != packet * packet_beats))
                `uvm_fatal("ROUND22_RESTART", "Ingress advanced before legal RUN")
              axil_write(8'h00, 32'd1, 0, 0, response);
              if (response != 0)
                `uvm_fatal("ROUND22_RUN", "AXI-Lite RUN write failed")
              wait(env.source.monitor.accepted_beats >= packet * packet_beats + 16);
              axil_write(8'h00, 32'd0, 0, 0, response);
              if (response != 0)
                `uvm_fatal("ROUND22_STOP", "AXI-Lite STOP write failed")
              wait(vif.pa_valid == 4'hf);
              repeat(stall_offset) @(negedge vif.core_clk);
              env.pa_sink.set_ready(4'hd);
              repeat(stall_cycles) @(negedge vif.core_clk);
              env.pa_sink.set_ready(4'hf);
              do begin
                axil_read(8'h04, status, response);
                if (response != 0)
                  `uvm_fatal("ROUND22_STATUS", "AXI-Lite STATUS read failed")
              end while (status[4:3] != 0 || !vif.fifo_empty ||
                         env.scoreboard.checked < (packet + 1) * packet_words);
              if (env.scoreboard.checked != (packet + 1) * packet_words ||
                  env.source.monitor.accepted_last_count != packet + 1)
                `uvm_fatal("ROUND22_DRAIN", "STOP did not drain exactly one packet")
            end
            if (env.scoreboard.source_checked != cfg.source_beats ||
                env.coverage.pa_words != cfg.core_words || vif.underflow ||
                vif.protocol_error ||
                !env.unified_scoreboard.check_expected_queues_drained("round22-restarts"))
              `uvm_fatal("ROUND22_STREAM", "Independent scoreboard or protocol check failed")
            `uvm_info("SKU_PASS", "THERMO5_ROUND22_RESTARTS_UVM_PASS: three packets matched the four-plane oracle", UVM_NONE)
          end
        join
      end
      begin
        repeat (40000) @(posedge vif.core_clk);
        `uvm_fatal("ROUND22_TIMEOUT", "RUN/STOP campaign did not finish")
      end
    join_any
    disable fork;
    phase.drop_objection(this);
  endtask
endclass
