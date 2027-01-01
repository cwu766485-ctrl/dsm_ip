"""Replay historical V2.0 RTL and run frozen V2.3 R0/R1 research splits."""
import argparse
import csv
import hashlib
import io
import json
import platform
import sys
import zipfile
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

from historical import GAINS
from spectral import CENTER, N, N0, START, analyze, db_ratio, frontend, quantize

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'research/v2/round2/models'))
from communication import source, write_mem

GROUPS = tuple((bw,rms) for bw in (20,100) for rms in (2800,4500,6500))
SEEDS = {'r0': tuple(range(31000,31016)), 'train': tuple(range(32000,32016)),
         'holdout':tuple(range(42000,42064)), 'stress':tuple(range(51000,51004))}
STRESS = ('zero','two_tone','high_papr','boundary')
UNITY = 16384
PRIMARY_MASK = 'fir_edge_3_shift_+0'
BASE = (21504,7168,UNITY)
AB = ((15360,4096),(15360,5120),(15360,7168),(17408,6144))
UNIFORM = tuple((3*b,b) for b in (4096,5120,6144,7168))
PAIR_RESEARCH = 'HYPOTHETICAL_FILTER_ONLY'


def digest(array):
    return hashlib.sha256(array).hexdigest()


def sha(path):
    return digest(path.read_bytes())


def ihash(arr):
    return digest(np.ascontiguousarray(arr,dtype='<i2'))


def serialize_csv(path, rows):
    rows = list(rows)
    with path.open('w',newline='') as sink:
        fields = list(dict.fromkeys(k for row in rows for k in row))
        writer = csv.DictWriter(sink,fieldnames=fields,lineterminator='\n')
        writer.writeheader()
        writer.writerows(rows)


def read_csv(path):
    with path.open(newline='') as src:
        return list(csv.DictReader(src))


def write_json(path, value):
    path.write_text(json.dumps(value, sort_keys=True, indent=2, allow_nan=False)+'\n')


def read_capture(case, d0, gain):
    d1_rows = read_csv(case/'d1_packed.csv')
    d4_rows = read_csv(case/'d4_packed.csv')
    for rows in (d1_rows,d4_rows):
        if len(rows)!=len(d0)//8 or any(int(row['id']) != i for i,row in enumerate(rows)):
            raise ValueError(('handshake IDs',case.name,len(rows)))
    cols = [b''.join(int(r[axis],16).to_bytes(64,'little') for r in d1_rows) for axis in 'iq']
    d1 = np.column_stack([np.frombuffer(col,dtype='<i2') for col in cols]).astype(np.int64)
    predicted_d1 = frontend(d0,gain)
    mismatch = np.argwhere(predicted_d1 != d1)
    if len(mismatch):
        i,j = mismatch[0]
        raise ValueError(('D1 first difference',case.name,int(i),int(j),int(predicted_d1[i,j]),int(d1[i,j])))
    expected, _, _ = quantize(d1,*BASE[:2])
    expected_words = (expected.reshape(-1,64,4).astype(np.uint64) << np.arange(64,dtype=np.uint64)[None,:,None]).sum(axis=1)
    expected_words = np.concatenate((np.full((32,4),0x6666666666666666,dtype=np.uint64),expected_words[:-32]))
    observed = np.asarray([[int(row[f'p{i}'],16) for i in range(4)] for row in d4_rows],dtype=np.uint64)
    mismatch = np.argwhere(observed != expected_words)
    if len(mismatch):
        word,plane = mismatch[0]
        diff = int(observed[word,plane]^expected_words[word,plane])
        raise ValueError(('D4 first difference',case.name,int(word),int(plane),(diff&-diff).bit_length()-1))
    begin = START//8+32
    end = begin+N//64
    cycles = np.asarray([int(row['cycle']) for row in d4_rows[begin:end]])
    d1_cycles = np.asarray([int(row['cycle']) for row in d1_rows[begin-32:end-32]])
    if not (np.all(np.diff(cycles)==1) and np.all(np.diff(d1_cycles)==1)):
        raise ValueError(('noncontinuous comparison window',case.name))
    bits = ((observed[begin:end,None,:] >> np.arange(64,dtype=np.uint64)[None,:,None])&1).reshape(N,4).astype(np.uint8)
    record = dict(case=case.name, gain_q14=gain, d1_cycle_start=int(d1_cycles[0]),
                  d4_cycle_start=int(cycles[0]), d0_sha256=ihash(d0), d1_sha256=ihash(d1),
                  d1_capture_sha256=sha(case/'d1_packed.csv'), d4_capture_sha256=sha(case/'d4_packed.csv'),
                  d1_iq_values=d1.size, verified_d4_bits=observed.size*64, first_mismatch='')
    return d1,bits,record


