"""Compare all prefix words, carry bits, and independent feedback residues."""
import argparse
import json
from pathlib import Path
import random
import sys
from original_matrix import matrix_prefix, quantize, scalar_oracle, pack_fs4, OFFSETS, L
from hierarchical_prefix import branch_prefix
from shared_prefix import independent_split, shared_prefix

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'verification/uvm/refmodel/python'))
from dsm_refmodel.thermo5 import tid_word, read_source_vectors, run_centered_cubic_ef2_inputs


def validate(stream, name):
    states = [[0]*4 for _ in range(2)]
    # Check all independent branch states through the serial recurrence.
    group_cases = 0
    for i,q in stream:
        for axis,samples in enumerate((i,q)):
            a0 = [matrix_prefix(samples,offset) for offset in OFFSETS]
            for group in (2,4,8,16,32):
                c1 = shared_prefix(samples,group)
                for branch, offset in enumerate(OFFSETS):
                    b1 = branch_prefix(samples,offset,group)
                    c0 = independent_split(samples,offset,group)
                    assert a0[branch] == b1 == c0 == c1[branch], (name,axis,group,branch)
                    assert quantize(c1[branch],states[axis][branch]) == scalar_oracle(samples,offset,states[axis][branch])
                    group_cases += 1
            for branch,prefix in enumerate(a0):
                _,states[axis][branch] = quantize(prefix,states[axis][branch])
    return group_cases


def check_product(capture, stream):
    """Align accepted-word model to the frozen clocked matrix oracle."""
    inputs=read_source_vectors(capture.parent/'vectors'/capture.stem)
    expected=run_centered_cubic_ef2_inputs(*inputs)
    assert stream == [tuple(map(list, pair)) for pair in expected], capture
    residues=[[0]*4 for _ in range(2)]
    packed=[]
    oracle_state=None
    oracle=[]
    for i,q in stream:
        words=[]
        for branch,offset in enumerate(OFFSETS):
            ib,residues[0][branch]=quantize(matrix_prefix(i,offset),residues[0][branch])
            qb,residues[1][branch]=quantize(matrix_prefix(q,offset),residues[1][branch])
            words.append(pack_fs4(ib,qb))
        packed.append(words)
        word,oracle_state=tid_word(i,q,oracle_state,width=16,step=7168)
        oracle.append(word)
    for _ in range(33):
        word,oracle_state=tid_word([0]*L,[0]*L,oracle_state,width=16,step=7168)
        oracle.append(word)
    assert packed==oracle[33:], capture
    return len(packed)*4


def main():
    p=argparse.ArgumentParser(); p.add_argument('--capture',type=Path); p.add_argument('--output',type=Path,required=True); args=p.parse_args()
    rng=random.Random(20261219)
    edges=sorted({-32768,32767,0,-1,1,*[t+d for o in OFFSETS for t in (-32768-o,32767-o) for d in (-1,0,1) if -32768<=t+d<=32767]})
    directed=[([x]*L,[y]*L) for x in edges for y in edges]
    random_stream=[([rng.randint(-32768,32767) for _ in range(L)],[rng.choice(edges) for _ in range(L)]) for _ in range(2048)]
    cases={'directed':directed,'random':random_stream}
    product_checks={}
    if args.capture:
        for path in sorted(args.capture.glob('*.csv')):
            values=[tuple(map(int,line.split(','))) for line in path.read_text().splitlines()]
            assert len(values)%L==0
            cases[path.stem]=[tuple(map(list,zip(*values[k:k+L]))) for k in range(0,len(values),L)]
            product_checks[path.stem]=check_product(path,cases[path.stem])
    summary={name:{'words':len(stream),'branch_axis_group_checks':validate(stream,name)} for name,stream in cases.items()}
    # Exhaust the full signed input range, clipping thresholds and low-slice identity.
    from shared_prefix import LOW_MASK
    for x in range(-32768,32768):
        for offset in OFFSETS:
            y=min(32767,max(-32768,x+offset))
            low=(x+32768)&LOW_MASK
            unsigned=y+32768
            correction=(unsigned&LOW_MASK)-low
            assert ((unsigned>>10)<<10)+low+correction==unsigned
            if y==x+offset:
                assert correction==0
            elif y==32767:
                assert correction==LOW_MASK-low
            else:
                assert correction==-low
    result={'status':'SIMULATED','seed':20261219,'python':sys.version.split()[0],'scalar_clip_checks':65536*4,'cases':summary,'frozen_oracle_packed_plane_checks':product_checks,'total_branch_axis_group_checks':sum(x['branch_axis_group_checks'] for x in summary.values())}
    args.output.write_text(json.dumps(result,indent=2)+'\n'); print(json.dumps(result,indent=2))

if __name__=='__main__': main()
