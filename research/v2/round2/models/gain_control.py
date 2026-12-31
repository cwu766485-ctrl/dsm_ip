"""Fixed 7168 gain-only near the edge of the 0.05 dB matched-power window."""
import csv,sys
from pathlib import Path
from communication import capture,measure,table
if __name__=='__main__':
 run=Path(sys.argv[1]);bw,rms=map(int,sys.argv[2].split(','));settings=next(csv.DictReader((run/f'step_settings_{bw}_{rms}.csv').open()));scale=float(settings['source_scale']);out=[]
 # 0.995 of unity is fixed analytically before testing; no test frame retuning.
 g=16302
 for sd in [*range(1000,1008),*range(2000,2032)]:
  base=capture(run,f'b{bw}_r{rms}_s{sd}_g16384',sd,bw,rms,scale,16384);cand=capture(run,f'b{bw}_r{rms}_s{sd}_g{g}',sd,bw,rms,scale,g);d,ix,ref,*_=base;v=measure(cand[0],ix,ref,7168);b=measure(d,ix,ref,7168);diff=v['main_db']-b['main_db']
  out.append(dict(status='RTL_D1_MODEL',bw=bw,rms_target=rms,seed=sd,split='screen' if sd<2000 else 'holdout',step=7168,scope='gain_only_near_match',gain_q14=g,real_d1_rms=cand[4]['actual_rms'],papr_db=cand[4]['papr_db'],reference_power_db=b['main_db'],main_diff_db=diff,matched=abs(diff)<=.05,fit_change_pct=100*(v['fit_error_pct']/b['fit_error_pct']-1),aclr_change_db=v['aclr_worst_db']-b['aclr_worst_db'],**v))
  table(run/f'gain_control_{bw}_{rms}.csv',out)
 print('gain control',bw,rms,len(out),flush=True)
