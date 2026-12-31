"""Create a mapped four-branch activity test, using captured D1/D4 streams."""
import csv,json,re,sys
from pathlib import Path
run=Path(sys.argv[1]);v=sys.argv[2];root=Path(__file__).resolve().parents[4]
rtl_test='--rtl-test' in sys.argv
out=run/('gate_activity_preflight' if rtl_test else 'gate_activity')/v;out.mkdir(parents=True,exist_ok=True)
if rtl_test:
    top='tid32_thermo5_fs4_multipa_tx #(.STEP(7168),.TIDSM_ORDER(1))'
    con='.pa_data(p)'
else:
    d=run/'synthesis/four'/v;top=(d/'top.txt').read_text().strip()
    net=(d/'netlist/design.v').read_text();ports=re.search(r'\bmodule\s+'+re.escape(top)+r'\s*\((.*?)\);',net,re.S)[1]
    ports=[p.strip() for p in ports.split(',')];data=[p for p in ports if 'pa_data' in p]
    if len(data)==1:
        # Ascending unpacked branch indices can map to descending packed slices in DC.
        # Resolve the actual branch endpoint from the emitted netlist, not from a guess.
        mapping={}
        for match in re.finditer(r'g_branch_(\d+)__g_order1_u_tid\s*\([^;]*?\.gt_data\(pa_data\[(\d+):(\d+)\]\)',net,re.S):
            b,hi,lo=map(int,match.groups());mapping[b]=(hi,lo)
        assert set(mapping)==set(range(4)) and sorted(mapping.values())==[(63,0),(127,64),(191,128),(255,192)],mapping
        ordered=sorted(mapping,key=lambda b:mapping[b][0],reverse=True)
        con='.pa_data({'+','.join(f'p[{b}]' for b in ordered)+'})'
        (out/'port_mapping.json').write_text(json.dumps(mapping,indent=2))
    else:
        assert len(data)==4,data
        con=','.join('.{} (p[{}])'.format(p,re.search(r'(?:\[|_)([0-3])(?:\]|_|$)',p)[1]) for p in data)
streams={'normal':run/'comm/A0/b100_r6500_s2000_g16384','high_papr':root/'runs/dsm_v20_round2/20261219-231112-e470bad-r2/comm/stress_high_papr'}
for scene,path in streams.items():
    a=list(csv.DictReader((path/'d1_packed.csv').open()));b=list(csv.DictReader((path/'d4_packed.csv').open()));assert len(a)==len(b) and len(a)<=4096
    for k in ('i','q'):(out/f'{scene}_{k}.mem').write_text(''.join(x[k]+'\n' for x in a))
    (out/f'{scene}_p.mem').write_text(''.join(''.join(x[f'p{j}'] for j in reversed(range(4)))+'\n' for x in b))
    (out/f'{scene}.words').write_text(str(len(a)))
s=f'''`timescale 1ps/1fs
module tb_four_gate;
reg clk=0,rst_n=0,in_valid=0; reg [511:0] i=0,q=0; wire in_ready; wire [3:0] pa_valid; wire [63:0] p[0:3]; reg [3:0] pa_ready=15;
{top} dut (.clk(clk),.rst_n(rst_n),.in_valid(in_valid),.in_ready(in_ready),.in_i_poly_vec(i),.in_q_poly_vec(q),.pa_valid(pa_valid),.pa_ready(pa_ready),{con});
initial forever begin for(int k=0;k<7;k++) begin #(k<5?2285.714:2285.715) clk=~clk; end end
reg [511:0] mi[0:4095],mq[0:4095]; reg [255:0] mp[0:4095];
int words,duty,sent=0,checked=0; string vec,fsdb; bit idle; 
always @(posedge clk) if(rst_n) begin
 if(in_valid && in_ready) sent++;
 if(pa_valid!==0 && pa_valid!==15) $fatal(1,"DIFF valid %b",pa_valid);
 if(pa_valid===15) begin
  if(checked>=words || {{p[3],p[2],p[1],p[0]}} !== mp[checked]) $fatal(1,"DIFF word %0d got %h expected %h",checked,{{p[3],p[2],p[1],p[0]}},mp[checked]);
  checked++;
 end
end
 task start; $fsdbDumpon; $display("V21_ACTIVITY_START time=%0d checked=%0d",$rtoi($realtime*1000),checked); endtask
 task stop; $fsdbDumpoff; $display("V21_ACTIVITY_STOP time=%0d checked=%0d",$rtoi($realtime*1000),checked); endtask
 initial begin
  if(!$value$plusargs("VEC=%s",vec)||!$value$plusargs("WORDS=%d",words)||!$value$plusargs("DUTY=%d",duty)||!$value$plusargs("FSDB=%s",fsdb)) $fatal;
  idle=(duty==0);$readmemh({{vec,"_i.mem"}},mi);$readmemh({{vec,"_q.mem"}},mq);$readmemh({{vec,"_p.mem"}},mp);
  $fsdbDumpfile(fsdb);$fsdbDumpvars(0,dut);$fsdbDumpoff;
  repeat(12) @(negedge clk);rst_n=1;
  if(idle) begin repeat(64) @(negedge clk);start();repeat(words-64) @(negedge clk);stop();end
  else begin
   while(sent<words) begin
    in_valid=1;i=mi[sent];q=mq[sent];@(negedge clk);
    if(checked==64) start();
    if(duty==100 && checked==words-16) stop();
   end
   in_valid=0;i=0;q=0;repeat(5) @(negedge clk);
   if(checked!=words) $fatal(1,"DIFF count %d %d",sent,checked);
   if(duty<100) begin repeat((words-64)*(100/duty-1)) @(negedge clk);stop();end
  end
  $display("V21_GATE_PASS words=%d checked=%d duty=%d",words,checked,duty);$finish;
 end
 initial begin #1000000000; $fatal(1,"timeout"); end
endmodule
'''
# Use integer fs timestamps without $rtoi 32-bit overflow.
s=s.replace('$rtoi($realtime*1000)',"longint'($realtime*1000)")
(out/'tb.sv').write_text(s)
