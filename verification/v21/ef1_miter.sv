`timescale 1ns/1ps
module ef1_miter;
  localparam int STEP = 7168;
  bit clk = 0;
  initial forever begin
    for(int k=0;k<7;k++) begin #(k<5?2.286:2.285) clk=~clk; end
  end
  logic rst_n = 0, in_valid = 0;
  logic [511:0] i_vec = 0, q_vec = 0;
  logic [3:0] pa_ready = 0;
  wire [3:0] ready;
  wire [3:0] valid [4];
  wire [63:0] data [4][4];
  for (genvar v=0; v<4; v++) begin : g_variant
    tid32_thermo5_fs4_multipa_tx #(.W(16), .CHANNELS(32), .STEP(STEP),
       .TIDSM_ORDER(1), .EF1_IMPL(v)) dut (
      .clk(clk), .rst_n(rst_n), .in_valid(in_valid), .in_ready(ready[v]),
      .in_i_poly_vec(i_vec), .in_q_poly_vec(q_vec), .pa_ready(pa_ready),
      .pa_valid(valid[v]), .pa_data(data[v]));
  end
  typedef logic [255:0] word_t;
  word_t expected[$];
  int rem_state[4][2];
  int accepted, consumed, fill, discarded, epoch, cycles, checked, saturation_checks;
  int fill_left = 32;
  int seed;
  logic prior_stall;
  word_t prior_output;
  function automatic int clip(input int x);
    if (x < 0) return 0;
    if (x > 65535) return 65535;
    return x;
  endfunction
  function automatic word_t serial_word(input logic [511:0] iv,qv);
    word_t result = '0;
    int sample, sum, z;
    for(int b=0;b<4;b++) begin
      for(int a=0;a<2;a++) begin
        for(int l=0;l<32;l++) begin
          sample = a==0 ? int'($signed(iv[16*l+:16])) : int'($signed(qv[16*l+:16]));
          z = clip(sample+(3-2*b)*STEP+32768);
          sum = rem_state[b][a]+z;
          result[64*b+2*l+a] = (sum>=65536) ^ ((l%2)!=a);
          rem_state[b][a] = sum%65536;
        end
      end
    end
    return result;
  endfunction
  task automatic fail(input string reason);
    $display("FIRST_DIFF epoch=%0d cycle=%0d accepted=%0d consumed=%0d ready=%b valid=%b mask=%b reason=%s",epoch,cycles,accepted,consumed,ready,valid[0],pa_ready,reason);
    $fatal(1,"%s",reason);
  endtask
  always @(negedge rst_n) begin
    discarded += expected.size(); expected.delete();
    foreach (rem_state[b,a]) rem_state[b][a]=0;
    epoch++; fill_left=32; prior_stall=0;
  end
  always @(posedge clk) begin : monitor
    word_t want, got;
    cycles++;
    if(rst_n) begin
      if(ready !== {4{ready[0]}}) fail("ready differs");
      for(int v=0;v<4;v++) begin
        if(valid[v] !== valid[0]) fail($sformatf("valid differs variant=%0d",v));
        if(valid[v] !== 4'h0 && valid[v] !== 4'hf) fail("plane atomicity");
        for(int b=0;b<4;b++) begin
          if(data[v][b] !== data[0][b]) fail($sformatf("data differs variant=%0d plane=%0d expected=%h got=%h",v,b,data[0][b],data[v][b]));
          if(valid[v][b] && $isunknown(data[v][b])) fail("unknown valid data");
        end
      end
      if(prior_stall) begin
        if(valid[0]!==4'hf) fail("valid changed under backpressure");
        for(int b=0;b<4;b++) if(data[0][b]!==prior_output[64*b+:64]) fail("output changed under backpressure");
      end
      prior_stall=(&valid[0]) && !(&pa_ready);
      for(int b=0;b<4;b++) prior_output[64*b+:64]=data[0][b];
      if(in_valid && ready[0]) begin expected.push_back(serial_word(i_vec,q_vec)); accepted++; end
      if((&valid[0]) && (&pa_ready)) begin
        if(fill_left>0) begin want={4{64'h6666666666666666}}; fill_left--; fill++; end
        else begin
          if(expected.size()==0) fail("unexpected output");
          want=expected.pop_front(); consumed++;
        end
        for(int b=0;b<4;b++) got[64*b+:64]=data[0][b];
        if(got !== want) fail($sformatf("serial oracle expected=%h got=%h",want,got));
        checked+=256;
      end
    end
  end
  task automatic reset_dut;
    @(negedge clk); rst_n=0; in_valid=0; pa_ready=0;
    repeat(3) @(negedge clk); rst_n=1;
  endtask
  task automatic send_word(input int index, input bit exhaustive);
    @(negedge clk);
    for(int l=0;l<32;l++) begin
      i_vec[l*16+:16]=exhaustive ? 16'(index*32+l-32768) : 16'($urandom);
      q_vec[l*16+:16]=exhaustive ? ~i_vec[l*16+:16] : 16'($urandom);
    end
    in_valid=1; pa_ready=4'hf;
    if(exhaustive) begin
      #0.001;
      for(int b=0;b<4;b++) for(int l=0;l<32;l++) begin
        int expected_sat;
        expected_sat=clip(int'($signed(i_vec[l*16+:16]))+(3-2*b)*STEP+32768)-32768;
        // The real A0 wrapper implements the frozen saturation function.
        case(b)
          0: if(g_variant[0].dut.i_vec[0][l*16+:16] !== 16'(expected_sat)) fail("saturation plane0");
          1: if(g_variant[0].dut.i_vec[1][l*16+:16] !== 16'(expected_sat)) fail("saturation plane1");
          2: if(g_variant[0].dut.i_vec[2][l*16+:16] !== 16'(expected_sat)) fail("saturation plane2");
          3: if(g_variant[0].dut.i_vec[3][l*16+:16] !== 16'(expected_sat)) fail("saturation plane3");
        endcase
        saturation_checks++;
      end
    end
    do @(posedge clk); while(!ready[0]);
  endtask
  task automatic stalled_source(input int n, input logic [3:0] mask);
    // The bridge is already occupied. Hold the next valid input word until
    // the shared ready actually permits its acceptance.
    @(negedge clk);
    in_valid=1; pa_ready=mask;
    for(int l=0;l<32;l++) begin
      i_vec[l*16+:16]=16'($urandom);q_vec[l*16+:16]=16'($urandom);
    end
    repeat(n) begin
      @(posedge clk);
      if(ready[0]) fail("full bridge unexpectedly accepted stalled source");
    end
    @(negedge clk);pa_ready=15;
    do @(posedge clk);while(!ready[0]);
  endtask
  task automatic gap(input int n, input logic [3:0] mask);
    @(negedge clk); in_valid=0; pa_ready=mask;
    repeat(n) @(negedge clk);
  endtask
  initial begin
    int length_list[17]='{1,2,7,8,15,16,23,24,29,30,31,32,33,34,63,64,65};
    int stalls[8]='{1,2,7,31,32,33,64,257};
    if(!$value$plusargs("SEED=%d",seed)) seed=2101;
    void'($urandom(seed));
    reset_dut();
    for(int j=0;j<2048;j++) send_word(j,1);
    repeat(40) send_word(0,0);
    for(int mask=0;mask<15;mask++) begin
      stalled_source(stalls[mask%8],4'(mask));
    end
    gap(4,15);
    for(int n=0;n<17;n++) begin
      reset_dut();
      repeat(length_list[n]) send_word(0,0);
      gap(stalls[n%8],4'(n%16));
      repeat(40) send_word(0,0);
      gap(4,15);
      if(expected.size()>32) fail("short packet tail not observed");
    end
    reset_dut();
    for(int j=0;j<4096;j++) begin
      send_word(j,0);
      if(j%19==0) gap(stalls[j%8],4'(j%16));
      if(j%997==996) begin gap(7,0);reset_dut();end
    end
    repeat(40) send_word(0,0);
    gap(8,15);
    if(accepted!=consumed+discarded+expected.size()) fail("tag accounting");
    $display("V21_MITER_PASS accepted=%0d payload=%0d fill=%0d discarded=%0d inflight=%0d compared_bits=%0d saturation=%0d cycles=%0d",accepted,consumed,fill,discarded,expected.size(),checked,saturation_checks,cycles);
    $finish;
  end
endmodule
