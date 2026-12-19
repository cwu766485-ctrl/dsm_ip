"""C0 independent split prefix and C1 shared low prefix with exact correction."""
from original_matrix import L, MASK, OFFSETS
from hierarchical_prefix import hierarchical

LOW_BITS = 10  # All four offsets and 32768 are multiples of 1024.
M = 1 << LOW_BITS
LOW_MASK = M-1
# A 17-bit ring allows all full low-slice sums (32*1023 < 2^15).


def independent_split(samples,offset,group):
    clipped = [min(65535,max(0,x+32768+offset)) for x in samples]
    low = hierarchical([v&LOW_MASK for v in clipped],group,MASK)
    high = hierarchical([v>>LOW_BITS for v in clipped],group,MASK>>LOW_BITS)
    return [((h<<LOW_BITS)+l)&MASK for h,l in zip(high,low)]


def shared_prefix(samples,group):
    base = [x+32768 for x in samples]
    low = [x&LOW_MASK for x in base]
    common = hierarchical(low,group,MASK)
    outputs = []
    for offset in OFFSETS:
        clipped = [min(65535,max(0,x+offset)) for x in base]
        correction = [(x&LOW_MASK)-l for x,l in zip(clipped,low)]
        delta = hierarchical(correction,group,MASK)
        high = hierarchical([x>>LOW_BITS for x in clipped],group,MASK>>LOW_BITS)
        outputs.append([((h<<LOW_BITS)+s+d)&MASK for h,s,d in zip(high,common,delta)])
    return outputs
