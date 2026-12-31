"""Aggregate paired measurements Soundly: FFT frames then devices, not mixed units."""
import csv,json,sys,re,math,statistics
from collections import defaultdict
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[4]
sys.path.insert(0,str(ROOT/'research/v2/round2/models'))
from communication import table

def allrows(files): return [r for f in files for r in csv.DictReader(f.open())]
def percentile(x,p):return float(np.percentile(x,p)) if len(x) else None

def step_summary(run):
 data=allrows(sorted(run.glob('step_pairs_*[0-9].csv'))+sorted(run.glob('gain_control_*[0-9].csv')));table(run/'step_pairs.csv',data)
 groups=defaultdict(list)
 for r in data:groups[tuple(r[k] for k in ('bw','rms_target','step','scope','split'))].append(r)
 out=[]
 for key,v in sorted(groups.items()):
  matched=[r for r in v if r['matched']=='True'];x=matched;delta=[float(r['fit_change_pct']) for r in x];adj=[float(r['aclr_change_db']) for r in x];all_delta=[float(r['fit_change_pct']) for r in v]
  qualifies=bool(x and ((percentile(delta,50)<=-10 and percentile(adj,10)>=-.2) or (percentile(adj,50)>=1 and percentile(delta,50)<=2)))
  out.append(dict(direction='S',bw=key[0],rms=key[1],candidate=key[2],scope=key[3],split=key[4],n=len(v),matched=len(x),unmatched=len(v)-len(x),matched_fraction=len(x)/len(v),p50_error_change_pct=percentile(delta,50),p10_error_change_pct=percentile(delta,10),p90_error_change_pct=percentile(delta,90),p50_aclr_delta_db=percentile(adj,50),p10_aclr_delta_db=percentile(adj,10),all_p50_error_change_pct=percentile(all_delta,50),all_p90_error_change_pct=percentile(all_delta,90),max_abs_main_diff_db=max(abs(float(r['main_diff_db'])) for r in v),p50_fit_error_pct=percentile([float(r['fit_error_pct']) for r in v],50),p50_raw_error_pct=percentile([float(r['raw_error_pct']) for r in v],50),worst_aclr_db=min(float(r['aclr_worst_db']) for r in v),worst_max_spur_dbc=max(float(r['max_spur_dbc']) for r in v),gain_q14=v[0]['gain_q14'],threshold_matched_subset=qualifies))
 table(run/'step_summary.csv',out);return out

