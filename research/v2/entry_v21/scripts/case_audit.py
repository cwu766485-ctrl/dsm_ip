"""Verify D1 FIFO accounting, vector identity and trace comparison for every UVM case."""
import csv,hashlib,json,sys
from collections import deque
from pathlib import Path
run=Path(sys.argv[1]);rows=[]
def read(path):
    with path.open() as f:return list(csv.DictReader(f))
def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()
def pack(words):return ''.join(f'{int(w)&65535:04x}' for w in reversed(list(words)))
for v in ('A0','G8','K4'):
    for c in sorted((run/'uvm'/v).glob('R??')):
        a=run/'uvm/A0'/c.name
        result=json.loads((c/'result.json').read_text());assert result['status']=='PASS' and all(x==0 for x in result['uvm_counts'].values())
        assert result['vectors']==json.loads((a/'result.json').read_text())['vectors']
        d1=read(next(c.glob('*.d1.csv')));expected=[tuple(pack(x[f'{k}{i}'] for i in range(32)) for k in 'iq') for x in d1]
        events={int(x['time_ps']):int(x['epoch']) for x in read(next(c.glob('*.events.csv')))}
        q=deque();got=put=drop=0;epoch=None
        for x in read(next(c.glob('*.d1pre.csv'))):
            time=int(x['time_ps']);ep=int(x['epoch']);rst=x['rst']=='1';late=rst and time in events and epoch is not None
            if not late and ep!=epoch:drop+=len(q);q.clear();epoch=ep
            if rst:
                if x['get']=='1':
                    value=x['get_i'].lower(),x['get_q'].lower();assert q and value==q.popleft() and value==expected[got],(v,c.name,x['cycle']);got+=1
                if x['put']=='1':q.append((x['put_i'].lower(),x['put_q'].lower()));put+=1
            if late:drop+=len(q);q.clear();epoch=events[time]
        assert got==len(expected) and put==got+drop+len(q),(v,c.name,got,put,drop,len(q))
        equal=[];different=[]
        for suffix in ('*.d0.csv','*.d1pre.csv','*.d1.csv','*.d2.csv','*.cycles.csv','*.outer.csv','*.config.csv','*.events.csv'):
            (equal if sha(next(c.glob(suffix)))==sha(next(a.glob(suffix))) else different).append(suffix)
        rows.append(dict(variant=v,case=c.name,status='PASS',seed=result['seed'],profile=result['profile'],uvm_error=0,uvm_fatal=0,d1pre_put=put,d1pre_get=got,d1pre_reset_discard=drop,d1pre_inflight=len(q),vector_identity=True,byte_identical_traces=' '.join(equal),different_trace_files=' '.join(different),result=str(c/'result.json')))
with (run/'cases.csv').open('w') as f:
    wr=csv.DictWriter(f,fieldnames=rows[0].keys());wr.writeheader();wr.writerows(rows)
print('UVM case and FIFO audit PASS',len(rows));print('Trace differences:',[(x['variant'],x['case'],x['different_trace_files']) for x in rows if x['different_trace_files']])
