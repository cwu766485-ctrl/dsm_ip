`default_nettype none
module rseq (input wire logic clk, arst_n, output logic rst_n);
  logic [1:0] q; always_ff @(posedge clk) begin q <= {q[0], arst_n}; rst_n <= q[1]; end
endmodule
// SYNC_RST: synchronizer flops have async reset; SRC_RST: source flops have async reset
module rs_top #(parameter bit SYNC_RST = 1, parameter bit SRC_RST = 1, parameter int N = 2)
 (input wire logic ca, cb, arst_n, input wire logic [N-1:0] din, output logic [N-1:0] dout);
  logic ra, rb; logic [N-1:0] src, s1, s2;
  rseq ua (.clk(ca), .arst_n, .rst_n(ra));
  rseq ub (.clk(cb), .arst_n, .rst_n(rb));
  for (genvar i = 0; i < N; i++) begin : g
    if (SRC_RST) begin : g_sr
      always_ff @(posedge ca or negedge ra) if (!ra) src[i] <= 0; else src[i] <= din[i];
    end else begin : g_snr
      always_ff @(posedge ca) src[i] <= din[i];
    end
    if (SYNC_RST) begin : g_yr
      always_ff @(posedge cb or negedge rb) if (!rb) begin s1[i] <= 0; s2[i] <= 0; end else begin s1[i] <= src[i]; s2[i] <= s1[i]; end
    end else begin : g_ynr
      always_ff @(posedge cb) begin s1[i] <= src[i]; s2[i] <= s1[i]; end
    end
  end
  assign dout = s2;
endmodule
module rs_a (input wire logic ca, cb, arst_n, input wire logic [1:0] din, output logic [1:0] dout); rs_top #(1,1,2) u(.*); endmodule
module rs_b (input wire logic ca, cb, arst_n, input wire logic [1:0] din, output logic [1:0] dout); rs_top #(0,1,2) u(.*); endmodule
module rs_c (input wire logic ca, cb, arst_n, input wire logic [1:0] din, output logic [1:0] dout); rs_top #(1,0,2) u(.*); endmodule
module rs_d (input wire logic ca, cb, arst_n, input wire logic [0:0] din, output logic [0:0] dout); rs_top #(1,1,1) u(.*); endmodule
`default_nettype wire
