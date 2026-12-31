module v21_formal_components(input logic clk,rst_n,advance,input logic [16:0] a,b,c,d,e,f,g,h,input logic [7:0] word_tag);
 logic [16:0] l0,l1,l2,l3,l4,l5,l6,l7,serial,grouped;
 assign l0=a;assign l1=l0+b;assign l2=l1+c;assign l3=l2+d;assign l4=l3+e;assign l5=l4+f;assign l6=l5+g;assign l7=l6+h;
 assign serial=l7;assign grouped=(a+b+c+d)+(e+f+g+h);
 a_group_mod: assert property(@(posedge clk) serial==grouped);
 a_group_offsets: assert property(@(posedge clk) (l3+e+f)==((a+b+c+d)+(e+f)));
 logic [7:0] original[0:31],g8_w[0:1],g8_n[0:29],k4_w[0:7],k4_n[0:23];
 always_ff @(posedge clk or negedge rst_n) begin
  if(!rst_n) begin
   for(int i=0;i<32;i++)original[i]<=0;
   for(int i=0;i<2;i++)g8_w[i]<=0;
   for(int i=0;i<30;i++)g8_n[i]<=0;
   for(int i=0;i<8;i++)k4_w[i]<=0;
   for(int i=0;i<24;i++)k4_n[i]<=0;
  end else if(advance) begin
   original[0]<=word_tag;for(int i=1;i<32;i++)original[i]<=original[i-1];
   g8_w[0]<=word_tag;g8_w[1]<=g8_w[0];g8_n[0]<=g8_w[1];for(int i=1;i<30;i++)g8_n[i]<=g8_n[i-1];
   k4_w[0]<=word_tag;for(int i=1;i<8;i++)k4_w[i]<=k4_w[i-1];k4_n[0]<=k4_w[7];for(int i=1;i<24;i++)k4_n[i]<=k4_n[i-1];
  end
 end
 a_g8_tag: assert property(@(posedge clk) disable iff(!rst_n) original[31]==g8_n[29]);
 a_k4_tag: assert property(@(posedge clk) disable iff(!rst_n) original[31]==k4_n[23]);
 a_stall: assert property(@(posedge clk) disable iff(!rst_n) !advance |=> $stable(original[31]) && $stable(g8_n[29]) && $stable(k4_n[23]));
 c_advance_stall: cover property(@(posedge clk) rst_n && advance ##1 rst_n && !advance ##1 rst_n && advance);
 c_nonzero: cover property(@(posedge clk) rst_n && original[31]!=0);
endmodule
