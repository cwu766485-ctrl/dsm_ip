//------------------------------------------------------------------------------
// High-speed pipelined 32-sample-per-clock MASH 1-1 Cartesian product output
// adapter (V1.5 Round 7 recovery of FPGA timing-closed Firmansyah L=32 core).
//
// Preserves the exact four-plane [-3, -1, +1, +3] Digital/RF interface contract
// and port signature of tid32_mash11_weighted_pa_tx while replacing the legacy
// 32-step combinational unrolling (archived in tid32_mash11_weighted_pa_tx_unrolled.sv)
// with:
//   1. thermo5_mash11_core (two-stage Firmansyah L=32 pipelined TIDSM, 6-cycle latency)
//   2. Credit-governed 16-entry backpressure FIFO (exact 1:1 word conservation)
//   3. thermo5_mash_fourplane_encoder (lossless 4-plane [-3,-1,+1,+3] Fs/4 encoder)
//------------------------------------------------------------------------------
`timescale 1ns/1ps
`default_nettype none

module tid32_mash11_weighted_pa_tx #(
  parameter int W = 16,
  parameter int CHANNELS = 32,
  parameter int ACC_W = 18,
  parameter int IN_SHIFT = 0,
  parameter bit SATURATE = 1'b1
) (
  input  wire logic                         clk,
  input  wire logic                         rst_n,
  input  wire logic                         in_valid,
  output wire logic                         in_ready,
  input  wire logic signed [CHANNELS*W-1:0] in_i_vec,
  input  wire logic signed [CHANNELS*W-1:0] in_q_vec,
  output wire logic [3:0]                   pa_valid,
  output wire logic [2*CHANNELS-1:0]        pa_data [0:3],
  input  wire logic [3:0]                   pa_ready
);
  localparam int FIFO_DEPTH = 16;
  localparam int PTR_W = $clog2(FIFO_DEPTH);
  localparam int CNT_W = $clog2(FIFO_DEPTH + 1);
  // Reserve output capacity for every accepted word across the 6-cycle core
  // pipeline, the 16-entry FIFO, and the 1-cycle encoder output register.
  localparam int STORAGE_CAPACITY = FIFO_DEPTH + 1;

  wire logic all_pa_ready = &pa_ready;
  logic [CNT_W-1:0] fifo_count_q;
  logic [3:0]       core_pending_q;
  logic [PTR_W-1:0] wr_ptr_q, rd_ptr_q;
  logic [2*CHANNELS-1:0] s1_fifo [0:FIFO_DEPTH-1];
  logic [2*CHANNELS-1:0] s2_fifo [0:FIFO_DEPTH-1];

  wire logic core_valid;
  wire logic [2*CHANNELS-1:0] core_s1, core_s2;
  wire logic encoder_in_ready, encoder_valid;

  wire logic [CNT_W:0] reserved_slots =
      {{1'b0}, fifo_count_q} + {{(CNT_W+1-4){1'b0}}, core_pending_q} +
      {{CNT_W{1'b0}}, encoder_valid};

  assign in_ready = (reserved_slots < STORAGE_CAPACITY[CNT_W:0]);

  wire logic core_in_valid = in_valid && in_ready;
  wire logic fifo_has_data = (fifo_count_q != '0);
  // Bypass the FIFO when empty and encoder is ready to keep steady-state
  // latency minimal (7 cycles) while preserving exact backpressure safety.
  wire logic enc_in_valid  = fifo_has_data || core_valid;
  wire logic [2*CHANNELS-1:0] enc_in_s1 = fifo_has_data ? s1_fifo[rd_ptr_q] : core_s1;
  wire logic [2*CHANNELS-1:0] enc_in_s2 = fifo_has_data ? s2_fifo[rd_ptr_q] : core_s2;
  wire logic fifo_pop      = fifo_has_data && encoder_in_ready;
  wire logic fifo_push     = core_valid && (fifo_has_data || !encoder_in_ready);

  thermo5_mash11_core #(
    .W(W), .CHANNELS(CHANNELS), .USE_ACCUMULATOR_RESIDUE(1'b1)
  ) u_mash_core (
    .clk(clk), .rst_n(rst_n),
    .in_valid(core_in_valid), .in_ready(),
    .in_i_poly_vec(in_i_vec), .in_q_poly_vec(in_q_vec),
    .pa_valid(core_valid), .pa_stage1_data(core_s1), .pa_stage2_data(core_s2)
  );

  thermo5_mash_fourplane_encoder #(.CHANNELS(CHANNELS)) u_fourplane_encoder (
    .clk(clk), .rst_n(rst_n),
    .in_valid(enc_in_valid), .in_ready(encoder_in_ready),
    .in_stage1_data(enc_in_s1), .in_stage2_data(enc_in_s2),
    .out_valid(encoder_valid), .out_ready(all_pa_ready),
    .out_pa_data(pa_data)
  );

  assign pa_valid = {4{encoder_valid}};

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      fifo_count_q   <= '0;
      core_pending_q <= '0;
      wr_ptr_q       <= '0;
      rd_ptr_q       <= '0;
    end else begin
      if (fifo_push) begin
        s1_fifo[wr_ptr_q] <= core_s1;
        s2_fifo[wr_ptr_q] <= core_s2;
        wr_ptr_q          <= wr_ptr_q + {{(PTR_W-1){1'b0}}, 1'b1};
      end
      if (fifo_pop) begin
        rd_ptr_q <= rd_ptr_q + {{(PTR_W-1){1'b0}}, 1'b1};
      end
      case ({fifo_push, fifo_pop})
        2'b10:   fifo_count_q <= fifo_count_q + {{(CNT_W-1){1'b0}}, 1'b1};
        2'b01:   fifo_count_q <= fifo_count_q - {{(CNT_W-1){1'b0}}, 1'b1};
        default: fifo_count_q <= fifo_count_q;
      endcase
      case ({core_in_valid, core_valid})
        2'b10:   core_pending_q <= core_pending_q + 4'd1;
        2'b01:   core_pending_q <= core_pending_q - 4'd1;
        default: core_pending_q <= core_pending_q;
      endcase
    end
  end
endmodule

`default_nettype wire