def dem_summary(run):
 groups=defaultdict(lambda:defaultdict(list));keys=('bw','rms','step','scope','split','gain_sigma_pct','skew_sigma_ps');fields=('total_error_sq','fit_error_pct','mis_error_sq','aclr_worst','spur_dbc','flips','simultaneous_fraction','min_pulse_positions','raw_error_pct')
 for file in (run/'dem_pairs.csv',run/'dem_step_pairs.csv'):
  if not file.exists():continue
  for r in csv.DictReader(file.open()):
   key=tuple(r[k] for k in keys); groups[key][(r['algorithm'],int(r['device']))].append([float(r[k]) for k in fields])
 rng=np.random.default_rng(20261219);out=[]
 for key,group in sorted(groups.items()):
  algs=sorted({k[0] for k in group});devs=sorted({k[1] for k in group});av={a:np.array([np.mean(group[a,d],axis=0) for d in devs]) for a in algs};b=av['Y0'];
  baseline=np.maximum(b[:,0],1e-30); best=min(('YD','Y2','Y2BP'),key=lambda a:np.median(np.sqrt(av[a][:,0]/baseline)))
  for a,values in av.items():
   delta=100*(np.sqrt(values[:,0]/baseline)-1);strong=100*(np.sqrt(values[:,0]/np.maximum(av[best][:,0],1e-30))-1);aclr=values[:,3]-b[:,3];spur_improvement=b[:,4]-values[:,4];spur_strong=av[best][:,4]-values[:,4];flip=100*(values[:,5]/np.maximum(b[:,5],1e-30)-1);boot=np.median(delta[rng.integers(0,len(devs),(1000,len(devs)))],axis=1);qual=bool(((np.median(delta)<=-5 and np.median(strong)<=-5) or (np.median(spur_improvement)>=3 and np.median(spur_strong)>=3)) and np.max(flip)<=5 and np.percentile(aclr,10)>=-.2)
   out.append(dict(direction='Y',**dict(zip(keys,key)),candidate=a,devices=len(devs),frames=len(group[a,devs[0]]),strongest_simple=best,p50_error_change_pct=percentile(delta,50),p10_error_change_pct=percentile(delta,10),p90_error_change_pct=percentile(delta,90),worst_error_change_pct=float(np.max(delta)),worst_device=devs[int(np.argmax(delta))],bootstrap_p025=percentile(boot,2.5),bootstrap_p975=percentile(boot,97.5),p50_vs_strongest_pct=percentile(strong,50),p50_error_pct=percentile(100*np.sqrt(values[:,0]),50),p50_fit_error_pct=percentile(values[:,1],50),p50_mis_error_pct=percentile(100*np.sqrt(values[:,2]),50),p50_aclr_delta_db=percentile(aclr,50),p10_aclr_delta_db=percentile(aclr,10),p50_spur_improvement_db=percentile(spur_improvement,50),p50_spur_vs_strongest_db=percentile(spur_strong,50),max_flip_change_pct=float(np.max(flip)),p50_simultaneous_fraction=percentile(values[:,6],50),min_pulse_positions=min(x[7] for a0,d in group if a0==a for x in group[a0,d]),threshold_hypothetical=qual))
 table(run/'dem_summary.csv',out);return out

