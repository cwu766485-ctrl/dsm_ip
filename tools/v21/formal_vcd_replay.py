"""Replay only actual primary inputs from an exported formal trace in concrete VCS RTL."""
import json
import os
import re
import sys
from pathlib import Path
from run import ROOT, digest, execute

INPUTS={'clk':1,'rst_n':1,'runtime_reset':1,'in_valid':1,'gt_ready':1,'i_vec':512,'q_vec':512}
OBSERVE={'ar':1,'av':1,'ad':64,'br':1,'bv':1,'bd':64,'accepted':7}


def read_vcd(path):
    scopes=[];identifiers={};events={};time=0
    for line in path.read_text().splitlines():
        fields=line.split()
        if not fields:continue
        if fields[0]=='$scope':scopes.append(fields[2])
        elif fields[0]=='$upscope':scopes.pop()
        elif fields[0]=='$var' and scopes==['ef1_sec'] and fields[4] in INPUTS|OBSERVE:
            identifiers[fields[3]]=fields[4]
        elif line.startswith('#'):time=int(line[1:])
        elif line.startswith('b') and len(fields)==2:
            value=fields[0][1:];identifier=fields[1]
            if identifier in identifiers:events.setdefault(time,{})[identifiers[identifier]]=value
        elif line[0] in '01xz' and line[1:] in identifiers:events.setdefault(time,{})[identifiers[line[1:]]]=line[0]
    if not set(INPUTS)<=set(identifiers.values()):raise RuntimeError('Primary input trace incomplete')
    return events


def replay(out,tag):
    source=out/'formal_auto_trace/abstract_export'/f'{tag}.vcd';events=read_vcd(source)
    d=out/'formal_auto_trace'/('vcs_replay_'+tag);d.mkdir()
    lines=['`timescale 1ns/1ps','module tb_replay;', 'logic clk,rst_n,runtime_reset,in_valid,gt_ready;', 'logic [511:0] i_vec,q_vec;', 'ef1_sec dut(.*);','integer samples=0;','integer mismatches=0;','always @(posedge clk) begin','  #1;','  if(rst_n && !runtime_reset) begin','    samples=samples+1;','    if(dut.ar!==dut.br || dut.av!==dut.bv || (dut.av===1\'b1 && dut.ad!==dut.bd)) mismatches=mismatches+1;', '    $display("REPLAY time=%0t ready=%b/%b valid=%b/%b data=%h/%h accepted=%0d",$time,dut.ar,dut.br,dut.av,dut.bv,dut.ad,dut.bd,dut.accepted);','  end','end','initial begin']
    previous=0
    for time,values in sorted(events.items()):
        assignments={k:v for k,v in values.items() if k in INPUTS}
        if not assignments:continue
        if time>previous:lines.append(f'  #{time-previous};')
        previous=time
        for name,value in assignments.items():
            if name=='clk':continue
            lines.append(f"  {name}={INPUTS[name]}'b{value};")
        if 'clk' in assignments:lines.append(f"  #0; clk=1'b{assignments['clk']};")
    lines+=['  #5;','  $display("V21_CONCRETE_TRACE_REPLAY samples=%0d mismatches=%0d accepted=%0d",samples,mismatches,dut.accepted);','  if(mismatches!=0) $fatal(1,"Concrete replay differs");','  $finish;','end','endmodule']
    tb=d/'tb.sv';tb.write_text('\n'.join(lines)+'\n')
    sources=[ROOT/'rtl/rf_interface/gt_tx_user_bridge.sv',ROOT/'rtl/rf_interface/gt_tx_raw64_boundary.sv',ROOT/'rtl/datapath/dsm/ef1/tid32_cartesian_fs4_gt_tx.sv',ROOT/'rtl/datapath/dsm/ef1/tid32_ef1_prefix_gt_tx.sv',ROOT/'verification/v21/ef1_sec.sv']
    (d/'source_manifest.json').write_text(json.dumps(dict(trace_sha256=digest(source),primary_input_events=events,bench_sha256=digest(tb),sources={str(p.relative_to(ROOT)):digest(p) for p in sources}),indent=2))
    execute(['vcs','-full64','-sverilog','+define+SYNTHESIS','+define+V21_SEC_IMPL=1','-top','tb_replay',*sources,tb,'-o',d/'simv'],d,d/'build.log')
    execute([d/'simv'],d,d/'replay.log')


if __name__=='__main__':
    out=Path(sys.argv[1]).resolve()
    for tag in ('payload','cover'):replay(out,tag)
