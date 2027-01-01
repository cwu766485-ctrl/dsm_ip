"""EF1 research analysis on integer D1 and source-aligned D0."""
from functools import lru_cache
from itertools import combinations

import numpy as np

N0 = 8192
START = 896
N = 8 * N0
CENTER = N // 4
RAILS = (-32768, 32767)
PAIRS = tuple(combinations(range(4), 2))
PHASE = np.tile([1, -1, -1, 1], N // 4)
WEIGHTS = np.full(N // 2 + 1, 2.0)
WEIGHTS[[0, -1]] = 1.0


def signed_divide_q14(values):
    return np.sign(values) * ((np.abs(values) + 8192) >> 14)


def frontend(d0, gain):
    """Single zero-guarded frame, identity DPD, exact fixed-point arithmetic."""
    gained = np.clip(signed_divide_q14(d0 * gain), *RAILS)
    # Extend the first-stage tail so the second-stage lookahead sees its
    # nonzero odd sample when a frame ends at an arbitrary value.
    stage = np.pad(gained, ((0, 3), (0, 0)))
    for _ in range(2):
        z = np.pad(stage, ((1, 2), (0, 0)))
        accum = -1024*z[:-3] + 9216*z[1:-2] + 9216*z[2:-1] - 1024*z[3:]
        out = np.empty((2 * len(stage), 2), dtype=np.int64)
        out[::2] = stage
        out[1::2] = np.clip(signed_divide_q14(accum), *RAILS)
        stage = out
    return stage[:4*len(d0)]


def offset_vector(a, b):
    if not 0 < b < a <= 32767:
        raise ValueError((a, b))
    return np.array((a, b, -b, -a), dtype=np.int64)


def quantize(d1, a, b):
    """Independent I/Q residuals per plane, reset before the entire frame."""
    unbounded = d1[:, :, None] + offset_vector(a, b)
    clipped = np.clip(unbounded, *RAILS)
    unsigned = clipped + 32768
    accum = unsigned.cumsum(axis=0)
    carry = ((accum >> 16) - ((accum - unsigned) >> 16)).reshape(-1, 4)
    inversion = np.isin(np.arange(len(carry)) % 4, [1, 2])
    return (carry ^ inversion[:, None]).astype(np.uint8), unbounded, clipped


def power(fft):
    return abs(fft)**2 * WEIGHTS.reshape((-1,) + (1,) * (fft.ndim - 1))


def db_ratio(a, b):
    return 10 * np.log10(max(float(a), 1e-30)/max(float(b), 1e-30))


@lru_cache(maxsize=None)
def bands(d):
    freq = np.arange(N // 2 + 1) - CENTER
    left = (freq >= -3*d) & (freq < -d)
    right = (freq <= 3*d) & (freq > d)
    return dict(main=abs(freq) <= d, left=left, right=right, far=abs(freq) > 3*d)


@lru_cache(maxsize=None)
def filter_responses(d):
    """Power transfer of hypothetical filters, sampled at the analysis FFT bins."""
    f = np.arange(N // 2 + 1)
    delta = np.abs(f - CENTER)
    masks = {f'step_{atten}db': np.where(delta <= 3*d, 1., 10.**(-atten/10))
             for atten in range(20, 66, 5)}
    for edge, shift in ((2, 0), (3, 0), (3, -0.1), (3, 0.1), (4, 0)):
        dist = np.abs(f - CENTER - shift*d)
        transition = np.clip((dist - edge*d)/(0.6*d), 0, 1)
        magnitude = 0.01 + 0.99*(1 + np.cos(np.pi*transition))/2
        # Truncate the zero-phase impulse to a finite, windowed response.
        impulse = np.fft.fftshift(np.fft.irfft(magnitude))
        ntaps = 16_385
        center = len(impulse)//2
        h = impulse[center-ntaps//2:center+ntaps//2+1] * np.hanning(ntaps)
        mask = abs(np.fft.rfft(h, n=N))**2
        masks[f'fir_edge_{edge}_shift_{shift:+g}'] = mask
    return masks


def errors(observed, reference):
    denom = np.linalg.norm(reference)
    if denom < 1e-25:
        return float('nan'), float('nan')
    alpha = np.vdot(observed, reference)/max(np.vdot(observed, observed).real, 1e-30)
    return (100*np.linalg.norm(observed-reference)/denom,
            100*np.linalg.norm(alpha*observed-reference)/denom)


def analyze(d1, ix, d0_ref, a, b, *, decompose=False, bits=None):
    bits_model, unbounded, clipped = quantize(d1, a, b)
    lo, hi = START*8, (START+N0)*8
    payload_bits = bits_model[lo:hi] if bits is None else bits
    if payload_bits.shape != (N, 4):
        raise ValueError(payload_bits.shape)
    planes = 2.*payload_bits - 1.
    output = planes.mean(axis=1)
    fft = np.fft.rfft(output)/N
    obs = 2*fft[CENTER+ix]
    d = int(ix.max())
    masks = bands(d)
    p = power(fft)
    main = float(np.sum(abs(obs)**2))
    raw_d0, fit_d0 = errors(obs, d0_ref[ix])
    reference = d1[START*4:(START+N0)*4].reshape(-1)*PHASE/32768
    reference_fft = np.fft.rfft(reference)/N
    raw_d1, fit_d1 = errors(obs, 2*reference_fft[CENTER+ix])
    # Reuse historical tone normalization for main and ACLR. Integrated real
    # signal powers use DC/Nyquist weight 1, with all other bins weight 2.
    adj_left = float(p[masks['left']].sum())
    adj_right = float(p[masks['right']].sum())
    oob = ~masks['main']
    measure = dict(main_power=main, main_db=db_ratio(main, 1), raw_d0_pct=raw_d0,
                   fit_d0_pct=fit_d0, raw_d1_pct=raw_d1, fit_d1_pct=fit_d1,
                   near_power=adj_left+adj_right, far_power=float(p[masks['far']].sum()),
                   oob_power=float(p[oob].sum()), aclr_left_db=db_ratio(main, 2*adj_left),
                   aclr_right_db=db_ratio(main, 2*adj_right),
                   aclr_worst_db=db_ratio(main, 2*max(adj_left, adj_right)),
                   max_spur_dbc=db_ratio(max(p[oob]), max(power(fft)[CENTER+ix])),
                   flips=float(np.count_nonzero(np.diff(payload_bits, axis=0))/(N-1)),
                   legacy_oob=float(4*np.sum(abs(fft[oob])**2)),
                   rf_mse=float(np.mean((output-reference)**2)),
                   inband_total_power=float(np.sum(p[masks['main']])),
                   common_clip_i=int(np.any(unbounded[lo//2:hi//2,0] != clipped[lo//2:hi//2,0], axis=1).sum()),
                   common_clip_q=int(np.any(unbounded[lo//2:hi//2,1] != clipped[lo//2:hi//2,1], axis=1).sum()),
                   full_branch_clip_count=int(np.count_nonzero(unbounded != clipped)))
    measure.update({name: float((p[oob]*mask[oob]).sum()) for name, mask in filter_responses(d).items()})
    if not decompose:
        return measure
    d1_parts = (clipped[lo//2:hi//2].reshape(N, 4)*PHASE[:, None]/32768)
    clip_error = d1_parts.mean(axis=1)-reference
    quant_planes = planes-d1_parts
    quant_error = quant_planes.mean(axis=1)
    error = output-reference
    clip_f, quant_f, err_f = np.fft.rfft([clip_error, quant_error, error], axis=1)/N
    plane_f = np.fft.rfft(planes, axis=0)/N
    qplane_f = np.fft.rfft(quant_planes, axis=0)/N
    terms = 2*WEIGHTS*np.real(clip_f*np.conj(quant_f))
    reconstruction = power(clip_f)+power(quant_f)+terms
    clip_common = np.any(unbounded != clipped, axis=2)
    band_rows = []
    cross_rows = []
    global_residuals = {}
    for label, channel_f, total_p in (('actual',plane_f,p), ('quantization',qplane_f,power(quant_f))):
        auto = power(channel_f).sum(axis=1)
        crosses = [2*WEIGHTS*channel_f[:,x]*np.conj(channel_f[:,y]) for x,y in PAIRS]
        rebuild = (auto+np.sum(crosses,axis=0).real)/16
        global_residuals[label] = float(np.max(abs(rebuild-total_p)))
        for name, mask in {**masks, 'all':np.ones(len(p), dtype=bool)}.items():
            for (x,y), cross in zip(PAIRS,crosses):
                cross_rows.append(dict(kind=label, band=name, pair=f'{x}{y}',
                                       real=float(cross[mask].real.sum()), imag=float(cross[mask].imag.sum())))
            if label == 'actual':
                band_rows.append(dict(band=name, clip_power=float(power(clip_f)[mask].sum()),
                                      quant_power=float(power(quant_f)[mask].sum()),
                                      clip_quant_cross=float(terms[mask].sum()),
                                      total_error_power=float(power(err_f)[mask].sum()),
                                      combined_power=float(p[mask].sum()), auto_sum=float(auto[mask].sum()),
                                      cross_sum=float(sum(cross[mask].real.sum() for cross in crosses))))
    clip_rows = []
    for axis, name in enumerate('IQ'):
        for window, sl in (('whole',slice(None)), ('payload',slice(lo//2,hi//2))):
            c = clip_common[sl,axis]
            starts_ends = np.flatnonzero(np.diff(np.r_[False,c,False]))
            err = clipped[sl,axis].mean(axis=1)-d1[sl,axis]
            clip_rows.append(dict(axis=name, window=window, count=int(c.sum()), denominator=len(c),
                                  rate=float(c.mean()), longest=int(max(np.diff(starts_ends)[::2], default=0)),
                                  branch_events=int(np.count_nonzero(unbounded[sl,axis] != clipped[sl,axis])),
                                  mean_lsb=float(err.mean()), rms_lsb=float(np.sqrt(np.mean(err**2))),
                                  peak_lsb=float(np.max(abs(err)))))
    checks = dict(clip_quant_bin=float(np.max(abs(reconstruction-power(err_f)))),
                  combined_parseval=float(abs(p.sum()-np.mean(output**2))),
                  error_parseval=float(abs(power(err_f).sum()-np.mean(error**2))),
                  time_error=float(np.max(abs(error-clip_error-quant_error))),
                  **global_residuals)
    failure = max(checks.values()) > 1e-12
    checks['first_identity_failure_rf_sample'] = (int(np.flatnonzero(abs(error-clip_error-quant_error)>1e-12)[0])
                                                  if checks['time_error']>1e-12 else None)
    checks['first_clip_quant_failure_bin'] = (int(np.flatnonzero(abs(reconstruction-power(err_f))>1e-12)[0])
                                              if checks['clip_quant_bin']>1e-12 else None)
    if failure:
        raise ValueError(('spectral closure', checks))
    spectra = dict(out=fft, clip=clip_f, quant=quant_f, plane=plane_f, qplane=qplane_f)
    return measure, band_rows, cross_rows, clip_rows, checks, spectra
