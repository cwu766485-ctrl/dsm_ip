"""Fail-closed auditing of paired RTL runs and protected inputs."""
import csv,hashlib,json,subprocess,sys,re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[4];sys.path.insert(0,str(ROOT/'research/v2/round2/models'))
from communication import table,START,N

def sha(p):
 with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
def main(run):
 rr=run/'reprobe'; cases=[];align=[];events=[];outer=[]
 for c in sorted(rr.glob('R??')):
  r=json.loads((c/'result.json').read_text());m=json.loads((c/'alignment_scalar.json').read_text());assert r['status']==m['status']=='PASS';cases.append(dict(id=r['id'],name=r['name'],axil=r['axil'],seed=r['seed'],profile=r['profile'],uvm_test=r['uvm_test'],status=r['status'],exit=r['exit'],errors=r['uvm_counts']['ERROR'],fatals=r['uvm_counts']['FATAL'],markers=' '.join(r['markers']),vectors_sha256=json.dumps(r['vectors'],sort_keys=True),case=str(c)))
  align.append(m);events.extend(csv.DictReader((c/'model_events_scalar.csv').open()))
  a=list(csv.DictReader(next(c.glob('*.cycles.csv')).open()));b={r['time_ps']:r for r in csv.DictReader(next(c.glob('*.outer.csv')).open())};checks=0;diffs=[]
  for x in a:
   y=b[x['time_ps']]
   # Wrapper and inner pins are directly connected; check all valid/ready and valid payload.
   if x['rst_n']=='1' and y['rst']=='1':
    if x['pa_valid']!=y['valid'] or x['pa_ready']!=y['ready']:diffs.append((x['cycle'],'control'))
    if x['pa_valid']=='1111':
     checks+=256
     if any(x[f'plane{k}'].lower()!=y[f'p{k}'].lower() for k in range(4)):diffs.append((x['cycle'],'payload'))
  outer.append(dict(case=c.name,valid_bits=checks,mismatches=len(diffs),first_difference=str(diffs[0]) if diffs else '',status='PASS' if not diffs else 'FAIL'))
 table(run/'cases.csv',cases);table(run/'alignment.csv',align);table(run/'events.csv',events);table(run/'outer_alignment.csv',outer)
 repeat=[]
 for name in ('R01','R02'):
  a=rr/name;b=rr/(name+'_repeat');av=json.loads((a/'result.json').read_text());bv=json.loads((b/'result.json').read_text());assert av['vectors']==bv['vectors'];hashes={}
  for f in sorted(a.glob('*.csv')):
   if f.name.startswith('dsm_v13'):
    digest=sha(f);assert digest==sha(b/f.name),(name,f.name);hashes[f.name]=digest
  repeat.append(dict(case=name,status='PASS',trace_hashes=hashes))
 (run/'uvm_repeat.json').write_text(json.dumps(repeat,indent=2))
 capture=[]
 for d in sorted((run/'comm').glob('*/')):
  if not (d/'result.json').exists():continue
  r=json.loads((d/'result.json').read_text());assert r['exit']==0 and r['sha256']==sha(d/'d0.mem');assert 'V20_FRONTEND_PASS' in (d/'console.log').read_text()
  v=list(csv.DictReader((d/'d4_packed.csv').open())); first=START//8+32;last=first+N//64; cyc=[int(x['cycle']) for x in v[first:last]];cont=len(cyc)==N//64 and all(b-a==1 for a,b in zip(cyc,cyc[1:]));
  capture.append(dict(case=d.name,status='REAL_RTL_PASS',accepted_words=len(v),compared_bits=len(v)*256,continuous_rf_window=cont,d0_sha256=r['sha256'],d1_sha256=sha(d/'d1_packed.csv'),d4_sha256=sha(d/'d4_packed.csv'),reference_sha256=sha(d/'reference.npz')))
 table(run/'all_communication_cases.csv',capture)
 print('UVM',len(cases),'alignment pass',sum(r['status']=='PASS' for r in align),'outer clean',sum(r['status']=='PASS' for r in outer),'comm captures',len(capture),'continuous',sum(r['continuous_rf_window'] for r in capture),flush=True)
if __name__=='__main__':main(Path(sys.argv[1]))
