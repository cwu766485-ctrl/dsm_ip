"""Recompute the user's paired audit and weighted real RF spectral power on original D1 captures."""
import csv,sys,json
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[4];sys.path.insert(0,str(ROOT/'research/v2/round2/models'))
from communication import raw,unpack,START,N0,N,FS,table,metric
R2=ROOT/'runs/dsm_v20_round2/20261219-231112-e470bad-r2'
def wave(case,step):
 with (case/'d1_packed.csv').open() as f:
  d=np.array([np.stack([unpack(r[a],32) for a in 'iq'],axis=1) for r in csv.DictReader(f)]).reshape(-1,2)
 return raw(d,step)[START*8:(START+N0)*8]
def spectrum(bits,ix):
 y=(2*bits.astype(float)-1).mean(1);a=np.fft.rfft(y)/len(y);weight=np.full(len(a),2.);weight[0]=1.;weight[-1]=1.;p=weight*abs(a)**2
 assert np.isclose(p.sum(),np.mean(y*y),rtol=1e-12,atol=1e-14)
 c=N//4;d=int(max(ix));k=np.arange(len(p));main=(abs(k-c)<=d);near=(abs(k-c)>d)&(abs(k-c)<=3*d);far=~(main|near);allout=~main
 peak=int(np.argmax(np.where(allout,p,-1)));mp=p[main].sum();db=lambda v:10*np.log10(max(v,1e-30)/max(mp,1e-30))
 result=dict(total_power=float(p.sum()),main_power=float(mp),center_bin_power=float(p[c]),dc_power=float(p[0]),nyquist_power=float(p[-1]),near_power=float(p[near].sum()),far_power=float(p[far].sum()),oob_power_weighted=float(p[allout].sum()),peak_bin=peak,peak_hz=float(peak*FS/N),peak_relative_integrated_main_db=db(p[peak]))
 for m in (1,1.5,2,3,5):result[f'ideal_filter_{m:g}_oob_power']=float(p[(abs(k-c)>d)&(abs(k-c)<=m*d)].sum())
 return result
def main(run):
 user=list(csv.DictReader((run/'backup/DSM_V20_STEP_Paired_Audit.csv').open()));assert len(user)==128
 source={(int(x['bw']),int(x['rms_target']),int(x['seed']),int(x['step'])):x for x in csv.DictReader((R2/'step_pairs.csv').open()) if x['split']=='holdout' and x['scope']=='fixed_gain_match'}
 output=[];rows=[]
 for r in user:
  bw,rms,seed,step,gain=[int(r[k]) for k in ('bw_MHz','rms_target','seed','step','gain_q14')]
  a=source[bw,rms,seed,step];base=source[bw,rms,seed,7168];assert abs(float(a['main_diff_db'])-float(r['main_diff_db']))<1e-10
  c1=R2/'comm'/f'b{bw}_r{rms}_s{seed}_g16384';c2=R2/'comm'/f'b{bw}_r{rms}_s{seed}_g{gain}'
  ref=np.load(c1/'reference.npz');ix=ref['ix'];bits1=wave(c1,7168);bits2=wave(c2,step);s1=spectrum(bits1,ix);s2=spectrum(bits2,ix)
  old1=metric(bits1,ix,ref['ref']);old2=metric(bits2,ix,ref['ref'])
  assert np.isclose(old1['oob_power'],float(r['base_oob_power'])) and np.isclose(old2['oob_power'],float(r['cand_oob_power']))
  rows.append(dict(r,**{f'base_{k}':v for k,v in s1.items()},**{f'cand_{k}':v for k,v in s2.items()}))
  output.append(dict(bw=bw,rms=rms,seed=seed,step=step,matched=r['matched'],legacy_oob_delta_pct=r['oob_power_rel_pct'],weighted_oob_delta_pct=100*(s2['oob_power_weighted']/s1['oob_power_weighted']-1),near_delta_pct=100*(s2['near_power']/max(s1['near_power'],1e-30)-1),far_delta_pct=100*(s2['far_power']/max(s1['far_power'],1e-30)-1),peak_delta_db=s2['peak_relative_integrated_main_db']-s1['peak_relative_integrated_main_db']))
 table(run/'step_spectral.csv',rows);table(run/'step_spectral_delta.csv',output);print('STEP audit',len(rows),sum(x['matched']=='True' for x in rows),'matched, 128 legacy comparisons and Parseval PASS')
if __name__=='__main__':main(Path(sys.argv[1]))
