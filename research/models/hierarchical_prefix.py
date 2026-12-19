"""B1 independent branch local and group prefixes modulo 2^17."""
from original_matrix import L, MASK


def scan(values, mask):
    """Inclusive parallel-doubling prefix, using previous-level operands."""
    v = list(values)
    distance = 1
    while distance < len(v):
        v = [(x + v[k-distance]) & mask if k >= distance else x
             for k,x in enumerate(v)]
        distance *= 2
    return v


def hierarchical(values, group, mask):
    if group not in (2,4,8,16,32) or len(values) != L:
        raise ValueError('unsupported group or lane count')
    blocks = [scan(values[k:k+group],mask) for k in range(0,L,group)]
    totals = scan([block[-1] for block in blocks],mask)
    return [(x + (totals[k-1] if k else 0)) & mask
            for k,block in enumerate(blocks) for x in block]


def branch_prefix(samples,offset,group):
    data = [min(65535,max(0,x+32768+offset)) for x in samples]
    return hierarchical(data,group,MASK)
