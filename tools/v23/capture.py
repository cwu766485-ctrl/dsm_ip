"""Correlate independent fixed-point results with fresh G8 RTL transactions."""
import argparse
import json
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

from campaign import (BASE, SEEDS, default_configs, read_capture, read_csv,
                      serialize_csv, sha, source, write_json, write_mem)
from spectral import quantize


def invoke(simulator, args, case, marker, log):
    command = [str(simulator), *args]
    with (case/log).open('w') as stream:
        code = subprocess.run(command,cwd=case,stdout=stream,stderr=subprocess.STDOUT,
                              timeout=60, check=False).returncode
    text = (case/log).read_text()
    if code or marker not in text or '$fatal' in text or 'Fatal:' in text:
        raise RuntimeError((code,command,text[-1500:]))
    return ' '.join(command)


def uniform_replay(simulator, case, d1):
    words = d1.reshape(-1,32,2)
    stimulus = case/'uniform_d1.mem'
    expected = case/'uniform_expected.mem'
    with stimulus.open('w') as dst:
        for word in words:
            dst.write(' '.join(''.join(f'{int(x)&65535:04x}' for x in word[::-1,a])
                               for a in (0,1))+'\n')
    per_step = []
    for step in (7168,6144,5120,4096):
        bits,*_ = quantize(d1,3*step,step)
        packed = (bits.reshape(-1,64,4).astype(np.uint64)<<np.arange(64,dtype=np.uint64)[None,:,None]).sum(axis=1)
        per_step.append(np.concatenate((np.full((32,4),0x6666666666666666,dtype=np.uint64),packed[:-32])))
    expected.write_text(''.join(f'{x:016x}\n' for x in np.stack(per_step,axis=1).reshape(-1)))
    invoke(simulator,[f'+INPUT={stimulus}',f'+EXPECTED={expected}'],case,'V20_STEP_RTL_PASS','uniform.log')
    return len(words)*16*64


def one_case(case_root, simulator, uniform_sim, data):
    bw,rms,seed,kind,scale,gain,keep = data
    case = case_root/f'b{bw}_r{rms}_s{seed}_{kind}_g{gain}'
    case.mkdir()
    d0,*_ = source(seed,bw,rms,scale,kind)
    stimulus = case/'d0.mem'
    write_mem(stimulus,d0)
    command = invoke(simulator, [f'+INPUT={stimulus}',f'+OUT={case}',f'+GAIN={gain}'],
                     case,'V20_FRONTEND_PASS','sim.log')
    d1,_,detail = read_capture(case,d0,gain)
    uniform_bits = uniform_replay(uniform_sim,case,d1) if uniform_sim is not None and keep else 0
    record = dict(detail,bw=bw,rms=rms,seed=seed,kind=kind,mem_sha256=sha(stimulus),
                  simulator_command=command,uniform_ef1_checked_bits=uniform_bits,raw_retained=keep)
    if not keep:
        for path in (stimulus,case/'d1_packed.csv',case/'d4_packed.csv'):
            path.unlink()
    return record


def selected_gains(phase, bw, rms, configurations):
    if phase=='r0':
        return {v[-1] for v in default_configs((bw,rms)).values()}
    controls = configurations[bw,rms]
    # Capture the exact baseline and actual front-end gains for all frozen
    # holdout gate comparisons. The EF1 RTL itself remains at STEP 7168.
    names = [controls['best_gain'],controls['best_uniform'],
             controls['best_ab'] or controls['rankings']['ab'][0]]
    return {BASE[-1],*(controls['configs'][name][-1] for name in names)}


def main(args):
    out = args.out.resolve()
    out.mkdir(parents=True,exist_ok=False)
    frames = read_csv(args.frames)
    phase = args.frames.parent.name
    if phase=='holdout' and args.freeze is None:
        raise ValueError('holdout needs the frozen comparison settings')
    configurations = {(r['bw'],r['rms']):r for r in json.loads(args.freeze.read_text())['selections']} if args.freeze else {}
    jobs=[]
    old_hashes = {}
    for r in frames:
        bw,rms,seed = (int(r[k]) for k in ('bw','rms','seed'))
        kind,scale = r['kind'],float(r['source_scale'])
        old_hashes[bw,rms,seed,kind] = r['d0_sha256']
        for gain in sorted(selected_gains(phase,bw,rms,configurations)):
            keep = phase=='stress' or (phase=='r0' and seed==SEEDS[phase][0])
            jobs.append((bw,rms,seed,kind,scale,gain,keep))
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        futures = [pool.submit(one_case,out,args.simulator.resolve(),args.uniform_sim,job) for job in jobs]
        rows = []
        for f in futures:
            row = f.result()
            key = tuple(row[k] for k in ('bw','rms','seed','kind'))
            if row['d0_sha256']!=old_hashes[key]:
                raise ValueError(('capture D0 hash mismatch',key))
            rows.append(row)
    serialize_csv(out/'capture_index.csv',rows)
    write_json(out/'manifest.json',dict(phase=phase,frames=len(frames),captures=len(rows),
                                       rtl='G8 EF1 STEP 7168, centered cubic, identity DPD, hold parameter at baseline default',
                                       source_frames_sha256=sha(args.frames),
                                       executable_sha256=sha(args.simulator),
                                       uniform_ef1_executable_sha256=sha(args.uniform_sim) if args.uniform_sim else None,
                                       capture_view='fresh two-state Verilator behavioral RTL',
                                       d4_checked_bits=sum(r['verified_d4_bits'] for r in rows),
                                       uniform_ef1_checked_bits=sum(r['uniform_ef1_checked_bits'] for r in rows)))
    print('Fresh RTL correlation PASS',phase,len(rows),'frames:',sum(r['verified_d4_bits'] for r in rows),'G8 bits')


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--frames',type=Path,required=True)
    parser.add_argument('--simulator',type=Path,required=True)
    parser.add_argument('--out',type=Path,required=True)
    parser.add_argument('--freeze',type=Path)
    parser.add_argument('--uniform-sim',type=lambda path:Path(path).resolve())
    parser.add_argument('--jobs',type=int,default=2)
    main(parser.parse_args())