def historical(archive, feedback, expected_pairs, out):
    with zipfile.ZipFile(feedback) as package:
        members = {name:digest(package.read(name)) for name in package.namelist() if name.startswith('step_settings_') or name in
                   ('clip_stats_communication.csv','step_pairs.csv','step_rtl_selected.csv')}
        pair_reader = csv.DictReader(io.StringIO(package.read('step_pairs.csv').decode()))
        legacy = {(int(r['bw']),int(r['rms_target']),int(r['seed']),int(r['step'])):r for r in pair_reader
                  if r['scope']=='fixed_gain_match' and r['split']=='holdout'}
        settings = {f'{bw}/{rms}':next(csv.DictReader(io.StringIO(package.read(f'step_settings_{bw}_{rms}.csv').decode())))
                    for bw,rms in GROUPS}
    alternate_audit = {(int(r['bw_MHz']),int(r['rms_target']),int(r['seed'])):r for r in read_csv(expected_pairs)}
    measures, comparisons, components, crossings, clips, closures, captures = [],[],[],[],[],[],[]
    for (bw,rms),(step,candidate_gain) in GAINS.items():
        for seed in range(2000,2032):
            tag = f'b{bw}_r{rms}_s{seed}'
            with np.load(archive/f'{tag}_g{UNITY}'/'reference.npz') as data:
                d0, ix, ref = (data[x] for x in ('source','ix','ref'))
            for gain in (UNITY,candidate_gain):
                case = archive/f'{tag}_g{gain}'
                with np.load(case/'reference.npz') as other:
                    if not np.array_equal(d0,other['source']):
                        raise ValueError(('paired D0 mismatch',case.name))
                mem = np.column_stack([
                    np.frombuffer(b''.join(int(line.split()[a],16).to_bytes(28,'little')
                                           for line in (case/'d0.mem').read_text().splitlines()),dtype='<i2')
                    for a in (0,1)])
                if not np.array_equal(d0,mem):
                    raise ValueError(('archived D0 MEM mismatch',case.name))
                d1,bits,capture = read_capture(case,d0,gain)
                captures.append(dict(capture,mem_sha256=sha(case/'d0.mem'),label='V20_VCS archive'))
                choices = [('base',7168,bits),('step_fixed_input',step,None)] if gain==UNITY else [('step_equal_power',step,None)]
                for mode, s, rtl_bits in choices:
                    key = dict(bw=bw,rms=rms,seed=seed,mode=mode,a=3*s,b=s,gain_q14=gain)
                    m,cb,pairs,clip,close,spectra = analyze(d1,ix,ref,3*s,s,decompose=True,bits=rtl_bits)
                    measures.append(dict(key,**m))
                    components.extend(dict(key,**r) for r in cb)
                    crossings.extend(dict(key,**r) for r in pairs)
                    clips.extend(dict(key,**r) for r in clip)
                    closures.append(dict(key,**close))
                    if (bw,rms,seed)==(20,6500,2000):
                        np.savez_compressed(out/f'sentinel_{mode}.npz',**spectra)
            base,fixed,candidate = measures[-3:]
            row = verification_pair(candidate,base)
            old = legacy[bw,rms,seed,step]
            audit = alternate_audit[bw,rms,seed]
            for computed,saved in ((row['main_delta_db'],old['main_diff_db']),
                                   (row['aclr_delta_db'],audit['aclr_worst_db_diff_db']),
                                   (base['legacy_oob'],audit['base_oob_power']),
                                   (candidate['legacy_oob'],audit['cand_oob_power']),
                                   (candidate['raw_d0_pct'],audit['cand_raw_error_pct'])):
                if not np.isclose(computed,float(saved),rtol=1e-10,atol=1e-11):
                    raise ValueError(('archive aggregate mismatch',bw,rms,seed,computed,saved))
            if row['matched'] != (audit['matched']=='True'):
                raise ValueError(('archive match disposition',bw,rms,seed))
            comparisons.extend((verification_pair(fixed,base),row))
    for name,rows in (('measurements',measures),('pairs',comparisons),('components',components),
                      ('cross_pairs',crossings),('clip',clips),('closure',closures),('captures',captures)):
        serialize_csv(out/f'{name}.csv',rows)
    write_json(out/'settings.json',dict(feedback_sha256=sha(feedback), pair_audit_sha256=sha(expected_pairs),
                                       feedback_members_sha256=members, source_settings=settings))
    print('Historical replay',len(captures),'D1/D4 captures,',len(comparisons)//2,'equal-power pairs',flush=True)


def verification_pair(candidate, base):
    lookup = ('bw','rms','seed','kind','mode','a','b','gain_q14')
    ids = {k:candidate[k] for k in lookup if k in candidate}
    dif = candidate['main_db']-base['main_db']
    result = dict(ids, baseline_mode=base['mode'], baseline_a=base['a'], baseline_b=base['b'],
                  baseline_gain_q14=base['gain_q14'], main_delta_db=dif, matched=abs(dif)<=0.05,
                  aclr_delta_db=candidate['aclr_worst_db']-base['aclr_worst_db'],
                  raw_delta_pct=candidate['raw_d0_pct']-base['raw_d0_pct'])
    fields = ('near_power','far_power','oob_power','legacy_oob',*(k for k in candidate if k.startswith(('step_','fir_'))))
    for label in fields:
        result[f'{label}_delta'] = candidate[label]-base[label]
        result[f'{label}_delta_pct'] = 100*result[f'{label}_delta']/max(base[label],1e-30)
    return result


def measure_frame(ident, d0, ix, ref, d1_by_gain, name, config, *, decompose=False):
    a,b,gain = config
    if gain not in d1_by_gain:
        d1_by_gain[gain] = frontend(d0,gain)
    d1 = d1_by_gain[gain]
    details = analyze(d1,ix,ref,a,b,decompose=decompose)
    m = details[0] if decompose else details
    key = dict(ident,mode=name,a=a,b=b,gain_q14=gain,d1_sha256=ihash(d1))
    return dict(key,**m), details[1:-1] if decompose else None


def source_cases(group, phase, scale):
    bw,rms = group
    kinds = STRESS if phase=='stress' else ('ofdm',)*len(SEEDS[phase])
    for seed,kind in zip(SEEDS[phase],kinds):
        d0,ix,ref,source_clip = source(seed,bw,rms,scale,kind)
        yield (dict(bw=bw,rms=rms,seed=seed,kind=kind,d0_sha256=ihash(d0),
                    source_clip=source_clip, source_scale=scale),d0,ix,ref)


def default_configs(group):
    bw,rms = group
    step,gain = GAINS.get(group,(5120,UNITY))
    return {'base':BASE,'gain_only_historical':(BASE[0],BASE[1],gain),
            'step_fixed_input':(3*step,step,UNITY),'step_equal_power':(3*step,step,gain)}


def quick_power(d1,ix,a,b):
    bits,*_ = quantize(d1,a,b)
    wave = (2.*bits[START*8:(START+N0)*8]-1.).mean(axis=1)
    fft = np.fft.rfft(wave)*(2/N)
    return db_ratio(np.sum(abs(fft[CENTER+ix])**2),1)


def tune_gain(frames, base_powers, offsets):
    a,b = offsets
    tested = {}
    def evaluate(gain):
        if gain not in tested:
            dif = np.asarray([quick_power(frontend(d0,gain),ix,a,b)-base_db
                              for (_,d0,ix,_),base_db in zip(frames,base_powers)])
            tested[gain] = (int(np.count_nonzero(abs(dif)<=0.05)),float(np.median(abs(dif))),float(np.median(dif)))
        return tested[gain]
    lo,hi = 15360,17408
    while hi-lo>8:
        mid = (lo+hi)//2
        if evaluate(mid)[2]>0:
            hi=mid
        else:
            lo=mid
    center=(lo+hi)//2
    for gain in (UNITY, *range(center-64,center+65,8)):
        evaluate(gain)
    return min(tested,key=lambda g:(-tested[g][0],tested[g][1],abs(g-UNITY),g))


def candidate_configs(group, frames):
    cfg = {'base': BASE, 'gain_strong_backoff':(BASE[0],BASE[1],13107)}
    base_power = [quick_power(frontend(d0,UNITY),ix,*BASE[:2]) for _,d0,ix,_ in frames]
    tuned = {z:tune_gain(frames,base_power,z) for z in (*UNIFORM,*AB) if z!=BASE[:2]}
    # Fixed set of gain-only controls covers symmetric near-match backoff
    # and the exact gain settings used by the other candidate offsets.
    for g in sorted(set(tuned.values())|{16288,16302,16320,16352,16416,16448}):
        cfg[f'gain_{g}'] = (*BASE[:2],g)
    for a,b in UNIFORM[:-1]:
        cfg[f'uniform_{b}_unity'] = (a,b,UNITY)
        cfg[f'uniform_{b}_tuned'] = (a,b,tuned[a,b])
    for a,b in AB:
        cfg[f'ab_{a}_{b}_unity'] = (a,b,UNITY)
        cfg[f'ab_{a}_{b}_shared_gain'] = (a,b,tuned[15360,5120])
        cfg[f'ab_{a}_{b}_tuned'] = (a,b,tuned[a,b])
    return cfg


def select_training(group, measurements, configs):
    by_mode = {name:[] for name in configs}
    for m in measurements:
        by_mode[m['mode']].append(m)
    base = by_mode['base']
    bucket = {}
    for name,rows in by_mode.items():
        pairs = [verification_pair(x,y) for x,y in zip(rows,base)]
        matched = [r for r in pairs if r['matched']]
        use = matched or pairs
        raw = float(np.median([r['raw_delta_pct'] for r in use]))
        filt = float(np.median([r[f'{PRIMARY_MASK}_delta'] for r in use]))
        aclr = float(np.quantile([r['aclr_delta_db'] for r in use],.1))
        eligible = len(matched) >= 16 and raw<=0 and filt<=0
        bucket[name] = dict(matched=len(matched), denominator=len(pairs), raw_median=raw,
                            filter_median=filt, aclr_p10=aclr, eligible=eligible)
    def ranked(prefix, fallback):
        candidates = [name for name in bucket if name.startswith(prefix)]
        ordered = sorted(candidates,key=lambda n:(not bucket[n]['eligible'], -bucket[n]['matched'],
                                                   -bucket[n]['aclr_p10'], bucket[n]['filter_median'],n))
        winner = next((n for n in ordered if bucket[n]['eligible']),fallback)
        return winner,ordered
    best_gain,gain_rank = ranked('gain_', 'base')
    best_uniform,uniform_rank = ranked('uniform_',best_gain)
    best_ab,ab_rank = ranked('ab_',None)
    return dict(bw=group[0],rms=group[1],best_gain=best_gain,best_uniform=best_uniform,
                best_ab=best_ab,rankings=dict(gain=gain_rank,uniform=uniform_rank,ab=ab_rank),
                scores=bucket, configs=configs)


def run_group(group, phase, scale, frozen):
    frames = list(source_cases(group,phase,scale))
    cfg = candidate_configs(group,frames) if phase=='train' else (
        default_configs(group) if frozen is None else frozen['configs'])
    measures, sides, clips, crossings, closures = [],[],[],[],[]
    for ident,d0,ix,ref in frames:
        d1_by_gain = {}
        per_frame = []
        for name,config in cfg.items():
            m,detail = measure_frame(ident,d0,ix,ref,d1_by_gain,name,config,decompose=phase=='r0')
            per_frame.append(m)
            if detail is not None:
                key = {k:m[k] for k in ('bw','rms','seed','mode','a','b','gain_q14','d0_sha256','d1_sha256')}
                c,p,l,chk = detail
                sides.extend(dict(key,**r) for r in c)
                crossings.extend(dict(key,**r) for r in p)
                clips.extend(dict(key,**r) for r in l)
                closures.append(dict(key,**chk))
        measures.extend(per_frame)
    choice = select_training(group,measures,cfg) if phase=='train' else None
    print(phase,*group,len(frames),len(cfg),flush=True)
    return dict(measurements=measures, components=sides, clips=clips, cross_pairs=crossings, closure=closures),choice


def split_check(out, current):
    current = {(r['bw'],r['rms'],r['seed'],r['kind'],r['d0_sha256']) for r in current if r['kind']=='ofdm'}
    for sibling in ('historical','r0','train','holdout'):
        other = out.parent / sibling / 'measurements.csv'
        keys = ('bw','rms','seed','kind','d0_sha256')
        if other.exists() and other.parent != out:
            previous = read_csv(other)
            if sibling=='historical':
                previous = read_csv(other.parent/'captures.csv')
                hashes = {r['d0_sha256'] for r in previous}
            else:
                if not all(k in previous[0] for k in keys):
                    raise ValueError(other)
                hashes = {r['d0_sha256'] for r in previous}
            overlap = {row[-1] for row in current}&hashes
            if overlap:
                raise ValueError(('D0 SHA256 reused across independent splits',sibling,overlap))


def gate(out, measures, selections):
    by_case = {(m['bw'],m['rms'],m['seed'],m['mode']):m for m in measures}
    pairs,summary = [],[]
    for selection in selections:
        bw,rms = selection['bw'],selection['rms']
        uniform,gain,ab = (selection[k] for k in ('best_uniform','best_gain','best_ab'))
        comparisons = [('uniform_vs_gain',uniform,gain),('selected_ab_vs_uniform',ab,uniform)]
        # Preserve the best scored A/B as a diagnostic even if ineligible in training.
        if ab is None:
            comparisons.append(('unqualified_ab_vs_uniform',selection['rankings']['ab'][0],uniform))
        for role, candidate, comparator in comparisons:
            if not candidate:
                summary.append(dict(bw=bw,rms=rms,role=role,status='TRAINING_INELIGIBLE'))
                continue
            all_pairs=[]
            for seed in SEEDS['holdout']:
                row=verification_pair(by_case[bw,rms,seed,candidate],by_case[bw,rms,seed,comparator])
                all_pairs.append(dict(row,role=role))
            pairs += all_pairs
            ok = [r for r in all_pairs if r['matched']]
            vals = np.array([r[f'{PRIMARY_MASK}_delta'] for r in ok])
            rng = np.random.default_rng(81273)
            ci = np.quantile(np.median(rng.choice(vals,size=(2000,len(vals)),replace=True),axis=1),[.025,.975]) if len(vals) else (None,None)
            raw = float(np.median([r['raw_delta_pct'] for r in ok])) if ok else None
            p10 = float(np.quantile([r['aclr_delta_db'] for r in ok],.1)) if ok else None
            gate_pass = (len(ok)>=61 and p10>=1 and raw<=0 and ci[1]<=0 and candidate!=comparator and role!='unqualified_ab_vs_uniform')
            worst = min(all_pairs,key=lambda r:r['aclr_delta_db'])
            summary.append(dict(bw=bw,rms=rms,role=role,cand=candidate,base=comparator,n=len(ok),denom=len(all_pairs),
                                aclr_p10=p10,raw_median=raw,filter_ci025=ci[0],filter_ci975=ci[1],
                                worst_seed=worst['seed'],worst_aclr=worst['aclr_delta_db'],
                                status=PAIR_RESEARCH if gate_pass else 'NO_GO',
                                physical_mask='UNAVAILABLE'))
    serialize_csv(out/'gate_pairs.csv',pairs)
    serialize_csv(out/'gate.csv',summary)


def independent_frontend_check():
    sys.path.insert(0,str(ROOT/'verification/uvm/refmodel/python'))
    from dsm_refmodel.thermo5 import run_centered_cubic_ef2_inputs
    rng = np.random.default_rng(8610)
    for gain in (12985,16384,16977):
        d0 = rng.integers(-32768,32768,size=(112,2),dtype=np.int64)
        iw,qw = (d0[:,axis].reshape(-1,8).tolist() for axis in (0,1))
        words = run_centered_cubic_ef2_inputs(iw,qw,[True]+[False]*(len(iw)-1),[gain]*len(iw))
        want = np.asarray(words,dtype=np.int64).transpose(0,2,1).reshape(-1,2)
        if not np.array_equal(frontend(d0,gain),want):
            raise ValueError(('independent scalar/vector frontend difference',gain))


def run(args):
    out = args.out.resolve()
    out.mkdir(parents=True,exist_ok=False)
    independent_frontend_check()
    if args.phase=='historical':
        historical(args.captures,args.feedback,args.pair_audit,out)
        return
    archive = json.loads(args.historical_settings.read_text())
    config_path = args.freeze
    if args.phase in ('holdout','stress') and config_path is None:
        raise ValueError('Holdout and stress require frozen training configuration')
    rows = json.loads(config_path.read_text()) if config_path else None
    selected = {(r['bw'],r['rms']):r for r in rows['selections']} if rows else {}
    groups = GROUPS
    if args.phase=='stress':
        groups = ((20,6500),(100,6500))
    scales = [float(archive['source_settings'][f'{bw}/{rms}']['source_scale']) for bw,rms in groups]
    by_file = {}
    selections = []
    with ProcessPoolExecutor(max_workers=args.jobs) as pool:
        futures = [pool.submit(run_group,g,args.phase,s,selected.get(g)) for g,s in zip(groups,scales)]
        for f in futures:
            batch,select = f.result()
            for name,values in batch.items():
                by_file.setdefault(name,[]).extend(values)
            if select is not None:
                selections.append(select)
    measurements = by_file['measurements']
    split_check(out,measurements)
    for name,values in by_file.items():
        if values:
            serialize_csv(out/f'{name}.csv',values)
    frame_key = ('bw','rms','seed','kind','d0_sha256')
    frame_fields = (*frame_key,'source_scale','source_clip')
    ids = {tuple(r[k] for k in frame_key):{k:r[k] for k in frame_fields}
           for r in measurements}
    serialize_csv(out/'frames.csv',ids.values())
    if args.phase=='train':
        write_json(out/'freeze.json',dict(selections=selections,holdout_seeds=list(SEEDS['holdout']),
                                         training_seeds=list(SEEDS['train']), primary_mask=PRIMARY_MASK,
                                         simulation='identity-DPD signed integer front-end oracle',
                                         measurements_sha256=sha(out/'measurements.csv')))
    if args.phase=='holdout':
        gate(out,measurements,rows['selections'])
    write_json(out/'manifest.json',dict(phase=args.phase, frames=len(ids), seeds=list(SEEDS[args.phase]),
                                       python=platform.python_version(), numpy=np.__version__,
                                       provenance='new deterministic D0, exact modeled D1 and EF1',
                                       historical_settings_sha256=sha(args.historical_settings),
                                       controls_sha256=sha(config_path) if config_path else None,
                                       code={p.name:sha(p) for p in Path(__file__).parent.glob('*.py')}))


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('phase',choices=('historical','r0','train','holdout','stress'))
    parser.add_argument('out',type=Path)
    parser.add_argument('--captures',type=Path)
    parser.add_argument('--feedback',type=Path)
    parser.add_argument('--pair-audit',type=Path)
    parser.add_argument('--historical-settings',type=Path)
    parser.add_argument('--freeze',type=Path)
    parser.add_argument('--jobs',type=int,default=2)
    run(parser.parse_args())
