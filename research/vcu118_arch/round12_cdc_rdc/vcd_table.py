#!/usr/bin/env python3
"""Print selected VCD signals as a per-sample table.

Usage: vcd_table.py <file.vcd> <clock_suffix> <sig_suffix>...
A row is printed at every rising edge of the clock (values just before the edge).
Signals are matched by the end of their full hierarchical name.
"""
import sys
vcd, clk, sigs = sys.argv[1], sys.argv[2], sys.argv[3:]
idmap, scope, val = {}, [], {}
names = {}
def match(full, suf): return full == suf or full.endswith('.' + suf)
rows = []
with open(vcd) as f:
    in_defs = True
    t = 0
    for line in f:
        s = line.split()
        if not s: continue
        if in_defs:
            if s[0] == '$scope': scope.append(s[2])
            elif s[0] == '$upscope': scope.pop()
            elif s[0] == '$var':
                full = '.'.join(scope + [s[4]])
                for want in [clk] + sigs:
                    if match(full, want) and want not in names.values():
                        idmap.setdefault(s[3], []).append(want); names[full] = want
            elif s[0] == '$enddefinitions': in_defs = False
            continue
        if s[0][0] == '#': t = int(s[0][1:]); continue
        if s[0][0] in 'bBrR':
            code, v = s[1], s[0][1:]
        else:
            code, v = s[0][1:], s[0][0]
        for w in idmap.get(code, []):
            if w == clk and v == '1' and val.get(clk) == '0':
                rows.append((t, dict(val)))
            val[w] = v
missing = [w for w in sigs if w not in names.values()]
if missing: print('MISSING:', missing)
hdr = ['time'] + [w.split('.')[-1] for w in sigs]
print(' '.join(hdr))
prev = None
for t, v in rows:
    cur = [v.get(w, '-') for w in sigs]
    if cur != prev:
        print(t, ' '.join(cur))
    prev = cur
