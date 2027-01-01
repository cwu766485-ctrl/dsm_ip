"""Verify representative fresh and archived frames with both EF1 RTL benches."""
import argparse
import json
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

from campaign import ihash, read_capture, read_csv, serialize_csv, source
from capture import invoke, uniform_replay
from spectral import frontend as model_frontend, quantize


def scalar_check():
    rng = np.random.default_rng(23716)
    values = np.vstack((np.array([[-32768,32767], [-17409,17408], [-17408,17407],
                                 [-11265,11264],[-11264,11263], [0,-1]]),
                        rng.integers(-32768,32768,size=(1024,2))))
    phases = (0,1,1,0)
    n = len(values)
    for a,b in ((21504,7168),(15360,4096),(15360,5120),(15360,7168),(17408,6144)):
        vector, _, _ = quantize(values,a,b)
        exact = np.zeros((2*n,4),dtype=np.uint8)
        for plane, offset in enumerate((a,b,-b,-a)):
            for axis in (0,1):
                state = 0
                for i,x in enumerate(values[:,axis]):
                    sample = min(32767,max(-32768,int(x)+offset))+32768
                    bit,state = divmod(state+sample,65536)
                    slot = 2*i+axis
                    exact[slot,plane] = bit^phases[slot%4]
        np.testing.assert_array_equal(vector,exact)


def read_mem(path):
    lines = [line.split() for line in path.read_text().splitlines()]
    return np.column_stack([np.frombuffer(b''.join(int(word[a],16).to_bytes(28,'little')
                                                 for word in lines),dtype='<i2')
                            for a in (0,1)]).astype(np.int64)


def main(run, frontend, uniform, out):
    scalar_check()
    out.mkdir(exist_ok=False)
    rows=[]
    for index in read_csv(run/'r0_rtl/capture_index.csv'):
        if index['raw_retained']!='True':
            continue
        case=run/'r0_rtl'/index['case']
        result=out/case.name
        result.mkdir()
        d0=read_mem(case/'d0.mem')
        d1,_,r=read_capture(case,d0,int(index['gain_q14']))
        rows.append(dict(r,checked_uniform_bits=uniform_replay(uniform,result,d1),historical=False))
    for gain in (16384,16096):
        tag=f'b20_r6500_s2000_g{gain}'
        archived=run/'archive/comm'/tag
        case=out/tag
        case.mkdir()
        d0=read_mem(archived/'d0.mem')
        invoke(frontend,[f'+INPUT={archived/"d0.mem"}',f'+OUT={case}',f'+GAIN={gain}'],
               case,'V20_FRONTEND_PASS','sim.log')
        d1,bits,r=read_capture(case,d0,gain)
        old_d1,old_bits,_=read_capture(archived,d0,gain)
        np.testing.assert_array_equal(d1,old_d1)
        np.testing.assert_array_equal(bits,old_bits)
        rows.append(dict(r,checked_uniform_bits=uniform_replay(uniform,case,d1),historical=True))
    serialize_csv(out/'results.csv',rows)
    print('Scalar A/B model cross-check PASS')
    print('Fresh four-STEP EF1 RTL PASS',len(rows),'captures',
          sum(r['checked_uniform_bits'] for r in rows),'bits')


def held_uniform(run, uniform, out):
    out.mkdir(exist_ok=False)
    frozen = json.loads((run/'train/freeze.json').read_text())
    controls = next(r for r in frozen['selections'] if (r['bw'],r['rms'])==(100,6500))
    _, step, gain = controls['configs'][controls['best_uniform']]
    captures = {(int(r['bw']),int(r['rms']),int(r['seed']),int(r['gain_q14'])):r
                for r in read_csv(run/'holdout_rtl/capture_index.csv')}
    frames = [r for r in read_csv(run/'holdout/frames.csv') if (r['bw'],r['rms'])==('100','6500')]

    def replay(r):
        bw,rms,seed = (int(r[k]) for k in ('bw','rms','seed'))
        measured = captures[bw,rms,seed,gain]
        d0,*_ = source(seed,bw,rms,float(r['source_scale']),r['kind'])
        d1 = model_frontend(d0,gain)
        if ihash(d0) != measured['d0_sha256'] or ihash(d1) != measured['d1_sha256']:
            raise ValueError(('reconstructed D1 differs from captured G8 D1', measured['case']))
        case=out/measured['case']
        case.mkdir()
        bits=uniform_replay(uniform,case,d1)
        return dict(measured,candidate_step=step,verified_a0_bits=bits)

    with ThreadPoolExecutor(max_workers=2) as pool:
        rows = list(pool.map(replay,frames))
    serialize_csv(out/'results.csv',rows)
    print('Blind 100 MHz RMS 6500 A0 uniform STEP RTL PASS',len(rows),'captures',
          sum(r['verified_a0_bits'] for r in rows),'bits')


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    for arg in ('run','frontend','uniform','out'):
        parser.add_argument(arg,type=lambda p: Path(p).resolve())
    parser.add_argument('--holdout-uniform',action='store_true')
    args=parser.parse_args()
    if args.holdout_uniform:
        held_uniform(args.run,args.uniform,args.out)
    else:
        main(args.run,args.frontend,args.uniform,args.out)
