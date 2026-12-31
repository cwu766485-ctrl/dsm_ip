// Modular prefix composition and reset/stall equivalence on abstract valid tags.
module v21_formal_group32 (
    input logic clk, rst_n, advance, flush,
    input logic [16:0] prior0, prior1, prior2,
    input logic [16:0] x0, x1, x2, x3, x4, x5, x6, x7,
    input logic [7:0] tag
);
    wire [16:0] x[0:7] = '{x0,x1,x2,x3,x4,x5,x6,x7};
    wire [16:0] local_prefix[0:7];
    wire [16:0] serial_prefix[0:7];
    wire [16:0] prior = prior0 + prior1 + prior2;
    assign local_prefix[0] = x[0];
    assign serial_prefix[0] = prior + x[0];
    for(genvar lane=0;lane<8;lane++) begin:g_lane
        if(lane>0) begin
            assign local_prefix[lane] = local_prefix[lane-1] + x[lane];
            assign serial_prefix[lane] = serial_prefix[lane-1] + x[lane];
        end
        // prior0/1/2 are unrestricted group totals, selecting a prefix of up to 3 groups.
        a_prefix: assert property (@(posedge clk) serial_prefix[lane] == prior + local_prefix[lane]);
    end
    logic [7:0] a0[0:31],g8_first[0:1],g8_rest[0:29],k4_first[0:7],k4_rest[0:23];
    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            for(int n=0;n<32;n++) a0[n]<=0;
            for(int n=0;n<2;n++) g8_first[n]<=0;
            for(int n=0;n<30;n++) g8_rest[n]<=0;
            for(int n=0;n<8;n++) k4_first[n]<=0;
            for(int n=0;n<24;n++) k4_rest[n]<=0;
        end else if(flush) begin
            for(int n=0;n<32;n++) a0[n]<=0;
            for(int n=0;n<2;n++) g8_first[n]<=0;
            for(int n=0;n<30;n++) g8_rest[n]<=0;
            for(int n=0;n<8;n++) k4_first[n]<=0;
            for(int n=0;n<24;n++) k4_rest[n]<=0;
        end else if(advance) begin
            a0[0]<=tag;for(int n=1;n<32;n++) a0[n]<=a0[n-1];
            g8_first[0]<=tag;g8_first[1]<=g8_first[0];g8_rest[0]<=g8_first[1];for(int n=1;n<30;n++) g8_rest[n]<=g8_rest[n-1];
            k4_first[0]<=tag;for(int n=1;n<8;n++) k4_first[n]<=k4_first[n-1];k4_rest[0]<=k4_first[7];for(int n=1;n<24;n++) k4_rest[n]<=k4_rest[n-1];
        end
    end
    a_tag: assert property(@(posedge clk) disable iff(!rst_n) a0[31]==g8_rest[29] && a0[31]==k4_rest[23]);
    a_flush: assert property(@(posedge clk) disable iff(!rst_n) flush |=> a0[31]==0 && g8_rest[29]==0 && k4_rest[23]==0);
    a_stall: assert property(@(posedge clk) disable iff(!rst_n) !advance && !flush |=> $stable(a0[31]) && $stable(g8_rest[29]) && $stable(k4_rest[23]));
    c_restart: cover property(@(posedge clk) rst_n && a0[31]!=0 ##1 flush ##1 a0[31]==0);
    c_stall: cover property(@(posedge clk) rst_n && a0[31]!=0 && !advance && !flush ##1 a0[31]!=0 && advance);
endmodule
