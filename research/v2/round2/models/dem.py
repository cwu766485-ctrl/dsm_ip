"""Hypothetical independent PA channel mismatch on actual contiguous RTL output."""
import csv,itertools,json,sys
from pathlib import Path
import numpy as np
from communication import N,FS,START,N0,rows,unpack,raw,table

ALGS=('Y0','YD','Y2','Y2BP','Y4')

def rotate_vec(k,m,bp=False,initial=None):
 init=np.arange(m)%4 if initial is None else np.array(initial)
 y=np.empty((len(k),4),np.int8);end=[]
 for r in range(m):
  q=k[r::m]; flip=(np.arange(len(q))%2==1) if bp else np.zeros(len(q),bool)
  qp=np.where(flip,4-q,q);p=(qp.cumsum()-qp+init[r])%4
  y[r::m]=(((np.arange(4)-p[:,None])%4)<qp[:,None])^flip[:,None];end.append(int((qp.sum()+init[r])%4))
 return y,tuple(end)
def rotate_scalar(k,m,init,bp=False):
 p=list(init); y=[]
 for i,n in enumerate(k):
  r=i%m;flip=bp and (i//m)%2; # alternating per phase
  q=4-int(n) if flip else int(n);row=[int((b-p[r])%4<q)^int(flip) for b in range(4)];p[r]=(p[r]+q)%4;y.append(row)
 return np.array(y,np.int8),tuple(p)
def check():
 rng=np.random.default_rng(123);k=rng.integers(0,5,128)
 for init in itertools.product(range(4),repeat=4):
  x,e=rotate_vec(k,4,initial=init);y,f=rotate_scalar(k,4,init);assert np.array_equal(x,y) and e==f
  left,p=rotate_vec(k[:64],4,initial=init);right,q=rotate_vec(k[64:],4,initial=p);assert np.array_equal(x,np.concatenate([left,right])) and q==e
 return 256

def signals(case,step):
 dat=np.load(case/'reference.npz');ref=dat['ref'];ix=dat['ix'];pr=rows(case/'d4_packed.csv');first=START//8+32;last=first+N//64
 if not np.all(np.diff([int(r['cycle']) for r in pr[first:last]])==1):raise ValueError('noncontinuous RF time window')
 if step==7168:
  a=np.array([[int(r[f'p{b}'],16) for b in range(4)] for r in pr],np.uint64);y=((a[:,None,:]>>np.arange(64,dtype=np.uint64)[None,:,None])&1).reshape(-1,4).astype(np.int8);evidence='REAL_D4_RTL_PLUS_CHANNEL_MODEL'
 else:
  dr=rows(case/'d1_packed.csv');d=np.array([np.stack([unpack(r[a],32) for a in 'iq'],axis=1) for r in dr]).reshape(-1,2);base=raw(d,step);fill=np.array([[(0x6666666666666666>>(i%64))&1]*4 for i in range(32*64)],np.int8);y=np.concatenate([fill,base[:-32*64]]);evidence='RTL_D1_MODEL_PLUS_CHANNEL_MODEL'
 ys=[y];k=y.sum(1)
 for n,bp in ((1,False),(2,False),(2,True),(4,False)):
  pred,end=rotate_vec(k,n,bp);assert np.array_equal(pred.sum(1),k);ys.append(pred)
 obs=[a[first*64:last*64] for a in ys];assert all(np.array_equal(a.sum(1),obs[0].sum(1)) for a in obs)
 return obs,ix,ref,evidence

def wavestats(y):
 dif=(y[1:]!=y[:-1]); lengths=[]
 for b in range(4):
  edges=np.flatnonzero(dif[:,b])+1;lengths.extend(np.diff(np.r_[0,edges,len(y)]).tolist())
 return float(dif.sum()/(len(y)-1)),float((dif.sum(1)>1).mean()),int(min(lengths)),int(np.max(dif.sum(1)))

def run_frame(case,step,split,ndev,writer):
 obs,ix,ref,evidence=signals(case,step); cfg=np.load(case/'reference.npz');bw=int(cfg['bw']);rms=int(cfg['rms']);seed=int(cfg['seed']);gain=int(cfg['gain']);d=int(max(ix));center=N//4
 # Fixed rectangular, complete active OFDM symbol, exact periodic frequency-domain delays.
 ix_all=np.arange(-3*d,3*d+1);bins=center+ix_all; freq=bins*FS/N; main=np.isin(ix_all,ix);left=ix_all<-d;right=ix_all>d
 F=np.array([np.fft.rfft(2*a.astype(float)-1,axis=0)[bins]*(2/N/4) for a in obs]);ideal=F.sum(2); assert np.max(abs(ideal-ideal[0]))<1e-12
 r=ref[ix];norm2=max(np.vdot(r,r).real,1e-30);ideal_err=ideal[0,main]-r; ideal_sq=np.vdot(ideal_err,ideal_err).real/norm2
 rng=np.random.default_rng(91020 if split=='screen' else 99220); gdev=rng.normal(size=(ndev,4)); tdev=rng.normal(size=(ndev,4)); wstats=[wavestats(y) for y in obs]
 for scope in ('raw','demean'):
  dg=gdev if scope=='raw' else gdev-gdev.mean(1,keepdims=True);dt=tdev if scope=='raw' else tdev-tdev.mean(1,keepdims=True)
  for gain_sigma in (0,.1,.5,1,2):
   for skew_sigma in (0,.5,1,2):
    H=(1+dg[:,None,:]*gain_sigma/100)*np.exp(-2j*np.pi*freq[None,:,None]*dt[:,None,:]*skew_sigma*1e-12)
    result=np.einsum('afi,dfi->daf',F,H,optimize=True); mainv=result[:,:,main];err=mainv-r;mis=mainv-ideal[None,:,main] if False else mainv-ideal[:,main][None,:,:]
    total_sq=np.sum(abs(err)**2,axis=2)/norm2;mis_sq=np.sum(abs(mis)**2,axis=2)/norm2;cross=2*np.real(np.sum(ideal_err.conj()*mis,axis=2))/norm2
    assert np.max(abs(total_sq-ideal_sq-mis_sq-cross))<1e-11
    alpha=np.sum(mainv.conj()*r,axis=2)/np.maximum(np.sum(abs(mainv)**2,axis=2),1e-30)
    fit=100*np.sqrt(np.sum(abs(alpha[:,:,None]*mainv-r)**2,axis=2)/norm2)
    power=np.sum(abs(mainv)**2,axis=2);pl=np.sum(abs(result[:,:,left])**2,axis=2);pr=np.sum(abs(result[:,:,right])**2,axis=2);l=10*np.log10(np.maximum(power,1e-30)/np.maximum(pl,1e-30));rr=10*np.log10(np.maximum(power,1e-30)/np.maximum(pr,1e-30));spur=np.max(abs(result[:,:,~main]),axis=2);peak=np.max(abs(mainv),axis=2);sp=20*np.log10(np.maximum(spur,1e-30)/np.maximum(peak,1e-30))
    for dev in range(ndev):
     for a,alg in enumerate(ALGS):
      flips,simult,pulse,maxsim=wstats[a];writer.writerow(dict(status=evidence,bw=bw,rms=rms,seed=seed,step=step,frame_gain=gain,split=split,device=dev,scope=scope,gain_sigma_pct=gain_sigma,skew_sigma_ps=skew_sigma,algorithm=alg,ideal_error_sq=ideal_sq,mis_error_sq=mis_sq[dev,a],total_error_sq=total_sq[dev,a],cross_sq=cross[dev,a],raw_error_pct=100*np.sqrt(total_sq[dev,a]),fit_error_pct=fit[dev,a],change_pct=100*(np.sqrt(total_sq[dev,a]/max(total_sq[dev,0],1e-30))-1),aclr_left=l[dev,a],aclr_right=rr[dev,a],aclr_worst=min(l[dev,a],rr[dev,a]),spur_dbc=sp[dev,a],flips=flips,simultaneous_fraction=simult,min_pulse_positions=pulse,max_simultaneous=maxsim,flip_change_pct=100*(flips/wstats[0][0]-1)))
 print('DEM',case.name,step,split,ndev,flush=True)

if __name__=='__main__':
 run=Path(sys.argv[1]); assert check()==256
 fields='status bw rms seed step frame_gain split device scope gain_sigma_pct skew_sigma_ps algorithm ideal_error_sq mis_error_sq total_error_sq cross_sq raw_error_pct fit_error_pct change_pct aclr_left aclr_right aclr_worst spur_dbc flips simultaneous_fraction min_pulse_positions max_simultaneous flip_change_pct'.split()
 with (run/'dem_pairs.csv').open('w',newline='') as f:
  writer=csv.DictWriter(f,fields,lineterminator='\n');writer.writeheader()
  for bw in (20,100):
   for rms in (2800,4500,6500):
    for split,seeds,ndev in [('screen',(1000,1001),8),('holdout',(2000,2001),32)]:
     for seed in seeds:
      case=run/'comm'/f'b{bw}_r{rms}_s{seed}_g16384'
      if not (case/'result.json').exists(): print(' DEM missing',case.name,flush=True);continue
      run_frame(case,7168,split,ndev,writer);f.flush()
