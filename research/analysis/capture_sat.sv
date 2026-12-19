module phase0_sat_capture #(parameter W=16, L=32)(
  input logic clk, rst_n, in_valid, in_ready,
  input logic signed [L*W-1:0] in_i_poly_vec, in_q_poly_vec
);
  integer fd;
  string path;
  initial begin
    if (!$value$plusargs("CAPTURE=%s", path)) $fatal(1,"CAPTURE required");
    fd=$fopen(path,"w");
    if (!fd) $fatal(1,"capture open failed");
  end
  always @(posedge clk) if (rst_n && in_valid && in_ready) begin
    if ($isunknown({in_i_poly_vec,in_q_poly_vec})) $fatal(1,"unknown sat sample");
    for (int k=0;k<L;k++)
      $fdisplay(fd,"%0d,%0d",$signed(in_i_poly_vec[k*W+:W]),$signed(in_q_poly_vec[k*W+:W]));
  end
  final $fclose(fd);
endmodule
bind tid32_thermo5_fs4_multipa_tx phase0_sat_capture #(.W(W),.L(CHANNELS)) phase0_capture (.*);
