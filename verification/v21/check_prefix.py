"""EF1 W16/L32/S7168, fresh-epoch continuous comm CSV only. Python 3.8+."""
import csv
import random
import sys
from pathlib import Path

MASK = 0x1ffff
OFF = (21504, 7168, -7168, -21504)
FILL = (0x6666666666666666,) * 4

def check(ok, issue):
    if not ok:
        raise ValueError(issue)

def prefixes(z):
    g = z.copy()
    for i in range(32):
        if i % 8:
            g[i] = (g[i] + g[i-1]) & MASK
    tails = g[7::8]
    g = [(a + sum(tails[:i//8])) & MASK for i, a in enumerate(g)]
    k = z.copy()
    for s in range(8):
        for i in range(4*s+1, min(4*s+5, 32)):
            k[i] = (k[i] + k[i-1]) & MASK
    p = z.copy()
    for step in (1, 2, 4, 8, 16):
        p = [(x + (p[i-step] if i >= step else 0)) & MASK
             for i, x in enumerate(p)]
    return g, k, p

def word(iq, states, tag):
    words = [0]*4
    for b, offset in enumerate(OFF):
        for axis, x in enumerate(iq):
            z = [min(65535, max(0, v + offset + 32768)) for v in x]
            g, k, p = prefixes(z)
            check(g == k == p, (tag, b, axis, 'prefix mismatch'))
            start = states[b][axis]
            rem, prev_hi, acc = start, 0, 0
            for i, v in enumerate(z):
                carry, rem = divmod(rem + v, 65536)
                acc = (acc + v) & MASK
                val = (g[i] + start) & MASK
                hi = val >> 16
                check(acc == g[i] and (val & 65535) == rem and
                      (hi ^ prev_hi) == carry, (tag, b, axis, i))
                prev_hi = hi
                bit = carry ^ ((i & 1) ^ axis)
                words[b] |= bit << (2*i + axis)
            states[b][axis] = rem
    return tuple(words)

def unpack(s):
    check(len(s) == 128, 'bad packed W16/L32 length')
    n = int(s, 16)
    return [(((n >> (16*i)) & 65535) ^ 32768) - 32768 for i in range(32)]

def read(path):
    with path.open(encoding='utf-8-sig', newline='') as f:
        return list(csv.DictReader(f))

def replay(path):
    d1 = read(path/'d1_packed.csv')
    d4 = read(path/'d4_packed.csv')
    check(len(d1) == len(d4) == 1176, (path, 'unexpected frame length'))
    states = [[0, 0] for _ in OFF]
    expected = [FILL]*32
    for j, row in enumerate(d1):
        check(int(row['id']) == j, (path, 'D1 id', j))
        iq = [unpack(row[a]) for a in ('i','q')]
        expected.append(word(iq, states, (path.name,j)))
    for j, row in enumerate(d4):
        got = tuple(int(row['p'+str(b)],16) for b in range(4))
        check(int(row['id']) == j and got == expected[j],
              (path, 'D4', j, row['cycle'], expected[j], got))
    cycles = [int(r['cycle']) for r in d4[144:1168]]
    check(all(b == a+1 for a, b in zip(cycles, cycles[1:])), (path,'II'))
    return len(d4) - 32

def test():
    for x in range(-32768, 32768):
        for offset in OFF:
            signed = max(-32768, min(32767, x+offset))
            check(((signed & 65535) ^ 32768) ==
                  min(65535, max(0, x+32768+offset)), (x,offset))
    rng = random.Random(2108)
    r = [[0,65535],[1,65534],[65534,1],[65535,0]]
    for j in range(512):
        iq = [[rng.randrange(-32768,32768) for _ in range(32)]
              for _ in range(2)]
        word(iq, r, j)
    print('MODEL_PASS saturation_pairs=262144 synthetic_words=512')

if __name__ == '__main__':
    test()
    for arg in sys.argv[1:]:
        root = Path(arg)
        paths = sorted(root.glob('b*_r*_s*_g16384'))
        cases = {(b,r,s) for b in (20,100) for r in (2800,4500,6500)
                 for s in (2000,2001)}
        cases.update([(20,4500,2013),(20,4500,2018),
                      (20,6500,2010),(20,6500,2025)])
        names = {'b%d_r%d_s%d_g16384' % x for x in cases}
        check({p.name for p in paths} == names, (root,'case set'))
        visible = sum(replay(p) for p in paths)
        print('REPLAY_PASS', root, 'frames=16', 'payload_words=',visible,
              'payload_bits=',visible*256,'fill_words=512 tail_unseen=512')
