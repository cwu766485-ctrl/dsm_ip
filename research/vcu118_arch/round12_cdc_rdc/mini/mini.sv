`default_nettype none
// Per-domain reset sequencer: synchronous freeze first, internal reset later.
module rst_seq #(parameter int HOLD = 4) (
  input  wire logic clk, input wire logic arst_n,
  output wire logic freeze_n, output wire logic rst_n);
  (* ASYNC_REG = "TRUE" *) logic [1:0] req_q;  // samples reset as data, no async pin
  logic [2:0] cnt_q; logic frz_q, rst_q;
  always_ff @(posedge clk) begin
    req_q <= {req_q[0], arst_n};
    if (!req_q[1]) begin
      frz_q <= 1'b0;
      if (cnt_q != HOLD[2:0]) cnt_q <= cnt_q + 3'd1; else rst_q <= 1'b0;
    end else begin
      cnt_q <= '0; rst_q <= 1'b1;
      frz_q <= rst_q;          // release freeze one cycle after internal reset
    end
  end
  assign freeze_n = frz_q; assign rst_n = rst_q;
endmodule

module mini_a0 (input wire logic clk, arst_n, in_v, input wire logic [7:0] d,
                output logic [7:0] q, output logic v);
  logic cnt_q; logic [7:0] pay_q;
  always_ff @(posedge clk or negedge arst_n) if (!arst_n) cnt_q <= 0; else cnt_q <= in_v;
  always_ff @(posedge clk) if (cnt_q) pay_q <= d;
  assign q = pay_q; assign v = cnt_q;
endmodule

module mini_a1 (input wire logic clk, arst_n, in_v, input wire logic [7:0] d,
                output logic [7:0] q, output logic v);
  logic frz_n, rst_n, cnt_q; logic [7:0] pay_q;
  rst_seq u_seq (.clk, .arst_n, .freeze_n(frz_n), .rst_n);
  always_ff @(posedge clk or negedge rst_n) if (!rst_n) cnt_q <= 0; else cnt_q <= in_v;
  always_ff @(posedge clk) if (frz_n && cnt_q) pay_q <= d;
  assign q = pay_q; assign v = cnt_q;
endmodule

module mini_b (input wire logic clk, arst_n, in_v, input wire logic [7:0] d,
               output logic [7:0] q, output logic v);
  logic frz_n, rst_n, cnt_q; logic [7:0] pay_q;
  rst_seq u_seq (.clk, .arst_n, .freeze_n(frz_n), .rst_n);
  always_ff @(posedge clk) if (!rst_n) cnt_q <= 0; else cnt_q <= in_v;
  always_ff @(posedge clk) if (cnt_q) pay_q <= d;
  assign q = pay_q; assign v = cnt_q;
endmodule
`default_nettype wire
module mini_a3 (input wire logic clk, arst_n, in_v, input wire logic [7:0] d,
                input wire logic [1:0] ra, output logic [7:0] q, output logic v);
  logic frz_n, rst_n, cnt_q; logic [1:0] wa_q; logic [7:0] s1_q, s2_q; logic [7:0] mem [0:3];
  rst_seq u_seq (.clk, .arst_n, .freeze_n(frz_n), .rst_n);
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin cnt_q <= 0; wa_q <= 0; end else begin cnt_q <= in_v; wa_q <= wa_q + in_v; end
  wire ce = frz_n && (cnt_q || !v);
  always_ff @(posedge clk) if (ce) begin s1_q <= d ^ {8{cnt_q}}; s2_q <= s1_q + {7'd0, wa_q[0]}; end
  always_ff @(posedge clk) if (frz_n && in_v) mem[wa_q] <= s2_q;
  assign q = mem[ra]; assign v = cnt_q;
endmodule
// Upstream stage whose valid depends combinationally on downstream ready.
module mini_up (input wire logic clk, rst_n, frz_n, in_v, input wire logic [7:0] d,
                output wire logic v, input wire logic rdy, output logic [7:0] q);
  logic s_q;
  always_ff @(posedge clk or negedge rst_n) if (!rst_n) s_q <= 0; else if (rdy || !s_q) s_q <= in_v;
  always_ff @(posedge clk) if (frz_n && (rdy || !s_q)) q <= d;
  assign v = s_q;
endmodule
module mini_fifo #(parameter bit LAST_GATE = 0) (input wire logic clk, rst_n, frz_n, in_v,
                input wire logic [7:0] d, output wire logic rdy, output logic [7:0] q);
  logic [1:0] cnt_q; logic wp_q; logic [7:0] mem [0:1];
  assign rdy = (cnt_q != 2) && frz_n;
  wire push = in_v && rdy;
  wire store = LAST_GATE ? (push && frz_n) : push;
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin cnt_q <= 0; wp_q <= 0; end
    else begin if (store) mem[wp_q] <= d; if (push) begin wp_q <= ~wp_q; cnt_q <= cnt_q + 1; end end
  assign q = mem[0];
endmodule
module mini_a4 #(parameter bit LAST_GATE = 0) (input wire logic clk, arst_n, in_v, input wire logic [7:0] d, output logic [7:0] q);
  logic frz_n, rst_n, v, rdy; logic [7:0] uq;
  rst_seq u_seq (.clk, .arst_n, .freeze_n(frz_n), .rst_n);
  mini_up u_up (.clk, .rst_n, .frz_n, .in_v, .d, .v, .rdy, .q(uq));
  mini_fifo #(.LAST_GATE(LAST_GATE)) u_f (.clk, .rst_n, .frz_n, .in_v(v), .d(uq), .rdy, .q);