def extract_ppa(run):
 out=[]
 for cfg in ('A0','A1opt_tool','A1opt','K2','K4','B1G8'):
  d=run/'synthesis'/cfg;log=(d/'dc.log').read_text(errors='replace') if (d/'dc.log').exists() else ''
  complete=(d/'exit.txt').exists() and (d/'exit.txt').read_text().strip()=='0' and f'\nR2_SYNTH_COMPLETE {cfg}\n' in log and all((d/f).exists() for f in ('area.rpt','qor.rpt','timing.rpt','vectorless_power.rpt'))
  row=dict(candidate=cfg,scope='single EF1 branch I/Q plus bridge',status='SYNTHESIZED_DC' if complete else 'HOLD',library='TSMC28 RVT ssg0p81vm40c',cycle_ns=4.571428,area_um2='',sequential_area_um2='',sequential_cells='',setup_slack_ns='',hold='',hold_violating_paths='',max_transition_violations='',max_cap_violations='',vectorless_dynamic_mw='',vectorless_leakage_mw='',power_evidence='DC vectorless low effort; no activity annotation or window',source=str(d),limitation='No matched activity power; no independent PT mapping replay or physical layout')
  if complete:
   area=(d/'area.rpt').read_text();timing=(d/'timing.rpt').read_text();power=(d/'vectorless_power.rpt').read_text();qor=(d/'qor.rpt').read_text();
   def number(s,pat):return float(re.search(pat,s,re.M)[1].replace(',',''))
   row.update(area_um2=number(area,r'^Total cell area:\s+([\d.,]+)'),sequential_area_um2=number(area,r'^Noncombinational area:\s+([\d.,]+)'),sequential_cells=int(number(area,r'^Number of sequential cells:\s+([\d,]+)')),setup_slack_ns=min(map(float,re.findall(r'slack \(\w+\)\s+(-?[\d.]+)',timing))))
   for k,pat in [('vectorless_dynamic_mw',r'Total Dynamic Power\s*=\s*([\d.]+)\s+(mW|uW|nW)'),('vectorless_leakage_mw',r'Cell Leakage Power\s*=\s*([\d.]+)\s+(mW|uW|nW)')]:
    m=re.search(pat,power)
    if m:row[k]=float(m[1])*{'mW':1,'uW':.001,'nW':.000001}[m[2]]
   m=re.search(r'Worst Hold Violation:\s+(-?[\d.]+)',qor);row['hold']=m[1] if m else 'NOT_IN_REPORT'
   for field,pat in [('hold_violating_paths',r'No. of Hold Violations:\s+([\d.]+)'),('max_transition_violations',r'Max Trans Violations:\s+([\d.]+)'),('max_cap_violations',r'Max Cap Violations:\s+([\d.]+)')]:
    match=re.search(pat,qor);row[field]=float(match[1]) if match else 'NA'
  else:row['limitation']='Incomplete or rejected DC run; see local log; no result inferred'
  out.append(row)
 for g in (4,8):
  for share in (0,1):
   cfg=f'G{g}_S{share}';d=run/'group_synthesis'/cfg;log=(d/'dc.log').read_text(errors='replace') if (d/'dc.log').exists() else ''
   complete=(d/'exit.txt').exists() and (d/'exit.txt').read_text().strip()=='0' and '\nR2_GROUP_SYNTH_COMPLETE\n' in log and (d/'area.rpt').exists()
   row=dict(candidate=cfg,scope=f'combinational four-branch G{g} group only',status='SYNTHESIZED_DC' if complete else 'HOLD',library='TSMC28 RVT ssg0p81vm40c',cycle_ns=3.571428,area_um2='',sequential_area_um2='',sequential_cells='',setup_slack_ns='',hold='NA',hold_violating_paths='NA',max_transition_violations='NA',max_cap_violations='NA',vectorless_dynamic_mw='',vectorless_leakage_mw='',power_evidence='NOT_RUN',source=str(d),limitation='Standalone combinational group; no integrated prefix, feedback or valid-control PPA')
   if complete:
    row['area_um2']=float(re.search(r'^Total cell area:\s+([\d.]+)',(d/'area.rpt').read_text(),re.M)[1]);row['setup_slack_ns']=min(map(float,re.findall(r'slack \(\w+\)\s+(-?[\d.]+)',(d/'timing.rpt').read_text())));row['sequential_area_um2']=0;row['sequential_cells']=0
   out.append(row)
 table(run/'ppa.csv',out);return out

def main(run):
 s=step_summary(run);y=dem_summary(run);p=extract_ppa(run)
 # Combined compact summary with separate evidence labels and consistent row schema.
 summary=[]
 for r in s: summary.append(dict(direction='S',candidate=r['candidate'],bucket=f"{r['bw']}MHz RMS{r['rms']}",scope=r['scope'],split=r['split'],n=r['n'],matched=r['matched'],p50_delta=r['p50_error_change_pct'],p10_delta=r['p10_error_change_pct'],p90_delta=r['p90_error_change_pct'],aclr_p10=r['p10_aclr_delta_db'],threshold=r['threshold_matched_subset'],evidence='RTL_D1_MODEL'))
 for r in y: summary.append(dict(direction='Y',candidate=r['candidate'],bucket=f"{r['bw']}MHz RMS{r['rms']} STEP{r['step']}",scope=f"{r['scope']} gain{r['gain_sigma_pct']} skew{r['skew_sigma_ps']}",split=r['split'],n=r['devices'],matched='NA',p50_delta=r['p50_error_change_pct'],p10_delta=r['p10_error_change_pct'],p90_delta=r['p90_error_change_pct'],aclr_p10=r['p10_aclr_delta_db'],threshold=r['threshold_hypothetical'],evidence='REAL_RTL_OR_RTL_D1_WITH_HYPOTHETICAL_CHANNEL'))
 table(run/'summary.csv',summary)
 print('STEP rows',len(s),'DEM strata',len(y),'PPA rows',len(p),flush=True)
if __name__=='__main__':main(Path(sys.argv[1]))
