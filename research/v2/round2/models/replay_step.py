"""Run actual parametrized four-branch RTL for all STEP points."""
import sys,csv,subprocess
from pathlib import Path
import numpy as np
from communication import raw,STEPS,table
from communication import unpack

def replay(run,source,name):
 out=run/'step_rtl'/name;out.mkdir(exist_ok=True,parents=True)
 rs=list(csv.DictReader((source/'d1_packed.csv').open()));d=np.array([np.stack([unpack(r[a],32) for a in 'iq'],axis=1) for r in rs]).reshape(-1,2)
 (out/'input.mem').write_text(''.join(r['i']+' '+r['q']+'\n' for r in rs))
 packed=[]
 for s in STEPS:
  y=raw(d,s).reshape(-1,64,4); p=(y.astype(np.uint64)<<np.arange(64,dtype=np.uint64)[None,:,None]).sum(axis=1);packed.append(np.concatenate([np.full((32,4),0x6666666666666666,np.uint64),p[:-32]]))
 bits=np.stack(packed,axis=1).reshape(-1);(out/'expected.mem').write_text(''.join(f'{x:016x}\n' for x in bits))
 cmd=[str(run/'step_rtl/simv'),f'+INPUT={out}/input.mem',f'+EXPECTED={out}/expected.mem','-l',str(out/'sim.log')]
 with (out/'console.log').open('w') as f:rc=subprocess.run(cmd,cwd=out,stdout=f,stderr=subprocess.STDOUT,timeout=60).returncode
 text=(out/'console.log').read_text(); ok=rc==0 and 'V20_STEP_RTL_PASS' in text and 'Fatal' not in text
 return dict(status='REAL_RTL_PASS' if ok else 'FAIL',case=name,source=str(source),words=len(rs),tagged_payload_words=len(rs)-32,compared_bits=len(rs)*16*64,command=' '.join(cmd))
if __name__=='__main__':
 run=Path(sys.argv[1]);results=[]
 if '--selected' in sys.argv:
  settings={(int(x['bw']),int(x['rms'])):x for f in run.glob('step_settings_*.csv') for x in csv.DictReader(f.open())}
  for (bw,rms),step in {(20,4500):5120,(20,6500):5120,(100,4500):6144,(100,6500):5120}.items():
   g=int(settings[bw,rms][f'gain_{step}'])
   for sd in (2000,2001):
    name=f'b{bw}_r{rms}_s{sd}_g{g}';results.append(replay(run,run/'comm'/name,'selected_'+name));table(run/'step_rtl_selected.csv',results)
  sys.exit(0)
 for bw in (20,100):
  for rms in (2800,4500,6500):
   for seed in (1000,2000):
    name=f'b{bw}_r{rms}_s{seed}_g16384';src=run/'comm'/name
    if (src/'result.json').exists():results.append(replay(run,src,name));table(run/'step_rtl.csv',results)
