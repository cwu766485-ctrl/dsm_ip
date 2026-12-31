"""Check the second-interpolator FIFO without treating it as arithmetic."""
import csv,hashlib,sys
from collections import deque
from pathlib import Path
ROOT=Path(__file__).resolve().parents[4];sys.path.insert(0,str(ROOT/'research/v2/round2/models'))
from communication import table,unpack
from align import load_d1
import numpy as np
if __name__=='__main__':
 r=Path(sys.argv[1]);out=[]
 for c in sorted((r/'preprobe').glob('R??')):
  prior=r/'reprobe'/c.name;stream=load_d1(next(c.glob('*.d1.csv'))); expected=list(stream.values()); pre=list(csv.DictReader(next(c.glob('*.d1pre.csv')).open()));events={int(e['time_ps']):int(e['epoch']) for e in csv.DictReader(next(c.glob('*.events.csv')).open())}
  q=deque();got=put=drop=0;epoch=None
  for x in pre:
   time=int(x['time_ps']);ep=int(x['epoch']);rst=x['rst']=='1';late=rst and time in events and epoch is not None
   if not late and ep!=epoch:drop+=len(q);q.clear();epoch=ep
   if rst:
    if x['get']=='1':
     value=np.array([unpack(x[k],32) for k in ('get_i','get_q')]);assert q and np.array_equal(value,q.popleft()),(c.name,x['cycle']);assert np.array_equal(value,expected[got]),(c.name,x['cycle'],got);got+=1
    if x['put']=='1':q.append(np.array([unpack(x[k],32) for k in ('put_i','put_q')]));put+=1
   if late:drop+=len(q);q.clear();epoch=events[time]
  assert got==len(expected) and put==got+drop+len(q),(c.name,got,put,drop,len(q),len(expected))
  hashes=[]
  for suffix in ('*.d1.csv','*.d2.csv','*.cycles.csv'):
   a=next(c.glob(suffix));b=next(prior.glob(suffix));assert hashlib.sha256(a.read_bytes()).digest()==hashlib.sha256(b.read_bytes()).digest(),(c.name,suffix);hashes.append(suffix)
  out.append(dict(case=c.name,status='PASS',put_words=put,get_words=got,reset_discard=drop,final_fifo_words=len(q),d1_values=got*64,matching_prior_traces=' '.join(hashes)))
 table(r/'pre_fifo.csv',out);print('D1_pre',len(out),'cases',sum(x['d1_values'] for x in out))
