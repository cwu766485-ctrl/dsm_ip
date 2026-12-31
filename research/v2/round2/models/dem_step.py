"""Recheck DEM at the best STEP candidates identified by frozen screening criteria."""
import csv,sys
from pathlib import Path
import numpy as np
from dem import run_frame,signals,check,N,FS
from communication import rows,table

if __name__=='__main__':
 run=Path(sys.argv[1]);assert check()==256
 fields=list(next(csv.DictReader((run/'dem_pairs.csv').open())).keys()); settings={ (int(r['bw']),int(r['rms'])):r for f in run.glob('step_settings_*.csv') for r in csv.DictReader(f.open())}
 picks={(20,4500):5120,(20,6500):5120,(100,4500):6144,(100,6500):5120}
 with (run/'dem_step_pairs.csv').open('w',newline='') as f:
  w=csv.DictWriter(f,fields,lineterminator='\n');w.writeheader()
  for (bw,rms),step in picks.items():
   g=int(settings[bw,rms][f'gain_{step}'])
   for split,seeds,ndev in [('screen',(1000,1001),8),('holdout',(2000,2001),32)]:
    for sd in seeds:
     case=run/'comm'/f'b{bw}_r{rms}_s{sd}_g{g}';run_frame(case,step,split,ndev,w);f.flush()
 common=[]
 for (bw,rms),step in picks.items():
  g=int(settings[bw,rms][f'gain_{step}']);case=run/'comm'/f'b{bw}_r{rms}_s2000_g{g}';waves,ix,ref,evidence=signals(case,step)
  # Nonzero exactly common gain and time skew must preserve algorithm-invariant spectra.
  F=np.array([np.fft.rfft(2*y.astype(float)-1,axis=0).sum(axis=1) for y in waves]);H=1.01*np.exp(-2j*np.pi*np.fft.rfftfreq(N,1/FS)*1e-12);diff=float(np.max(np.abs((F-F[0])*H)));assert diff<1e-8;common.append(dict(case=case.name,step=step,common_gain=1.01,common_skew_ps=1,max_spectral_difference=diff,status='PASS'))
 table(run/'dem_common_control.csv',common)
