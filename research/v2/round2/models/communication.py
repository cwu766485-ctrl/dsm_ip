"""Actual frozen AXIS front-end driven by independently generated D0 OFDM frames."""
import argparse,csv,json,subprocess,sys,time,hashlib
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[4]
FS0=1.75e9; FS=14e9; N0=8192; N=65536; GUARD=448;CP=448;START=GUARD+CP; TOTAL=9408
STEPS=(7168,6144,5120,4096); BANDS=(20,100); RMS=(2800,4500,6500)

def table(path,rows):
 if not rows:return
 with path.open('w',newline='') as f:
  w=csv.DictWriter(f,list(rows[0]),lineterminator='\n');w.writeheader();w.writerows(rows)
def unpack(s,n):
 v=np.array([int(s[-4*(k+1):len(s)-4*k],16) for k in range(n)],np.int64);return (v+32768)%65536-32768

def source(seed,bw,rms,scale=1.,kind='ofdm'):
 rng=np.random.default_rng(seed+int(bw)*100000+int(rms)*1000000)
 d=int(bw*1e6/2*N0/FS0); ix=np.r_[-d:0,1:d+1]
 spectrum=np.zeros(N0,complex)
 if kind=='ofdm':spectrum[ix]=(2*rng.integers(0,8,len(ix))-7)+1j*(2*rng.integers(0,8,len(ix))-7);x=np.fft.ifft(spectrum)
 elif kind=='ofdm256':spectrum[ix]=(2*rng.integers(0,16,len(ix))-15)+1j*(2*rng.integers(0,16,len(ix))-15);x=np.fft.ifft(spectrum)
 elif kind=='qam64' or kind=='qam256':
  levels=8 if kind=='qam64' else 16;x=(2*rng.integers(0,levels,N0)-levels+1)+1j*(2*rng.integers(0,levels,N0)-levels+1)
 elif kind=='zero':x=np.zeros(N0,complex)
 elif kind=='impulse':x=np.zeros(N0,complex);x[10]=32767+1j*12345
 elif kind=='boundary':x=np.resize(np.array([-32768,-11265,-11264,11263,11264,32767])+1j*np.array([32767,11264,11263,-11264,-11265,-32768]),N0)
 elif kind=='high_papr':spectrum[ix]=1+1j;x=np.fft.ifft(spectrum)
 else:
  f=(d//3+0.37 if kind=='noncoherent_tone' else max(1,d//3));x=np.exp(2j*np.pi*np.arange(N0)*f/N0)
  if kind=='two_tone':x+=0.7*np.exp(2j*np.pi*np.arange(N0)*max(2,2*d//3)/N0)
 if kind not in ('zero','impulse','boundary'):x=x*rms*scale/np.sqrt(np.mean(np.abs(x)**2)/2)
 raw=np.rint(np.column_stack([x.real,x.imag])); clip=float(((raw<-32768)|(raw>32767)).mean());x=np.clip(raw,-32768,32767).astype(np.int64)
 full=np.concatenate([np.zeros((GUARD,2),np.int64),x[-CP:],x,np.zeros((TOTAL-START-N0,2),np.int64)])
 ref=np.fft.fft((x[:,0]+1j*x[:,1])/32768)/N0
 return full,ix,ref,clip

def write_mem(path,samples):
 with path.open('w') as f:
  for b in samples.reshape(-1,14,2): f.write(' '.join(''.join(f'{int(x)&65535:04x}' for x in b[::-1,a]) for a in (0,1))+'\n')
def raw(x,step):
 t=x[:,:,None]+32768+np.array([3,1,-1,-3])*step;z=np.clip(t,0,65535);acc=z.cumsum(axis=0);b=((acc>>16)-((acc-z)>>16)).reshape(-1,4).astype(np.int8);b^=np.isin(np.arange(len(b))%4,[1,2])[:,None];return b

def rows(path):
 with path.open() as f:return list(csv.DictReader(f))
def capture(run,name,seed,bw,rms,scale,gain,kind='ofdm'):
 case=run/'comm'/name;case.mkdir(exist_ok=True)
 full,ix,ref,source_clip=source(seed,bw,rms,scale,kind)
 if not (case/'result.json').exists():
  write_mem(case/'d0.mem',full); np.savez_compressed(case/'reference.npz',source=full,ix=ix,ref=ref,seed=seed,bw=bw,rms=rms,scale=scale,gain=gain,kind=kind)
  cmd=[str(run/'comm/simv'),f'+INPUT={case}/d0.mem',f'+OUT={case}',f'+GAIN={gain}','-l',str(case/'sim.log')]
  with (case/'console.log').open('w') as f: rc=subprocess.run(cmd,cwd=case,stdout=f,stderr=subprocess.STDOUT,timeout=60).returncode
  log=(case/'console.log').read_text(); assert rc==0 and 'V20_FRONTEND_PASS' in log,(name,log[-600:])
  (case/'result.json').write_text(json.dumps(dict(command=cmd,exit=rc,source_clip=source_clip,sha256=hashlib.sha256((case/'d0.mem').read_bytes()).hexdigest())))
 dr=rows(case/'d1_packed.csv');pr=rows(case/'d4_packed.csv'); assert len(dr)==len(pr)==TOTAL//8
 d1=np.array([np.stack([unpack(r[a],32) for a in 'iq'],axis=1) for r in dr]).reshape(-1,2)
 actual=np.array([[int(r[f'p{b}'],16) for b in range(4)] for r in pr],np.uint64)
 # Accepted-word model queues 32 matrix prefixes before a tagged result appears.
 y=raw(d1,7168).reshape(-1,64,4)
 packed=(y.astype(np.uint64)<<np.arange(64,dtype=np.uint64)[None,:,None]).sum(axis=1)
 assert np.all(actual[:32]==np.uint64(0x6666666666666666)) and np.array_equal(actual[32:],packed[:-32]),name
 first=START//8+32;last=first+N//64;actual_cycles=np.array([int(r['cycle']) for r in pr[first:last]])
 contin=bool(np.all(np.diff(actual_cycles)==1)); assert len(actual_cycles)==N//64
 stable_actual=((actual[first:last,None,:]>>np.arange(64,dtype=np.uint64)[None,:,None])&1).reshape(N,4).astype(np.int8)
 ideal=raw(d1,7168)[START*8:(START+N0)*8];assert np.array_equal(ideal,stable_actual)
 stable=d1[START*4:(START+N0)*4];drms=float(np.sqrt(np.mean(stable.astype(float)**2)));papr=float(10*np.log10(np.max(np.sum(stable.astype(float)**2,axis=1))/np.mean(np.sum(stable.astype(float)**2,axis=1)))) if drms else None
 meta=dict(case=name,bw=bw,rms_target=rms,seed=seed,scale=scale,gain=gain,actual_rms=drms,papr_db=papr,source_clip=source_clip,continuous=contin,compared_bits=len(pr)*256)
 return d1,ix,ref,stable_actual,meta

def measure(d1,ix,ref,step):
 y=raw(d1,step)[START*8:(START+N0)*8];return metric(y,ix,ref)
def metric(y,ix,ref):
 wave=(2*y.astype(float)-1).mean(axis=1);f=np.fft.rfft(wave)*2/N;center=N//4;bins=center+ix;obs=f[bins];r=ref[ix]
 norm=max(np.linalg.norm(r),1e-30);alpha=np.vdot(obs,r)/max(np.vdot(obs,obs).real,1e-30)
 d=int(max(ix));main=float(np.sum(abs(obs)**2));left=float(np.sum(abs(f[center-3*d:center-d])**2));right=float(np.sum(abs(f[center+d+1:center+3*d+1])**2));ratio=lambda p:10*np.log10(max(main,1e-30)/max(p,1e-30));mask=np.ones(len(f),bool);mask[center-d:center+d+1]=False;spur=float(20*np.log10(max(np.max(abs(f[mask])),1e-30)/max(np.max(abs(obs)),1e-30)))
 return dict(raw_error_pct=float(100*np.linalg.norm(obs-r)/norm),fit_error_pct=float(100*np.linalg.norm(alpha*obs-r)/norm),main_power=main,main_db=float(10*np.log10(max(main,1e-30))),aclr_left_db=float(ratio(left)),aclr_right_db=float(ratio(right)),aclr_worst_db=float(min(ratio(left),ratio(right))),max_spur_dbc=spur,oob_power=float(np.sum(abs(f[mask])**2)),flips=float(np.abs(np.diff(y,axis=0)).sum()/(N-1)))
def main():
 p=argparse.ArgumentParser();p.add_argument('run',type=Path);p.add_argument('--screen-only',action='store_true');p.add_argument('--smoke',action='store_true');p.add_argument('--bucket');p.add_argument('--stress',action='store_true');a=p.parse_args();run=a.run.resolve()
 if a.smoke:
  d,ix,ref,y,m=capture(run,'smoke20',900,20,4500,1,16384);print(m,measure(d,ix,ref,7168));return
 pairs=[];meta_rows=[]; settings=[]
 if a.stress:
  for kind in ('zero','impulse','tone','noncoherent_tone','two_tone','boundary','qam64','qam256','ofdm256','high_papr'):
   t=capture(run,'stress_'+kind,999,100,4500,1,16384,kind);meta_rows.append(t[4]);table(run/'communication_stress.csv',meta_rows)
  return
 suffix='_'+a.bucket.replace(',','_') if a.bucket else ''
 for bw in BANDS:
  for rms in RMS:
   if a.bucket and a.bucket!=f'{bw},{rms}':continue
   tag=f'b{bw}_r{rms}';train=[];scales=[]
   for sd in (900,901):
    t=capture(run,f'{tag}_cal{sd}',sd,bw,rms,1.,16384);scales.append(rms/t[4]['actual_rms'])
   scale=float(np.mean(scales))
   for sd in (902,903):train.append(capture(run,f'{tag}_train{sd}',sd,bw,rms,scale,16384))
   target=float(np.mean([measure(t[0],t[1],t[2],7168)['main_power'] for t in train]))
   gains={7168:16384}
   for step in STEPS[1:]:
    # Train only; approximate analog gain by rescaling D1, then freeze the quantized setting.
    lo,hi=0.55,1.55
    for _ in range(9):
     mid=(lo+hi)/2
     pp=np.mean([measure(np.clip(np.rint(t[0]*mid),-32768,32767).astype(np.int64),t[1],t[2],step)['main_power'] for t in train])
     if pp<target:lo=mid
     else:hi=mid
    gains[step]=int(round((lo+hi)/2*16384))
    # Real gain training check; correct once using only training data.
    trial=capture(run,f'{tag}_gtrain{step}',904,bw,rms,scale,gains[step]); ref_train=capture(run,f'{tag}_gbase',904,bw,rms,scale,16384)
    ratio=measure(ref_train[0],ref_train[1],ref_train[2],7168)['main_power']/max(measure(trial[0],trial[1],trial[2],step)['main_power'],1e-30)
    gains[step]=int(np.clip(round(gains[step]*np.sqrt(ratio)),1,32767))
   settings.append(dict(bw=bw,rms=rms,source_scale=scale,**{f'gain_{s}':gains[s] for s in STEPS}));table(run/f'step_settings{suffix}.csv',settings)
   seeds=list(range(1000,1008)) + ([] if a.screen_only else list(range(2000,2032)))
   for sd in seeds:
    base=capture(run,f'{tag}_s{sd}_g16384',sd,bw,rms,scale,16384); d,ix,ref,y,meta=base;meta_rows.append(meta);baseline=measure(d,ix,ref,7168)
    for step in STEPS:
     for scope,g in [('same_input',16384),('fixed_gain_match',gains[step])]:
      candidate=base if g==16384 else capture(run,f'{tag}_s{sd}_g{g}',sd,bw,rms,scale,g)
      value=measure(candidate[0],ix,ref,step);diff=value['main_db']-baseline['main_db'];pairs.append(dict(status='RTL_D1_MODEL',bw=bw,rms_target=rms,seed=sd,split='screen' if sd<2000 else 'holdout',step=step,scope=scope,gain_q14=g,real_d1_rms=candidate[4]['actual_rms'],papr_db=candidate[4]['papr_db'],reference_power_db=baseline['main_db'],main_diff_db=diff,matched=abs(diff)<=0.05,fit_change_pct=100*(value['fit_error_pct']/max(baseline['fit_error_pct'],1e-30)-1),aclr_change_db=value['aclr_worst_db']-baseline['aclr_worst_db'],**value))
    # Strong, fixed gain-only backoff with actual frontend re-simulation.
    back=capture(run,f'{tag}_s{sd}_g13107',sd,bw,rms,scale,13107);value=measure(back[0],ix,ref,7168);diff=value['main_db']-baseline['main_db'];pairs.append(dict(status='RTL_D1_MODEL',bw=bw,rms_target=rms,seed=sd,split='screen' if sd<2000 else 'holdout',step=7168,scope='gain_backoff',gain_q14=13107,real_d1_rms=back[4]['actual_rms'],papr_db=back[4]['papr_db'],reference_power_db=baseline['main_db'],main_diff_db=diff,matched=abs(diff)<=.05,fit_change_pct=100*(value['fit_error_pct']/max(baseline['fit_error_pct'],1e-30)-1),aclr_change_db=value['aclr_worst_db']-baseline['aclr_worst_db'],**value))
    table(run/f'step_pairs{suffix}.csv',pairs);table(run/f'communication_cases{suffix}.csv',meta_rows)
   print('COMM',tag,len(seeds),'seeds',gains,flush=True)
if __name__=='__main__': main()
