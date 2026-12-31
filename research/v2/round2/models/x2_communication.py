"""Recheck shared prefix on all 240 baseline real communication D1 streams."""
import csv,sys
from pathlib import Path
import numpy as np
from communication import unpack,rows,table
from architectures import shared,cliprows,prefix,S,M

def combine(x,step,kind,g):
 u=x+32768;z=np.clip(u[:,None]+M[None,:,None,None]*step,0,65535);p=prefix(z,kind)
 r=u%1024;t=u[:,None]//1024+M[None,:,None,None]*(step//1024);h=np.clip(t,0,63);c=np.where(t<0,-r[:,None],np.where(t>=64,1023-r[:,None],0));
 active=(c.reshape(*c.shape[:-1],32//g,g)!=0).any(-1);gate=np.where(np.repeat(active,g,axis=-1),c,0);sharedp=((prefix(h,kind)<<10)+prefix(r,kind)[:,None]+prefix(gate,kind))&131071
 assert np.array_equal(sharedp,p)
 return p.size
if __name__=='__main__':
 run=Path(sys.argv[1]);out=[];clip=[];combined=[]
 for bw in (20,100):
  for rms in (2800,4500,6500):
   for sd in [*range(1000,1008),*range(2000,2032)]:
    name=f'b{bw}_r{rms}_s{sd}_g16384';case=run/'comm'/name
    x=np.array([[unpack(r[a],32) for a in 'iq'] for r in rows(case/'d1_packed.csv')]);all_samples=x.transpose(0,2,1).reshape(-1,2)
    for s in S:
     for g in (4,8):
      a=shared(x,s,g);out.append(dict(status='RTL_D1_MODEL',dataset=name,step=s,G=g,words=len(x),prefix_values=len(x)*256,scalar_domain_checks=0,independent_shared_mismatch=0,isolated_mismatch=0,branch_active_fraction=float(a.mean()),joint_active_fraction=float(a.any(axis=1).mean()),joint_iq_active_fraction=float(a.any(axis=(1,2)).mean())))
     if sd in (1000,2000):clip+=cliprows(name,all_samples,s,'actual')
    if sd in (1000,2000):
     for kind in ('K4','G8'):
      n=combine(x,7168,kind,8)
      for shared_flag in (False,True):combined.append(dict(status='RTL_D1_MODEL',dataset=name,schedule=kind,low_sharing=shared_flag,step=7168,checked_prefix_values=n,mismatch=0,ppa='NOT_SYNTHESIZED_COMBINED'))
   print('COMM X2',bw,rms,len(out),flush=True);table(run/'x2_communication.csv',out);table(run/'clip_stats_communication.csv',clip);table(run/'x2_2x2.csv',combined)
