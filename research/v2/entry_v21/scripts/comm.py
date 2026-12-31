from pathlib import Path
import sys,json,csv,subprocess,hashlib
import numpy as np
ROOT=Path(__file__).resolve().parents[4];sys.path.insert(0,str(ROOT/'research/v2/round2/models'));from communication import table
R2=ROOT/'runs/dsm_v20_round2/20261219-231112-e470bad-r2'
def main(run,v):
 d=run/'comm'/v;d.mkdir(parents=True);text=(ROOT/'research/v2/round2/tests/tb_frontend.sv').read_text().replace('always #2.286 core_clk=~core_clk;','initial forever begin for(int k=0;k<7;k++) begin #(k<5?2.286:2.285) core_clk=~core_clk; end end')
 # 7 half edges must sum 16ns exactly; 5*2286 +2*2285 =16000 ps.
 (d/'tb.sv').write_text(text);files=(run/'bindings'/v/'asic.f').read_text().splitlines();files += ['rtl/control/dsm_frame_power_ctrl.sv','rtl/interface/axis/tid32_thermo5_axis_frontend_tx.sv'];(d/'filelist.f').write_text('\n'.join(files)+'\n')
 cmd=['vcs','-full64','-sverilog','-f',str(d/'filelist.f'),str(d/'tb.sv'),'-top','tb_frontend','-Mdir='+str(d/'csrc'),'-o',str(d/'simv'),'-l',str(d/'compile.log')]
 with (d/'build.log').open('w') as f:assert subprocess.run(cmd,cwd=ROOT,stdout=f,stderr=subprocess.STDOUT).returncode==0
 out=[]
 for bw in (20,100):
  for rms in (2800,4500,6500):
   seeds=[2000,2001]+({(20,4500):[2013,2018],(20,6500):[2010,2025]}.get((bw,rms),[]))
   for seed in seeds:
    name=f'b{bw}_r{rms}_s{seed}_g16384';source=R2/'comm'/name;c=d/name;c.mkdir()
    cmd=[str(d/'simv'),f'+INPUT={source}/d0.mem',f'+OUT={c}','+GAIN=16384','-l',str(c/'sim.log')]
    with (c/'console.log').open('w') as f:rc=subprocess.run(cmd,cwd=c,stdout=f,stderr=subprocess.STDOUT,timeout=90).returncode
    log=(c/'console.log').read_text();assert rc==0 and 'V20_FRONTEND_PASS' in log and 'Fatal' not in log
    dr=list(csv.DictReader((c/'d1_packed.csv').open()));pr=list(csv.DictReader((c/'d4_packed.csv').open()));assert len(dr)==len(pr)==1176
    stable=pr[144:1168];assert len(stable)==1024 and all(int(y['cycle'])-int(x['cycle'])==1 for x,y in zip(stable,stable[1:]))
    if v!='A0':
     for fn in ('d1_packed.csv','d4_packed.csv'):assert (c/fn).read_bytes()==(run/'comm/A0'/name/fn).read_bytes(),(v,name,fn)
    out.append(dict(variant=v,case=name,status='PASS',accepted_words=len(dr),compared_bits=len(pr)*256,continuous_words=len(stable),input_sha=hashlib.sha256((source/'d0.mem').read_bytes()).hexdigest(),command=json.dumps(cmd)))
    table(d/'results.csv',out)
 print(v,len(out),'communication trials PASS')
if __name__=='__main__':main(Path(sys.argv[1]),sys.argv[2])
