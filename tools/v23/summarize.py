"""Summarize paired spectrum research while retaining unmatched frames."""
import argparse
import math
import numpy as np
from pathlib import Path

from campaign import GROUPS, verification_pair, read_csv, serialize_csv


def as_numbers(row):
    converted={}
    for k,v in row.items():
        if k in ('bw','rms','seed','a','b','gain_q14'):
            converted[k] = int(v)
        elif k in ('kind','mode','d0_sha256','d1_sha256'):
            converted[k] = v
        else:
            converted[k] = float(v)
    return converted


def required_far_db(near_delta, far_delta):
    if math.isclose(near_delta,0,abs_tol=1e-30):
        return 0 if far_delta<0 else float('inf')
    if near_delta<0:
        return max(0,10*math.log10(far_delta/-near_delta)) if far_delta>0 else 0
    return float('inf')


def summarize(phase, pairs):
    groups = sorted({(r['bw'],r['rms'],r['mode']) for r in pairs})
    group_rows,atten_rows=[],[]
    for bw,rms,mode in groups:
        rows = [r for r in pairs if (r['bw'],r['rms'],r['mode'])==(bw,rms,mode)]
        ok = [r for r in rows if r['matched']]
        denom = len(rows)
        if not ok:
            group_rows.append(dict(phase=phase,bw=bw,rms=rms,mode=mode,total=denom,matched=0))
            continue
        def med(key):
            return float(np.median([r[key] for r in ok]))
        thresholds = [required_far_db(r['near_power_delta'],r['far_power_delta']) for r in ok]
        worst = max(zip(thresholds,ok),key=lambda item:item[0])
        group_rows.append(dict(phase=phase,bw=bw,rms=rms,mode=mode,total=denom,matched=len(ok),
                               unmatched_seeds=' '.join(str(r['seed']) for r in rows if not r['matched']),
                               near_median_pct=med('near_power_delta_pct'),far_median_pct=med('far_power_delta_pct'),
                               oob_median_pct=med('oob_power_delta_pct'),raw_median_pct_pt=med('raw_delta_pct'),
                               aclr_median_db=med('aclr_delta_db'), far_threshold_median_db=float(np.median(thresholds)),
                               far_threshold_worst_db=worst[0], far_threshold_worst_seed=worst[1]['seed'],
                               near_reductions=sum(r['near_power_delta']<0 for r in ok),
                               oob_increases=sum(r['oob_power_delta']>0 for r in ok)))
        for k in (field for field in rows[0] if field.startswith(('fir_', 'step_')) and field.endswith('_delta')):
            atten_rows.append(dict(phase=phase,bw=bw,rms=rms,mode=mode,mask=k.removesuffix('_delta'),
                                   wins=sum(r[k]<0 for r in ok),matched=len(ok),total=len(rows)))
    return group_rows,atten_rows


def main(run):
    groups,atten=[],[]
    for phase in ('historical','r0'):
        rows = [as_numbers(r) for r in read_csv(run/phase/'measurements.csv')]
        bases = {(r['bw'],r['rms'],r['seed']):r for r in rows if r['mode']=='base'}
        pairs = [verification_pair(r,bases[r['bw'],r['rms'],r['seed']]) for r in rows if r['mode']!='base']
        serialize_csv(run/f'{phase}_summary_pairs.csv',pairs)
        g,a=summarize(phase,pairs)
        groups.extend(g)
        atten.extend(a)
    serialize_csv(run/'groups.csv',groups)
    serialize_csv(run/'assumed_filters.csv',atten)
    print('Paired summaries',len(groups),'groups',len(atten),'filter rows')


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('run',type=Path)
    main(parser.parse_args().run)
