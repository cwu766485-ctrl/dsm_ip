"""A0 accepted-word matrix and original EF1 carry-parity quantizer."""
W = 16
L = 32
STEP = 7168
OFFSETS = (3*STEP, STEP, -STEP, -3*STEP)
MASK = (1 << (W+1))-1
RESIDUAL_MASK = (1 << W)-1


def matrix_prefix(samples, offset):
    """Evaluate the RTL diagonal recurrence for one accepted transaction."""
    if len(samples) != L or any(not -32768 <= x <= 32767 for x in samples):
        raise ValueError('expected 32 signed 16-bit integer samples')
    rows = [[min(32767,max(-32768,x+offset))+32768] for x in samples]
    for col in range(1,L):
        for row in range(L):
            value = rows[row][col-1]
            if row == col:
                value += rows[row-1][col-1]
            rows[row].append(value & MASK)
    return [row[-1] for row in rows]


def quantize(prefix, residual):
    v = [(p+residual)&MASK for p in prefix]
    msb = [x >> W for x in v]
    return tuple([msb[0]]+[a^b for a,b in zip(msb[1:],msb)]), v[-1]&RESIDUAL_MASK


def scalar_oracle(samples, offset, residual):
    """Independent serial modulo-65536 accumulator, per-lane carry output."""
    outputs = []
    for value in samples:
        total = residual + min(32767,max(-32768,value+offset))+32768
        outputs.append(total >> W)
        residual = total & RESIDUAL_MASK
    return tuple(outputs), residual


def pack_fs4(i_bits,q_bits):
    return sum(((i ^ (k%2)) << (2*k)) | ((q ^ (1-k%2)) << (2*k+1))
               for k,(i,q) in enumerate(zip(i_bits,q_bits)))