endmodule
module mini_a5 (input wire logic clk, arst_n, in_v, input wire logic [7:0] d, output logic [7:0] q);
  mini_a4 #(.LAST_GATE(1)) u (.*);
endmodule
module mini_fifo2 (input wire logic clk, rst_n, frz_n, in_v,
                input wire logic [7:0] d, output wire logic rdy, output logic [7:0] q);
  logic [1:0] cnt_q; logic wp_q; logic [7:0] mem [0:1];
  assign rdy = (cnt_q != 2) && frz_n;
  wire push = in_v && rdy;
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin cnt_q <= 0; wp_q <= 0; end
    else if (push) begin wp_q <= ~wp_q; cnt_q <= cnt_q + 1; end
  always_ff @(posedge clk) if (push && frz_n) mem[wp_q] <= d;   // reset-less bank, separate block
  assign q = mem[0];
endmodule
module mini_a6 (input wire logic clk, arst_n, in_v, input wire logic [7:0] d, output logic [7:0] q);
  logic frz_n, rst_n, v, rdy; logic [7:0] uq;
  rst_seq u_seq (.clk, .arst_n, .freeze_n(frz_n), .rst_n);
  mini_up u_up (.clk, .rst_n, .frz_n, .in_v, .d, .v, .rdy, .q(uq));
  mini_fifo2 u_f (.clk, .rst_n, .frz_n, .in_v(v), .d(uq), .rdy, .q);
endmodule
module mini_fifo3 #(parameter bit RDY_FRZ = 1, parameter bit XOR_PTR = 0)
               (input wire logic clk, rst_n, frz_n, in_v,
                input wire logic [7:0] d, output wire logic rdy, output logic [7:0] q);
  logic [1:0] cnt_q; logic wp_q; logic [7:0] mem [0:1];
  assign rdy = (cnt_q != 2) && (RDY_FRZ ? frz_n : 1'b1);
  wire push = in_v && rdy;
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin cnt_q <= 0; wp_q <= 0; end
    else begin
      if (XOR_PTR) wp_q <= wp_q ^ push; else if (push) wp_q <= ~wp_q;
      if (push) cnt_q <= cnt_q + 1;
    end
  always_ff @(posedge clk) if (push && frz_n) mem[wp_q] <= d;
  assign q = mem[0];
endmodule
module mini_a7 (input wire logic clk, arst_n, in_v, input wire logic [7:0] d, output logic [7:0] q);
  logic frz_n, rst_n, v, rdy; logic [7:0] uq;
  rst_seq u_seq (.clk, .arst_n, .freeze_n(frz_n), .rst_n);
  mini_up u_up (.clk, .rst_n, .frz_n, .in_v, .d, .v, .rdy, .q(uq));
  mini_fifo3 #(.RDY_FRZ(0)) u_f (.clk, .rst_n, .frz_n, .in_v(v), .d(uq), .rdy, .q);
endmodule
module mini_a8 (input wire logic clk, arst_n, in_v, input wire logic [7:0] d, output logic [7:0] q);
  logic frz_n, rst_n, v, rdy; logic [7:0] uq;
  rst_seq u_seq (.clk, .arst_n, .freeze_n(frz_n), .rst_n);
  mini_up u_up (.clk, .rst_n, .frz_n, .in_v, .d, .v, .rdy, .q(uq));
  mini_fifo3 #(.XOR_PTR(1)) u_f (.clk, .rst_n, .frz_n, .in_v(v), .d(uq), .rdy, .q);
endmodule
module mini_fifo4 #(parameter int AW = 1, parameter bit QUAL_ADDR = 1)
               (input wire logic clk, rst_n, frz_n, in_v,
                input wire logic [7:0] d, output wire logic rdy, output logic [7:0] q);
  logic [AW:0] cnt_q; logic [AW-1:0] wp_q; logic [7:0] mem [0:(1<<AW)-1];
  assign rdy = (cnt_q != (1<<AW)) && frz_n;
  wire push = in_v && rdy;
  wire [AW-1:0] wa = QUAL_ADDR ? (wp_q & {AW{frz_n}}) : wp_q;
  always_ff @(posedge clk or negedge rst_n)
    if (!rst_n) begin cnt_q <= 0; wp_q <= 0; end
    else if (push) begin wp_q <= wp_q + 1'b1; cnt_q <= cnt_q + 1'b1; end
  always_ff @(posedge clk) if (push && frz_n) mem[wa] <= d;
  assign q = mem[0];
endmodule
module mini_a9 (input wire logic clk, arst_n, in_v, input wire logic [7:0] d, output logic [7:0] q);
  logic frz_n, rst_n, v, rdy; logic [7:0] uq;
  rst_seq u_seq (.clk, .arst_n, .freeze_n(frz_n), .rst_n);
  mini_up u_up (.clk, .rst_n, .frz_n, .in_v, .d, .v, .rdy, .q(uq));
  mini_fifo4 #(.AW(1), .QUAL_ADDR(1)) u_f (.clk, .rst_n, .frz_n, .in_v(v), .d(uq), .rdy, .q);
endmodule
module mini_a10 (input wire logic clk, arst_n, in_v, input wire logic [7:0] d, output logic [7:0] q);
  logic frz_n, rst_n, v, rdy; logic [7:0] uq;
  rst_seq u_seq (.clk, .arst_n, .freeze_n(frz_n), .rst_n);
  mini_up u_up (.clk, .rst_n, .frz_n, .in_v, .d, .v, .rdy, .q(uq));
  mini_fifo4 #(.AW(2), .QUAL_ADDR(0)) u_f (.clk, .rst_n, .frz_n, .in_v(v), .d(uq), .rdy, .q);
endmodule
