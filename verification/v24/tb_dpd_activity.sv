`timescale 1ns/1ps

module tb_dpd_activity;
  localparam int WORDS = 256;
  localparam int LANES = 16;
  localparam int VECTOR_WIDTH = 16 * LANES;
  localparam int MONITORED_BITS = 704;
  bit clk, rst_n, in_valid;
  logic [15:0] coefficients [0:11];
  logic [VECTOR_WIDTH-1:0] in_i, in_q;
  logic [VECTOR_WIDTH-1:0] i_mem [0:WORDS-1], q_mem [0:WORDS-1];
  logic [VECTOR_WIDTH-1:0] i_gold [0:WORDS-1], q_gold [0:WORDS-1];
  wire [4:0] in_ready, out_valid;
  wire [VECTOR_WIDTH-1:0] out_i [5], out_q [5];
  int toggles [5][LANES];
  int accepted, emitted, cycle, data_updates [5], empty_cycles;
  int first_cycle, first_output, last_input, last_output;
  bit measuring;
  string vectors, coefficient_file, scene;

  always #5 clk = ~clk;

  // Mode 0 is the V2.2 idle-hold-off control. Other modes use idle hold.
  // The one-tap ASIC elaboration removes the inactive-history-tap option.
  for (genvar mode = 0; mode < 5; mode++) begin : g_mode
    localparam logic [2:0] ACTIVE_POWER = mode < 2 ? 3'b000 : 3'(1 << (mode - 2));
    dpd_vector16_memory_poly #(
      .LANES(LANES), .MAX_TAPS(1), .IDLE_HOLD(mode != 0), .ACTIVE_POWER(ACTIVE_POWER)
    ) dut (
      .clk(clk), .rst_n(rst_n), .active_taps(3'd1),
      .c1_re(coefficients[0]), .c1_im(coefficients[1]),
      .c3_re(coefficients[2]), .c3_im(coefficients[3]),
      .c5_re(coefficients[4]), .c5_im(coefficients[5]),
      .in_valid(in_valid), .in_ready(in_ready[mode]), .in_meta(2'b0),
      .in_i_vec(in_i), .in_q_vec(in_q), .out_valid(out_valid[mode]),
      .out_ready(1'b1), .out_meta(), .out_i_vec(out_i[mode]), .out_q_vec(out_q[mode])
    );

    always @(posedge clk) begin
      if (rst_n && measuring && dut.g_lane[0].u_dpd.pipe_ce &&
          dut.g_lane[0].u_dpd.data_active)
        data_updates[mode]++;
    end

    for (genvar lane = 0; lane < LANES; lane++) begin : g_activity
      // Same sample and arithmetic-Q register set in each elaboration.
      // The statistic excludes combinational glitches, clocks and extra controls.
      logic [MONITORED_BITS-1:0] state_bits, previous, changed;
      always @(posedge clk) begin
        #1;
        state_bits = {
          dut.g_lane[lane].u_dpd.i_sq_s1[0], dut.g_lane[lane].u_dpd.q_sq_s1[0],
          dut.g_lane[lane].u_dpd.r2_s2[0], dut.g_lane[lane].u_dpd.r4_s3[0],
          dut.g_lane[lane].u_dpd.c3r_r2_s3[0], dut.g_lane[lane].u_dpd.c3i_r2_s3[0],
          dut.g_lane[lane].u_dpd.c5r_r4_s4[0], dut.g_lane[lane].u_dpd.c5i_r4_s4[0],
          dut.g_lane[lane].u_dpd.i_gr_s7[0], dut.g_lane[lane].u_dpd.q_gi_s7[0],
          dut.g_lane[lane].u_dpd.i_gi_s7[0], dut.g_lane[lane].u_dpd.q_gr_s7[0],
          dut.g_lane[lane].u_dpd.i_s6[0], dut.g_lane[lane].u_dpd.q_s6[0],
          dut.g_lane[lane].u_dpd.i_squared_operand[0], dut.g_lane[lane].u_dpd.q_squared_operand[0]
        };
        changed = state_bits ^ previous;
        if (rst_n && measuring)
          toggles[mode][lane] += $countones(changed);
        previous = state_bits;
      end
    end
  end

  always @(posedge clk) begin
    if (rst_n && measuring) begin
      if (in_ready !== '1 || out_valid !== {5{out_valid[0]}})
        $fatal(1, "Burst ready or latency differs cycle=%0d", cycle);
      if (in_valid && in_ready[0]) begin
        if (accepted == 0) first_cycle = cycle;
        last_input = cycle;
        accepted++;
      end
      if (!in_valid && g_mode[1].dut.g_lane[0].u_dpd.valid_pipe == '0)
        empty_cycles++;
      if (out_valid[0]) begin
        if (emitted == WORDS) $fatal(1, "Unexpected additional output");
        for (int mode = 0; mode < 5; mode++) begin
          if ({out_i[mode], out_q[mode]} !== {i_gold[emitted], q_gold[emitted]})
            $fatal(1, "Independent oracle mismatch scene=%s mode=%0d word=%0d", scene, mode, emitted);
        end
        if (emitted == 0) first_output = cycle;
        last_output = cycle;
        emitted++;
      end
      cycle++;
    end
  end

  task automatic drive(input bit valid, input int word_index);
    @(negedge clk);
    in_valid = valid;
    if (valid) begin
      in_i = i_mem[word_index];
      in_q = q_mem[word_index];
    end
  endtask

  task automatic run_schedule(input int burst, input int gap);
    int total;
    @(negedge clk);
    rst_n = 0;
    in_valid = 0;
    in_i = 0;
    in_q = 0;
    accepted = 0;
    emitted = 0;
    cycle = 0;
    empty_cycles = 0;
    foreach (toggles[mode, lane]) toggles[mode][lane] = 0;
    foreach (data_updates[mode]) data_updates[mode] = 0;
    repeat (3) @(negedge clk);
    rst_n = 1;
    repeat (15) @(negedge clk);
    for (int word_index = 0; word_index < WORDS; word_index++) begin
      drive(1, word_index);
      measuring = 1;
      if ((word_index+1) % burst == 0)
        repeat (gap) drive(0, 0);
    end
    drive(0, 0);  // Observe the last scheduled gap cycle before checking the drain.
    while (emitted < WORDS) drive(0, 0);
    measuring = 0;
    if (accepted != WORDS || emitted != WORDS ||
        first_output - first_cycle != 11 || last_output - last_input != 11)
      $fatal(1, "Incomplete activity window accepted=%0d emitted=%0d first=%0d last=%0d",
             accepted, emitted, first_output-first_cycle, last_output-last_input);
    for (int mode = 0; mode < 5; mode++) begin
      total = 0;
      for (int lane = 0; lane < LANES; lane++) total += toggles[mode][lane];
      if (total <= 0) $fatal(1, "No monitored activity scene=%s mode=%0d", scene, mode);
      $display("V24_ACTIVITY scene=%s burst=%0d gap=%0d mode=%0d cycles=%0d accepted=%0d emitted=%0d empty=%0d first=%0d tail=%0d updates=%0d observed_toggles=%0d",
               scene, burst, gap, mode, cycle, accepted, emitted, empty_cycles,
               first_output-first_cycle, last_output-last_input, data_updates[mode], total);
    end
  endtask

  initial begin
    if (!$value$plusargs("VECTORS=%s", vectors) ||
        !$value$plusargs("COEFFICIENTS=%s", coefficient_file) ||
        !$value$plusargs("SCENE=%s", scene))
      $fatal(1, "VECTORS, COEFFICIENTS and SCENE are required");
    $readmemh(coefficient_file, coefficients);
    $readmemh({vectors, scene == "high_papr" ? "/stress_in_i.mem" : "/normal_in_i.mem"}, i_mem);
    $readmemh({vectors, scene == "high_papr" ? "/stress_in_q.mem" : "/normal_in_q.mem"}, q_mem);
    $readmemh({vectors, "/", scene, "_out_i.mem"}, i_gold);
    $readmemh({vectors, "/", scene, "_out_q.mem"}, q_gold);

    run_schedule(WORDS, 0);
    if (scene == "dense") begin
      for (int burst = 1; burst <= WORDS; burst *= 4) begin
        run_schedule(burst, burst);
        run_schedule(burst, burst*9);
      end
      for (int gap = 0; gap <= 16; gap++) run_schedule(1, gap);
      run_schedule(1, 32);
    end
    $display("V24_ACTIVITY_PASS scene=%s", scene);
    $finish;
  end

  initial begin
    #2_000_000;
    $fatal(1, "DPD activity watchdog");
  end
endmodule
