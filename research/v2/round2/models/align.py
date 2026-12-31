"""Cycle model of EF1 matrix advancement and output bridge; no latency search."""
import csv,json,re,sys
from pathlib import Path
import numpy as np
OFF=np.array([21504,7168,-7168,-21504],np.int64)[:,None,None]
ZERO=np.zeros((4,2,32),np.int64)

def csvrows(path):
 with path.open() as f:return list(csv.DictReader(f))
def load_d1(path):
 records=csvrows(path); return {(int(r['epoch']),int(r['id'])):np.array([int(r[f'{a}{k}']) for a in 'iq' for k in range(32)],np.int64).reshape(2,32) for r in records}
def sat(x,step=7168): return np.clip(x[None,:,:]+32768+np.array([3,1,-1,-3])[:,None,None]*step,0,65535)
def pack(v):
 y=v>>16; y[:,:,1:]^=y[:,:,:-1].copy()
 r=np.empty((4,64),np.uint64);r[:,0::2]=y[:,0,:]^np.arange(32)%2;r[:,1::2]=y[:,1,:]^(1-np.arange(32)%2)
 return [int(x) for x in (r << np.arange(64,dtype=np.uint64)).sum(axis=1)]
def parse_vec(s,width): return np.array([int(s[max(0,len(s)-width*(k+1)):len(s)-width*k],16) for k in range(len(s)//width)],dtype=np.int64)

def serial_reference(d1):
 out={};residues={};epoch=None
 for key,samples in d1.items():
  if key[0]!=epoch: residual=[[0,0] for _ in range(4)];epoch=key[0]
  words=[]
  for b,m in enumerate((3,1,-1,-3)):
   word=0
   for l in range(32):
    for a in range(2):
     z=min(65535,max(0,int(samples[a,l])+32768+m*7168))
     carry,residual[b][a]=divmod(residual[b][a]+z,65536)
     bit=carry^((l%2) if a==0 else (1-l%2))
     word|=bit<<(2*l+a)
   words.append(word)
  out[key]=words;residues[key]=np.array(residual,dtype=np.int64)
 return out,residues

def align(case):
 d1=load_d1(next(case.glob('*.d1.csv'))); cycles=csvrows(next(case.glob('*.cycles.csv'))); d2=csvrows(next(case.glob('*.d2.csv'))); d3={}
 for f in case.glob('*.d3.csv'):
  b=int(re.search(r'g_branch\[(\d)\]',f.name)[1]);d3[b]={(int(r['cycle']),r['phase']):r for r in csvrows(f)}
 scalar,scalar_res=serial_reference(d1)
 expected2={(int(x['epoch']),int(x['id']),int(x['b'])):x for x in d2}; assert len(expected2)==len(d1)*4
 checked=payload=fill=stalls=accepted=advances=discarded=reset_epochs=state_compares=d2_checks=0
 latencies=[]; accepted_cycle={}; consumed=[]; events=[]; faults=[]
 epoch=None; pipe=None; slots=None; bank=valid=bridge_valid=False; v=ZERO.copy();res=np.zeros((4,2),np.int64); bridge=[0]*4;out_tag=bridge_tag=None
 def reset(ep):
  nonlocal epoch,pipe,slots,bank,valid,bridge_valid,v,res,bridge,out_tag,bridge_tag,discarded,reset_epochs
  if epoch is not None:discarded+=sum(x is not None for x in [pipe[1] if pipe else None,*[t for _,t in slots],out_tag,bridge_tag])
  epoch=ep;pipe=(ZERO.copy(),None);slots=[(ZERO.copy(),None) for _ in range(32)];bank=valid=bridge_valid=False;v=ZERO.copy();res=np.zeros((4,2),np.int64);bridge=[0]*4;out_tag=bridge_tag=None;reset_epochs+=1
 def mismatch(c,field,exp,got):
  if len(faults)<20:faults.append(dict(cycle=c['cycle'],epoch=c['epoch'],field=field,expected=str(exp),actual=str(got)))
 def check_state(c,phase,expected_bank,expected_valid,tail,values,residual):
  nonlocal state_compares
  for b in range(4):
   r=d3[b].get((int(c['cycle']),phase))
   if not r:continue
   try:
    for key,exp in [('bank',255 if expected_bank else 0),('tid_valid',int(expected_valid))]:
     got=int(r[key],16);state_compares+=1
     if got!=exp:mismatch(c,f'b{b}/{phase}/{key}',exp,got)
    for key,exp,n in [('pi',tail[b,0],5),('pq',tail[b,1],5),('vi',values[b,0],5),('vq',values[b,1],5),('fi',np.repeat(residual[b,0],8),4),('fq',np.repeat(residual[b,1],8),4)]:
     got=parse_vec(r[key],n);state_compares+=len(exp)
     if not np.array_equal(exp,got):
      k=int(np.flatnonzero(exp!=got)[0]);mismatch(c,f'b{b}/{phase}/{key}[{k}]',exp[k],got[k])
   except ValueError as e:mismatch(c,f'b{b}/{phase}/unknown',None,str(e))
 ids={}; async_times={int(x['time_ps']):int(x['epoch']) for x in csvrows(next(case.glob('*.events.csv')))}
 for c in cycles:
  ep=int(c['epoch']);cyc=int(c['cycle']);rst=c['rst_n']=='1'
  late_reset=rst and int(c['time_ps']) in async_times and epoch is not None and ep!=epoch
  next_epoch=ep
  if late_reset: ep=epoch
  if ep!=epoch or slots is None:
   reset(ep);events.append(dict(case=case.name,cycle=cyc,epoch=ep,kind='reset',id=''))
  if not rst:
   if bank or valid or bridge_valid:reset(ep)
   continue
  ready=not bridge_valid or c['pa_ready']=='1111'; actual_ready=c['in_ready']=='1'; iv=c['in_valid']=='1'
  if ready!=actual_ready:mismatch(c,'in_ready',ready,actual_ready)
  if c['pa_valid']!=('1111' if bridge_valid else '0000'):mismatch(c,'pa_valid',bridge_valid,c['pa_valid'])
  check_state(c,'pre',bank,valid,slots[-1][0],v,res)
  if bridge_valid:
   actual=[int(c[f'plane{i}'],16) for i in range(4)]
   if actual!=bridge:mismatch(c,'D4',bridge,actual)
   if c['pa_ready']=='1111':
    checked+=256
    if bridge_tag is None:fill+=1
    else:
     payload+=1;latencies.append(cyc-accepted_cycle[bridge_tag]);consumed.append(bridge_tag)
     if actual!=scalar[bridge_tag]:mismatch(c,'independent_serial',scalar[bridge_tag],actual)
    events.append(dict(case=case.name,cycle=cyc,epoch=ep,kind='fill' if bridge_tag is None else 'payload',id='' if bridge_tag is None else bridge_tag[1]))
   else:stalls+=1;events.append(dict(case=case.name,cycle=cyc,epoch=ep,kind='stall',id=''))
  if ready:
   bridge_valid=valid
   if valid:bridge=pack(v.copy());bridge_tag=out_tag
   else:bridge_tag=None
   if bank:
    advances+=1; prefix,tag=slots[-1];v=(prefix+res[:,:,None])&131071;res=v[:,:,-1]&65535;out_tag=tag
    slots=[pipe]+slots[:-1]
    if tag is not None and not np.array_equal(res,scalar_res[tag]):mismatch(c,'independent_residual',scalar_res[tag],res)
    events.append(dict(case=case.name,cycle=cyc,epoch=ep,kind='bank_advance',id='' if tag is None else tag[1]))
   else:out_tag=None
   valid=bank;bank=iv
   if iv:
    id=ids.get(ep,0);ids[ep]=id+1; key=(ep,id); x=d1[key];accepted+=1;accepted_cycle[key]=cyc
    z=sat(x)
    for b in range(4):
     r=expected2[(ep,id,b)]
     for axis,k in enumerate(('ival','qval')):
      got=(parse_vec(r[k],4)+32768)&65535;d2_checks+=32
      if not np.array_equal(got,z[b,axis]):mismatch(c,f'D2_b{b}_{k}',z[b,axis].tolist(),got.tolist())
    prefix=np.cumsum(z,axis=2)&131071;pipe=(prefix,key)
    events.append(dict(case=case.name,cycle=cyc,epoch=ep,kind='accept',id=id))
   else:pipe=(ZERO.copy(),None)
  if late_reset:
   reset(next_epoch);events.append(dict(case=case.name,cycle=cyc,epoch=next_epoch,kind='async_reset_after_pre',id=''))
  check_state(c,'post',bank,valid,slots[-1][0],v,res)
 assert accepted==len(d1),(accepted,len(d1))
 assert len(consumed)==len(set(consumed))
 inflight=sum(x is not None for x in [pipe[1],*[t for _,t in slots],out_tag,bridge_tag]);
 result=dict(case=case.name,status='PASS' if not faults else 'FAIL',accepted=accepted,advances=advances,payload=payload,fill=fill,compared_bits=checked,payload_bits=payload*256,stall_cycles=stalls,reset_epochs=reset_epochs,reset_discard=discarded,inflight=inflight,min_latency=min(latencies,default=None),max_latency=max(latencies,default=None),d3_state_values=state_compares,d2_values=d2_checks,scalar_carries=len(d1)*256,first_difference=faults[0] if faults else None)
 (case/'alignment_scalar.json').write_text(json.dumps(result,indent=2)); (case/'alignment_scalar_faults.json').write_text(json.dumps(faults,indent=2));
 with (case/'model_events_scalar.csv').open('w',newline='') as f:
  w=csv.DictWriter(f,['case','cycle','epoch','kind','id']);w.writeheader();w.writerows(events)
 print(case.name,result,flush=True);return result
if __name__=='__main__':
 for arg in sys.argv[1:]:align(Path(arg))
