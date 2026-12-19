"""Generate source stimuli, then summarize accepted RTL sat_offset inputs."""
import argparse
import csv
from pathlib import Path
import sys
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'verification/uvm/refmodel/python'))
from dsm_refmodel.thermo5 import run_centered_cubic_frontend, write_vectors
from benchmark_thermo5_tid_receiver import make_256qam_ofdm

SEED = 20261219
WORDS = 224
N = WORDS * 8
OFFSETS = np.array([21504, 7168, -7168, -21504])


def generate(out):
    rng = np.random.default_rng(SEED)
    stimuli = {}
    for order in (64, 256):
        levels = np.arange(-int(np.sqrt(order))+1, int(np.sqrt(order)), 2)
        v = rng.choice(levels, (N, 2)).astype(float)
        stimuli[f'{order}qam'] = np.rint(v * (0.09 * 32768 / np.sqrt(np.mean(np.sum(v*v, axis=1)))))
    waveform = make_256qam_ofdm(seed=SEED, symbols=1, rms_drive=0.09)
    first = waveform['data_start']
    stimuli['ofdm'] = np.asarray(waveform['source_iq'][first:first+N])
    phase = 2*np.pi*np.arange(N)*37/N
    stimuli['single_tone'] = np.rint(0.09*32768*np.column_stack((np.cos(phase),np.sin(phase))))
    stimuli['full_scale_random'] = rng.integers(-32768,32768,(N,2))
    stimuli['low_amplitude_random'] = rng.integers(-1024,1025,(N,2))
    for name, values in stimuli.items():
        values = values.astype(int).tolist()
        i, q = zip(*values)
        iw, qw = [list(i[j:j+8]) for j in range(0,N,8)], [list(q[j:j+8]) for j in range(0,N,8)]
        starts, gains = [1]+[0]*(WORDS-1), [16384]*WORDS
        planes = run_centered_cubic_frontend(iw,qw,starts,gains,step=7168,tidsm_order=1)
        write_vectors(out/'vectors'/name,iw,qw,starts,gains,planes)


def summarize(out):
    rows = []
    for path in sorted(out.glob('*.csv')):
        data = np.loadtxt(path, delimiter=',',dtype=np.int64)
        assert data.shape == (WORDS*32,2), (path,data.shape)
        shifted = data[:,:,None]+OFFSETS
        clipped = (shifted < -32768)|(shifted > 32767)
        corrected = ((np.clip(shifted,-32768,32767)-shifted) % 1024) != 0
        assert np.any(data), f"empty-energy stimulus: {path}"
        papr = 10*np.log10(np.max(np.sum(data*data,axis=1))/np.mean(np.sum(data*data,axis=1)))
        for index, axis in enumerate(('I','Q')):
            x = data[:,index]
            c = clipped[:,index,:]
            r = corrected[:,index,:]
            row = dict(status='SIMULATED',stimulus=path.stem,axis=axis,samples=len(x),minimum=int(x.min()),maximum=int(x.max()),rms=float(np.sqrt(np.mean(x*x))),abs_p50=float(np.percentile(abs(x),50)),abs_p90=float(np.percentile(abs(x),90)),abs_p99=float(np.percentile(abs(x),99)),papr_complex_db=float(papr),papr_axis_db=float(10*np.log10(np.max(x*x)/np.mean(x*x))),any_branch_clip=float(c.any(axis=1).mean()),all_branch_clip=float(c.all(axis=1).mean()),two_or_more_branches_clip=float((c.sum(axis=1)>=2).mean()),iq_any_branch_clip=float(clipped.any(axis=(1,2)).mean()),iq_both_axes_clip=float(clipped.any(axis=2).all(axis=1).mean()))
            for branch in range(4):
                row[f'b{branch}_clip']=float(c[:,branch].mean())
                row[f'b{branch}_low_correction']=float(r[:,branch].mean())
            mask=(c * (1 << np.arange(4))).sum(axis=1)
            for pattern in range(16):
                row[f'joint_clip_mask_{pattern:04b}']=float((mask==pattern).mean())
            for g in (2,4,8,16,32):
                row[f'g{g}_no_clip_all_branches']=float((~c.reshape(-1,g,4).any(axis=(1,2))).mean())
                row[f'g{g}_no_low_correction_all_branches']=float((~r.reshape(-1,g,4).any(axis=(1,2))).mean())
                row[f'g{g}_iq_no_clip']=float((~clipped.reshape(-1,g,2,4).any(axis=(1,2,3))).mean())
                row[f'g{g}_iq_no_low_correction']=float((~corrected.reshape(-1,g,2,4).any(axis=(1,2,3))).mean())
                for branch in range(4):
                    row[f'g{g}_b{branch}_no_clip']=float((~c[:,branch].reshape(-1,g).any(axis=1)).mean())
                    row[f'g{g}_b{branch}_no_low_correction']=float((~r[:,branch].reshape(-1,g).any(axis=1)).mean())
            for b in range(8):
                row[f'abs_bin_{b*4096}_{(b+1)*4096-1 if b<7 else 32768}']=int(((abs(x)>=b*4096)&(abs(x)<(b+1)*4096+(b==7))).sum())
            rows.append(row)
    assert len(rows)==12
    dest=ROOT/'research/analysis/clipping_statistics.csv'
    with dest.open('w',newline='') as f:
        writer=csv.DictWriter(f,rows[0].keys(),lineterminator="\n"); writer.writeheader(); writer.writerows(rows)

if __name__=='__main__':
    parser=argparse.ArgumentParser(); parser.add_argument('action',choices=['generate','summarize']); parser.add_argument('out',type=Path); a=parser.parse_args(); globals()[a.action](a.out)
