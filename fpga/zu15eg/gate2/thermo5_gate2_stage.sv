`timescale 1ns/1ps
module thermo5_gate2_stage #(
  parameter int ADDR_W = 12
) (
  input wire clk, reset_n, release_packet,
  input wire [511:0] dma_data,
  input wire [63:0] dma_keep,
  input wire dma_valid, dma_last,
  output wire dma_ready,
  output wire [447:0] iq,
  output wire [15:0] gain,
  output wire start, last, valid,
  input wire ready,
  output logic staged, packet_fault,
  output logic [31:0] transfers_gray
);
  localparam int DEPTH = 1 << ADDR_W;
  typedef enum logic [1:0] {FILL, WAIT_RUN, SEND, DISCARD} state_t;
  state_t state;
  (* ram_style = "block" *) logic [465:0] memory [0:DEPTH-1];
  logic [465:0] head;
  logic [ADDR_W-1:0] write_at, read_at;
  logic [31:0] transfers;
  wire [31:0] next_transfers = transfers + 1'b1;
  wire incoming = dma_valid && dma_ready;
  wire outgoing = valid && ready;
  wire bad_beat = dma_keep != 64'hffff_ffff_ffff_ffff ||
                  |dma_data[511:465] ||
                  (write_at == 0 && !dma_data[464]) ||
                  (dma_data[464] && write_at[1:0] != 0) ||
                  (dma_last && write_at[1:0] != 3) ||
                  (!dma_last && (&write_at));

  assign dma_ready = reset_n && (state == FILL || state == DISCARD);
  assign valid = reset_n && state == SEND;
  assign {last, start, gain, iq} = head;

  // Reading the next address on transfer sustains one beat per AXIS cycle.
  wire [ADDR_W-1:0] next_read = outgoing && !last ? read_at + 1'b1 : read_at;
  always_ff @(posedge clk) begin
    if (incoming && state == FILL)
      memory[write_at] <= {dma_last, dma_data[464:0]};
    if (state == WAIT_RUN || outgoing)
      head <= memory[next_read];
  end

  always_ff @(posedge clk) begin
    if (!reset_n) begin
      state <= FILL;
      write_at <= 0;
      read_at <= 0;
      staged <= 0;
      packet_fault <= 0;
      transfers <= 0;
      transfers_gray <= 0;
    end else begin
      case (state)
        FILL: if (incoming) begin
          if (bad_beat) begin
            packet_fault <= 1;
            state <= DISCARD;
          end else if (dma_last) begin
            state <= WAIT_RUN;
            staged <= 1;
          end else begin
            write_at <= write_at + 1'b1;
          end
        end
        WAIT_RUN: if (release_packet) state <= SEND;
        SEND: if (outgoing) begin
          transfers <= next_transfers;
          transfers_gray <= (next_transfers >> 1) ^ next_transfers;
          read_at <= next_read;
          if (last) begin
            state <= FILL;
            staged <= 0;
            write_at <= 0;
            read_at <= 0;
          end
        end
        DISCARD: begin end
        default: state <= DISCARD;
      endcase
    end
  end
endmodule
