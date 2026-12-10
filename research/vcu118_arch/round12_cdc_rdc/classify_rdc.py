#!/usr/bin/env python3
"""Classify Ar_resetcross01 Error rows from a SpyGlass moresimple.rpt."""
import collections, re, sys
pat = re.compile(r"from Flop '([^']+)' \((?:Reset|Set): '([^']+)'(?:, Clock: '[^']+')?\) to Flop '([^']+)'(?: \((Q->\w+)\))? \((?:Reset|Set): '([^']+)'(?:, Clock: '[^']+')?\).*Reason: (.*)$")
norm = lambda x: re.sub(r'\\g_lane\[\d+\]', 'g_lane[*]', re.sub(r'\[\d+(:\d+)?\]', '', x)).replace('tid32_thermo5_compiletime_tx.', '').replace('u_product.', '')
pairs = collections.Counter(); dests = collections.Counter(); srcs = collections.Counter(); reasons = collections.Counter()
for line in open(sys.argv[1]):
    if 'Ar_resetcross01' not in line or ' Error ' not in line: continue
    m = pat.search(line)
    s, sr, d, q, dr, why = m.groups()
    pairs[(sr.split('.')[-1], dr.split('.')[-1], q or 'D')] += 1
    dests[norm(d).rsplit('.', 1)[0] + '.' + norm(d).rsplit('.', 1)[-1]] += 1
    srcs[norm(s)] += 1; reasons[why.strip()] += 1
print('reasons', dict(reasons)); print('reset pairs', dict(pairs))
print('-- dest'); [print(v, k) for k, v in dests.most_common(int(sys.argv[2]) if len(sys.argv) > 2 else 30)]
print('-- src'); [print(v, k) for k, v in srcs.most_common(int(sys.argv[2]) if len(sys.argv) > 2 else 30)]
