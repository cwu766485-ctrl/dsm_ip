"""Check real front-end against the frozen integer oracle; repeat one holdout."""
import csv,hashlib,json,sys
from pathlib import Path
import numpy as np
from communication import ROOT,capture,rows,unpack,table
sys.path.insert(0,str(ROOT/'verification/uvm/refmodel/python'))
from dsm_refmodel.thermo5 import run_centered_cubic_ef2_inputs

def main(run):
 result=[]
 for bw in (20,100):
  for rms in (2800,4500,6500):
   c=run/'comm'/f'b{bw}_r{rms}_s1000_g16384';data=np.load(c/'reference.npz');src=data['source'];gain=int(data['gain']);i=src[:,0].reshape(-1,8).tolist();q=src[:,1].reshape(-1,8).tolist();v=run_centered_cubic_ef2_inputs(i,q,[1]+[0]*(len(i)-1),[gain]*len(i));exp=np.array(v).transpose(0,2,1).reshape(-1,2);got=np.array([np.stack([unpack(r[a],32) for a in 'iq'],axis=1) for r in rows(c/'d1_packed.csv')]).reshape(-1,2);assert np.array_equal(exp,got),(c,np.flatnonzero(exp!=got)[:2]);result.append(dict(status='REAL_RTL_VS_FROZEN_ORACLE_PASS',case=c.name,complex_samples=len(got),i_q_values=2*len(got)));print(c.name,len(got),flush=True)
 c=run/'comm'/'b20_r4500_s2000_g16384';data=np.load(c/'reference.npz');repeat=capture(run,'holdout_repeat_b20_r4500_s2000',2000,20,4500,float(data['scale']),16384);p=run/'comm'/repeat[4]['case']; hashes={}
 for fn in ('d0.mem','d1_packed.csv','d4_packed.csv'):
  a=hashlib.sha256((c/fn).read_bytes()).hexdigest();b=hashlib.sha256((p/fn).read_bytes()).hexdigest();assert a==b,(fn,a,b);hashes[fn]=a
 (run/'holdout_repeat.json').write_text(json.dumps({'status':'PASS','original':c.name,'new':p.name,'sha256':hashes},indent=2))
 extra=capture(run,'stress_noncoherent_tone_corrected',999,100,4500,1,16384,'noncoherent_tone');table(run/'communication_stress_corrected.csv',[extra[4]])
 table(run/'upstream_oracle.csv',result)
if __name__=='__main__':main(Path(sys.argv[1]))
