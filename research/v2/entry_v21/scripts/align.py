"""Check frozen A0 and candidate-specific state timing plus tagged payload against the independent integer oracle."""
import csv,sys,re,json
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[4];sys.path.insert(0,str(ROOT/'research/v2/round2/models'))
from align import load_d1,csvrows,sat,pack,parse_vec,serial_reference,ZERO,align as a0_align
from communication import table
def candidate(case,D):
 P=32-D;inputs=load_d1(next(case.glob('*.d1.csv')));serial,res_ref=serial_reference(inputs);cy=csvrows(next(case.glob('*.cycles.csv')));ev={int(x['time_ps']):int(x['epoch']) for x in csvrows(next(case.glob('*.events.csv')))};d2={(int(x['epoch']),int(x['id']),int(x['b'])):x for x in csvrows(next(case.glob('*.d2.csv')))}
 traces={}
 for file in case.glob('*.candidate.csv'):
  b=int(re.search(r'g_branch\[(\d)\]',file.name)[1]);traces[b]={(int(r['cycle']),r['phase']):r for r in csvrows(file)}
 assert len(traces)==4
 epoch=None;ids={};accepted=payload=fill=stall=discard=checks=0;events=[];consumed=set();lat=[];accept_cyc={}
 init=[int('6'*16,16)]*4
 def reset(ep):
  nonlocal epoch,pipe,slots,v,r,pad,bank,tid,bridge_valid,bridge,bt,discard
  if epoch is not None:discard+=sum(t is not None for t in [pipe[1],*[t for _,t in slots],*[t for _,t in pad],bt])
  epoch=ep;pipe=(ZERO.copy(),None);slots=[(ZERO.copy(),None) for _ in range(D)];v=ZERO.copy();r=np.zeros((4,2),np.int64);pad=[(init.copy(),None) for _ in range(P+1)];bank=tid=bridge_valid=False;bridge=[0]*4;bt=None
 def verify(c,phase):
  nonlocal checks
  for b in range(4):
   a=traces[b].get((int(c['cycle']),phase));assert a is not None,(case,c['cycle'],phase)
   for key,exp in [('stage_i',slots[-1][0][b,0]),('stage_q',slots[-1][0][b,1]),('v_i',v[b,0]),('v_q',v[b,1])]:
    got=parse_vec(a[key],5);assert np.array_equal(got,exp),(case,c['cycle'],phase,b,key,got.tolist(),exp.tolist());checks+=len(exp)
   for key,exp in [('res_i',r[b,0]),('res_q',r[b,1]),('pad',pad[-1][0][b]),('bank',bank),('valid',tid)]:
    assert int(a[key],16)==int(exp),(case,c['cycle'],phase,b,key,a[key],int(exp));checks+=1
 for c in cy:
  ep=int(c['epoch']);n=int(c['cycle']);rst=c['rst_n']=='1';late=rst and int(c['time_ps']) in ev and epoch is not None and ep!=epoch;new=ep
  if late:ep=epoch
  if ep!=epoch:reset(ep)
  if not rst:continue
  ready=not bridge_valid or c['pa_ready']=='1111';assert ready==(c['in_ready']=='1');assert c['pa_valid']==('1111' if bridge_valid else '0000')
  verify(c,'pre')
  if bridge_valid:
   got=[int(c[f'plane{b}'],16) for b in range(4)];assert got==bridge,(case,n,got,bridge)
   if c['pa_ready']=='1111':
    if bt is None:fill+=1
    else:assert bt not in consumed and got==serial[bt];consumed.add(bt);payload+=1;lat.append(n-accept_cyc[bt])
   else:stall+=1
  if ready:
   bridge_valid=tid
   if tid:bridge,bt=pad[-1];pad[-1]=(pad[-1][0],None)
   else:bt=None
   if bank:
    prefix,tag=slots[-1];v=(prefix+r[:,:,None])&131071;r=v[:,:,-1]&65535
    if tag is not None:assert np.array_equal(r,res_ref[tag])
    pad=[(pack(v.copy()),tag)]+pad[:-1];slots=[pipe]+slots[:-1]
   tid=bank;bank=c['in_valid']=='1'
   if bank:
    idx=ids.get(ep,0);ids[ep]=idx+1;key=(ep,idx);accepted+=1;accept_cyc[key]=n;z=sat(inputs[key])
    for b in range(4):
     for axis,key2 in enumerate(('ival','qval')):assert np.array_equal((parse_vec(d2[(ep,idx,b)][key2],4)+32768)&65535,z[b,axis])
    pipe=(np.cumsum(z,axis=2)&131071,key)
   else:pipe=(ZERO.copy(),None)
  if late:reset(new)
  verify(c,'post')
 inflight=sum(t is not None for t in [pipe[1],*[t for _,t in slots],*[t for _,t in pad],bt])
 # Tag in the narrow pipeline must persist through a bank bubble. Tag accounting independently verified at actual outputs.
 assert accepted==len(inputs) and len(consumed)==payload
 result=dict(case=case.name,status='PASS',accepted=accepted,payload=payload,fill=fill,compared_bits=(payload+fill)*256,stall_cycles=stall,reset_discard=discard,inflight=inflight,state_checks=checks,min_latency=min(lat,default=None),max_latency=max(lat,default=None))
 return result
def main(run):
 out=[]
 for variant in ('A0','G8','K4'):
  for c in sorted((run/'uvm'/variant).glob('R??')):
   try:r=a0_align(c) if variant=='A0' else candidate(c,2 if variant=='G8' else 8)
   except Exception as e:
    r=dict(case=c.name,status='FAIL',first_difference=str(e))
   r['variant']=variant;(c/'v21_alignment.json').write_text(json.dumps(r,indent=2));print(variant,c.name,r['status'],r.get('first_difference',''),flush=True);out.append(r)
 keys=sorted(set().union(*(r.keys() for r in out)))
 with (run/'alignment.csv').open('w',newline='') as f:
  w=csv.DictWriter(f,keys);w.writeheader();w.writerows(out)
if __name__=='__main__':main(Path(sys.argv[1]))
