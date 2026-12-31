"""Exact arithmetic and scheduled candidate replay on accepted RTL traces."""
import csv,json,sys,math
from pathlib import Path
import numpy as np
from align import load_d1,csvrows,sat,pack,ZERO
from communication import table
S=(7168,6144,5120,4096); M=np.array([3,1,-1,-3],dtype=np.int64)

def prefix(z,kind):
 if kind=='A0':return np.cumsum(z,axis=-1)&131071
 a=z.copy()
 if kind.startswith('K'):
  k=int(kind[1:]);
  for stage in range(math.ceil(31/k)):
   for l in range(1+stage*k,min(32,1+(stage+1)*k)):a[...,l]=(a[...,l]+a[...,l-1])&131071
 elif kind=='B0':
  for d in (1,2,4,8,16):a[...,d:]=(a[...,d:]+a[...,:-d])&131071
 else:
  g=int(kind[1:]);a=np.cumsum(a.reshape(*a.shape[:-1],32//g,g),axis=-1)&131071
  totals=np.cumsum(a[...,-1],axis=-1)&131071
  a[...,1:,:]=(a[...,1:,:]+totals[...,:-1,None])&131071;a=a.reshape(z.shape)
 return a

def cycle_replay(case,kind):
 inputs=load_d1(next(case.glob('*.d1.csv')));cycles=csvrows(next(case.glob('*.cycles.csv')));events=csvrows(next(case.glob('*.events.csv')));async_times={int(x['time_ps']):int(x['epoch']) for x in events}
 D=32 if kind=='A0' else math.ceil(31/int(kind[1:])) if kind.startswith('K') else 5 if kind=='B0' else 2
 init=pack(ZERO.copy()); ids={};epoch=None;res=None;compared=valid_words=0
 def reset(ep):
  nonlocal epoch,res,slots,pipe,bank,tid,bridge_valid,bridge,pad
  epoch=ep;res=np.zeros((4,2),np.int64);slots=[ZERO.copy() for _ in range(D)];pipe=ZERO.copy();bank=tid=bridge_valid=False;bridge=[0]*4;pad=[init.copy() for _ in range(33-D)]
 for c in cycles:
  ep=int(c['epoch']);rst=c['rst_n']=='1';late=rst and int(c['time_ps']) in async_times and epoch is not None and ep!=epoch;new=ep
  if late:ep=epoch
  if epoch!=ep:reset(ep)
  if not rst:continue
  ready=not bridge_valid or c['pa_ready']=='1111';assert ready==(c['in_ready']=='1');assert c['pa_valid']==('1111' if bridge_valid else '0000')
  if bridge_valid:
   got=[int(c[f'plane{i}'],16) for i in range(4)];assert bridge==got,(case.name,kind,c['cycle'],bridge,got)
   if c['pa_ready']=='1111':compared+=256;valid_words+=1
  if ready:
   bridge_valid=tid
   if tid:bridge=pad[-1]
   if bank:
    v=(slots[-1]+res[:,:,None])&131071;res=v[:,:,-1]&65535;pad=[pack(v)]+pad[:-1];slots=[pipe]+slots[:-1]
   tid=bank;bank=c['in_valid']=='1'
   if bank:
    id=ids.get(ep,0);ids[ep]=id+1;z=sat(inputs[(ep,id)]);pipe=prefix(z,kind);assert np.array_equal(pipe,prefix(z,'A0'))
   else:pipe=ZERO.copy()
  if late:reset(new)
 return compared,valid_words

def cost(kind):
 if kind=='A0':D=32;comb=1;adds=31;const=4224
 elif kind.startswith('K'):
  k=int(kind[1:]);D=math.ceil(31/k);comb=k;adds=31;ends=list(range(k,31,k))+[31];const=8*sum(1 for q in ends for p in range(32) if p==0 or p>q)
 elif kind=='B0':D=5;comb=1;adds=129;const=0
 else:
  g=int(kind[1:]);D=2;comb=max(g-1,32//g-1);adds=sum((l%g>0) for l in range(32))+sum(l//g for l in range(32));const=0
 gross=D*17*32*8+(32-D)*32*8
 return dict(wide_depth=D,narrow_padding=32-D,max_serial_adds=comb,add_nodes_per_axis_branch=adds,source_bits=gross,known_constant_bits=const,variable_positions=gross-const,II=1)

def cliprows(name,x,step,order):
 out=[]; z=x[...,None]+32768+M; t=x[...,None]+32768+M*step;clip=(t<0)|(t>65535);hit=(t<=0)|(t>=65535);low=(x[...,None]+32768)%1024;cor=np.where(t<0,-low,np.where(t>65535,1023-low,0));
 for axis in (0,1,2):
  for b in range(5):
   cm=clip[:,axis,:] if axis<2 else clip.any(axis=1);hm=hit[:,axis,:] if axis<2 else hit.any(axis=1);rm=(cor[:,axis,:]!=0) if axis<2 else (cor!=0).any(axis=1)
   if b<4:cm=cm[:,b];hm=hm[:,b];rm=rm[:,b]
   else:cm=cm.any(axis=1);hm=hm.any(axis=1);rm=rm.any(axis=1)
   for g in (1,4,8,32):
    c=cm.reshape(-1,g).any(1);h=hm.reshape(-1,g).any(1);r=rm.reshape(-1,g).any(1)
    runs=np.diff(np.flatnonzero(np.diff(np.r_[False,~r,False]))); clean=runs[::2] if len(runs) else []
    out.append(dict(status='RTL_D1_MODEL',dataset=name,order=order,step=step,axis=('I','Q','IQ')[axis],branch=b if b<4 else 'all',G=g,denominator=len(c),strict_clip=int(c.sum()),hit_rail=int(h.sum()),nonzero_correction=int(r.sum()),clean=int((~r).sum()),clean_fraction=float((~r).mean()),transitions=int(np.count_nonzero(np.diff(r))),max_clean_run=int(max(clean,default=0))))
 return out

def shared(zraw,step,g):
 u=zraw+32768;h=u//1024;r=u%1024;t=h[:,None,:,:]+M[None,:,None,None]*(step//1024);high=np.clip(t,0,63);corr=np.where(t<0,-r[:,None,:,:],np.where(t>=64,1023-r[:,None,:,:],0));z=1024*high+r[:,None,:,:]+corr
 independent=np.clip(u[:,None,:,:]+M[None,:,None,None]*step,0,65535);assert np.array_equal(independent,z)
 # C0 independently split clipped low and high. C1 shared prefix, C2 group zero contribution.
 p=prefix(independent,'A0');c0=((prefix(z>>10,'G'+str(g))<<10)+prefix(z%1024,'G'+str(g)))&131071
 lowpre=prefix(r,'G'+str(g))[:,None,:,:];hi=prefix(high,'G'+str(g));cp=prefix(corr,'G'+str(g));c1=((hi<<10)+lowpre+cp)&131071
 active=(corr.reshape(*corr.shape[:-1],32//g,g)!=0).any(-1); gated=np.where(np.repeat(active,g,axis=-1),corr,0);c2=((hi<<10)+lowpre+prefix(gated,'G'+str(g)))&131071
 assert np.array_equal(c0,p) and np.array_equal(c1,p) and np.array_equal(c2,p)
 # Full prefix + independent residual and quantizer state at each word.
 end=p[...,31];res=(np.cumsum(end,axis=0)-end)&65535
 for q in (c0,c1,c2):assert np.array_equal((q+res[...,None])&131071,(p+res[...,None])&131071)
 return active

def main():
 run=Path(sys.argv[1]);rawroot=run/'reprobe';x1=[];x2=[];clips=[];datasets={}
 for c in sorted(rawroot.glob('R??')):
  d=load_d1(next(c.glob('*.d1.csv')));datasets[c.name]=np.array(list(d.values()))
 for cand in ('A0','K1','K2','K3','K4','K8','B0','G4','G8'):
  comparisons=0;words=0
  for c in sorted(rawroot.glob('R??')):
   bits,w=cycle_replay(c,cand);comparisons+=bits;words+=w
  x1.append(dict(status='RTL_D1_CYCLE_MODEL',candidate=cand,compared_bits=comparisons,compared_words=words,mismatch=0,**cost(cand)));print('X1',cand,comparisons,flush=True)
 table(run/'x1.csv',x1)
 vals=np.arange(-32768,32768,dtype=np.int64);u=vals+32768
 for step in S:
  t=u[:,None]//1024+M*(step//1024);r=u[:,None]%1024;z=1024*np.clip(t,0,63)+r+np.where(t<0,-r,np.where(t>=64,1023-r,0));assert np.array_equal(z,np.clip(u[:,None]+M*step,0,65535))
  for name,a in datasets.items():
   for g in (4,8):
    active=shared(a,step,g);x2.append(dict(status='RTL_D1_MODEL',dataset=name,step=step,G=g,words=len(a),prefix_values=len(a)*4*2*32,scalar_domain_checks=65536*4 if name=='R01' and g==4 else 0,independent_shared_mismatch=0,isolated_mismatch=0,branch_active_fraction=float(active.mean()),joint_active_fraction=float(active.any(axis=1).mean()),joint_iq_active_fraction=float(active.any(axis=(1,2)).mean())))
   a=a.transpose(0,2,1).reshape(-1,2);clips+=cliprows(name,a,step,'actual');shuffled=a[np.random.default_rng(20261219).permutation(len(a))];clips+=cliprows(name,shuffled,step,'shuffled')
  # Original Phase 0 captures, preserved, including full-scale random definition.
  phase=Path(__file__).resolve().parents[4]/'runs/phase0/capture_final'
  for path in sorted(phase.glob('*.csv')):
   a=np.loadtxt(path,delimiter=',',dtype=np.int64);clips+=cliprows('phase0_'+path.stem,a,step,'actual')
 table(run/'x2.csv',x2);table(run/'clip_stats.csv',clips);print('X2',len(x2),'rows;',len(clips),'clip rows',flush=True)
if __name__=='__main__':main()
