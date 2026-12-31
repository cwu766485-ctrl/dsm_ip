"""Find shortest tested input prefix retaining each deliberately injected failure."""
import csv,subprocess,sys
from pathlib import Path
from communication import table
if __name__=='__main__':
 run=Path(sys.argv[1]);lines=(run/'prefix/input.mem').read_text().splitlines();d=run/'faults/minimized';d.mkdir(exist_ok=True);rows=[]
 for fault in ('Q','GROUP','STALL','SIGN'):
  for n in (1,2,4,8,16,32,65,128,256,512,len(lines)):
   p=d/f'input_{n}.mem';p.write_text('\n'.join(lines[:n])+'\n');log=d/f'{fault}_{n}.log'
   with log.open('w') as f:rc=subprocess.run([str(run/'faults/simv'),f'+INPUT={p}',f'+FAULT_{fault}'],cwd=d,stdout=f,stderr=subprocess.STDOUT,timeout=30).returncode
   text=log.read_text();detected='DIFF word' in text and 'Fatal:' in text
   rows.append(dict(fault=fault,input_words=n,caught=detected,exit=rc,first_difference=next((l for l in text.splitlines() if 'DIFF word' in l),''),log=str(log)))
   if detected:break
 table(d/'results.csv',rows);assert all(any(x['fault']==f and x['caught'] for x in rows) for f in ('Q','GROUP','STALL','SIGN'))
