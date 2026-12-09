/* Constrained-random firmware and its reference model. See thermo5_fw_random.h. */
#include <stdio.h>
#include <stddef.h>
#include "thermo5_fw_random.h"

#define T5_IDLE_BITS (THERMO5_STATUS_RUN_ACTIVE | THERMO5_STATUS_DRAINING)

static const char *const op_names[T5_FW_OP_COUNT] = {
    "set_taps_legal", "set_taps_bad", "coeff_bad_index", "coeff_bad_tap",
    "coeff_null", "coeff_random", "readback", "commit_request", "commit_wait",
    "start", "stop_request", "wait_idle", "read_status", "clear_errors"
};

const char *t5_fw_op_name(int op)
{
    return op >= 0 && op < T5_FW_OP_COUNT ? op_names[op] : "unknown";
}

uint32_t t5_fw_rand(t5_fw_model_t *m, uint32_t n)
{
    /* xorshift32: deterministic across hosts for a given seed. */
    uint32_t x = m->rng;
    x ^= x << 13;
    x ^= x >> 17;
    x ^= x << 5;
    m->rng = x;
    return n ? x % n : x;
}

void t5_fw_init(t5_fw_model_t *m, uint32_t seed, uint32_t max_taps)
{
    *m = (t5_fw_model_t){0};
    m->rng = seed ? seed : 0x5eedu;
    m->state = THERMO5_STATE_IDLE;
    m->max_taps = max_taps;
    m->taps = 1;
    m->shadow_lo[THERMO5_C1_RE] = m->legal_lo[THERMO5_C1_RE] = THERMO5_Q14_ONE;
}

void t5_fw_event(t5_fw_model_t *m, enum t5_fw_event ev, int32_t arg)
{
    switch (ev) {
    case T5_FW_EV_SET_C1:
        m->legal_lo[THERMO5_C1_RE] = m->shadow_lo[THERMO5_C1_RE] = (uint16_t)arg;
        m->shadow_hi[THERMO5_C1_RE] = 0;
        m->dirty &= ~(1u << THERMO5_C1_RE);
        break;
    case T5_FW_EV_COMMIT_REQUEST: m->pending = 1; break;
    case T5_FW_EV_COMMIT_DONE: m->pending = 0; break;
    case T5_FW_EV_START: m->state = THERMO5_STATE_RUNNING; break;
    case T5_FW_EV_STOP_REQUEST: m->state = THERMO5_STATE_DRAINING; break;
    case T5_FW_EV_IDLE: m->state = THERMO5_STATE_IDLE; break;
    }
}

static int phase_of(const t5_fw_model_t *m)
{
    switch (m->state) {
    case THERMO5_STATE_IDLE: return m->pending ? T5_FW_PH_IDLE_PENDING : T5_FW_PH_IDLE;
    case THERMO5_STATE_RUNNING: return m->pending ? -1 : T5_FW_PH_RUNNING;
    case THERMO5_STATE_DRAINING: return m->pending ? -1 : T5_FW_PH_DRAINING;
    case THERMO5_STATE_UNINIT: return -1;
    default: return -1;
    }
}

/* Constraint: which calls may be chosen in a phase. A call that the legal
 * flow would perform (it would change the lifecycle) is never chosen. */
int t5_fw_allowed(int op, int ph, uint32_t max_taps)
{
    const int idle = ph == T5_FW_PH_IDLE || ph == T5_FW_PH_IDLE_PENDING;
    switch (op) {
    case T5_FW_SET_TAPS_BAD: case T5_FW_COEFF_BAD_INDEX:
    case T5_FW_COEFF_NULL: case T5_FW_COMMIT_WAIT:
        return 1;                       /* always refused, no bus traffic */
    case T5_FW_COEFF_BAD_TAP:
        return max_taps < 4;            /* needs a non-elaborated tap */
    case T5_FW_COEFF_RANDOM:
        /* Only with no commit pending: the scenario restores the legal value
         * before its next commit_request, so a dirty shadow word can never be
         * snapshotted into the mailbox (the runtime commit follows the parked
         * one without an idle point to restore at). */
        return ph == T5_FW_PH_IDLE;
    case T5_FW_SET_TAPS_LEGAL: case T5_FW_READBACK: case T5_FW_CLEAR_ERRORS:
        return idle;                    /* bus traffic only while idle */
    case T5_FW_COMMIT_REQUEST: return ph != T5_FW_PH_IDLE && ph != T5_FW_PH_RUNNING;
    case T5_FW_START: return !idle;
    case T5_FW_STOP_REQUEST: return ph != T5_FW_PH_RUNNING;
    case T5_FW_WAIT_IDLE: return ph != T5_FW_PH_DRAINING;
    case T5_FW_READ_STATUS: return ph != T5_FW_PH_RUNNING;
    default: return 0;
    }
}

typedef struct expect {
    int rc;
    uint32_t writes, reads, rejected;
} expect_t;

#define FAIL(...) do { snprintf(m->error, sizeof m->error, __VA_ARGS__); return -1; } while (0)

static int check_status(t5_fw_model_t *m, int ph, uint32_t s)
{
    uint32_t want_mask, want;
    switch (ph) {
    case T5_FW_PH_IDLE: want_mask = 0x1fu; want = 0; break;
    case T5_FW_PH_IDLE_PENDING: want_mask = 0x1fu; want = THERMO5_STATUS_BUSY; break;
    case T5_FW_PH_DRAINING:
        /* Drain progresses on its own; BUSY, DONE and ERROR must be clear. */
        want_mask = 0x07u; want = 0; break;
    default: want_mask = 0x04u; want = 0; break;
    }
    if ((s & want_mask) != want)
        FAIL("STATUS 0x%02x in phase %d, expected 0x%02x under mask 0x%02x",
             (unsigned)s, ph, (unsigned)want, (unsigned)want_mask);
    return 0;
}

static int readback(t5_fw_model_t *m, thermo5_dev_t *dev)
{
    const thermo5_hal_t *hal = dev->hal;
    uint32_t lo = 0, hi = 0;
    int i = (int)t5_fw_rand(m, THERMO5_COEFF_COUNT + 1);
    if (i == THERMO5_COEFF_COUNT) {
        if (hal->read32(hal->ctx, THERMO5_REG_TAPS, &lo) != THERMO5_RESP_OKAY || lo != m->taps)
            FAIL("TAPS readback 0x%x, model 0x%x", (unsigned)lo, (unsigned)m->taps);
        return 0;
    }
    if (hal->read32(hal->ctx, THERMO5_COEFF_LO(i), &lo) != THERMO5_RESP_OKAY ||
        hal->read32(hal->ctx, THERMO5_COEFF_HI(i), &hi) != THERMO5_RESP_OKAY ||
        lo != m->shadow_lo[i] || hi != m->shadow_hi[i])
        FAIL("coefficient %d readback 0x%08x_%08x, model 0x%08x_%08x", i,
             (unsigned)hi, (unsigned)lo, (unsigned)m->shadow_hi[i], (unsigned)m->shadow_lo[i]);
    return 0;
}

static int one_op(t5_fw_model_t *m, thermo5_dev_t *dev, int op, int ph)
{
    const uint32_t w0 = dev->bus_writes, r0 = dev->bus_reads, j0 = dev->rejected_calls;
    expect_t e = {THERMO5_OK, 0, 0, 0};
    int16_t taps[4] = {0, 0, 0, 0};
    uint32_t status = 0;
    int rc = THERMO5_OK, idx;

    switch (op) {
    case T5_FW_SET_TAPS_LEGAL:
        rc = thermo5_set_taps(dev, 1);
        e.writes = 1;
        m->taps = 1;
        break;
    case T5_FW_SET_TAPS_BAD: {
        uint32_t v = t5_fw_rand(m, 2) ? 0u : m->max_taps + 1 + t5_fw_rand(m, 6);
        rc = thermo5_set_taps(dev, v);
        e.rc = THERMO5_E_INVAL; e.rejected = 1;
        break;
    }
    case T5_FW_COEFF_BAD_INDEX:
        rc = thermo5_set_coeff(dev, (enum thermo5_coeff_index)(THERMO5_COEFF_COUNT +
                               t5_fw_rand(m, 4)), taps);
        e.rc = THERMO5_E_INVAL; e.rejected = 1;
        break;
    case T5_FW_COEFF_BAD_TAP:
        taps[0] = (int16_t)t5_fw_rand(m, 0);
        taps[m->max_taps + t5_fw_rand(m, 4 - m->max_taps)] = (int16_t)(1 + t5_fw_rand(m, 0x7ffe));
        rc = thermo5_set_coeff(dev, (enum thermo5_coeff_index)t5_fw_rand(m, THERMO5_COEFF_COUNT), taps);
        e.rc = THERMO5_E_INVAL; e.rejected = 1;
        break;
    case T5_FW_COEFF_NULL:
        rc = thermo5_set_coeff(dev, THERMO5_C1_RE, NULL);
        e.rc = THERMO5_E_INVAL; e.rejected = 1;
        break;
    case T5_FW_COEFF_RANDOM: {
        const uint16_t v = (uint16_t)t5_fw_rand(m, 0x10000u);
        idx = (int)t5_fw_rand(m, THERMO5_COEFF_COUNT);
        rc = thermo5_set_coeff_tap0(dev, (enum thermo5_coeff_index)idx, (int16_t)v);
        e.writes = 2;
        /* Model of the packing: tap0 in bits [15:0], all other taps zero. */
        m->shadow_lo[idx] = v;
        m->shadow_hi[idx] = 0;
        if (m->shadow_lo[idx] != m->legal_lo[idx]) m->dirty |= 1u << idx;
        else m->dirty &= ~(1u << idx);
        break;
    }
    case T5_FW_READBACK:
        if (readback(m, dev)) return -1;
        break;
    case T5_FW_COMMIT_REQUEST:
        rc = thermo5_commit_request(dev);
        e.rc = ph == T5_FW_PH_IDLE_PENDING ? THERMO5_E_BUSY : THERMO5_E_STATE;
        e.rejected = 1;
        break;
    case T5_FW_COMMIT_WAIT:
        rc = thermo5_commit_wait(dev);
        e.rc = THERMO5_E_STATE; e.rejected = 1;
        break;
    case T5_FW_START:
        rc = thermo5_start(dev);
        e.rc = THERMO5_E_STATE; e.rejected = 1;
        break;
    case T5_FW_STOP_REQUEST:
        rc = thermo5_stop_request(dev);
        e.rc = THERMO5_E_STATE; e.rejected = 1;
        break;
    case T5_FW_WAIT_IDLE:
        rc = thermo5_wait_idle(dev);
        if (ph == T5_FW_PH_RUNNING) { e.rc = THERMO5_E_STATE; e.rejected = 1; }
        else e.reads = 1;              /* already idle: one STATUS poll */
        break;
    case T5_FW_READ_STATUS:
        rc = thermo5_read_status(dev, &status);
        e.reads = 1;
        if (rc == THERMO5_OK && check_status(m, ph, status)) return -1;
        break;
    case T5_FW_CLEAR_ERRORS:
        rc = thermo5_clear_errors(dev);
        e.writes = 1;
        break;
    default:
        FAIL("op %d out of range", op);
    }

    m->ops++;
    m->hits[op][ph]++;
    if (m->cb) m->cb(m->cb_ctx, op, ph, rc);
    if (rc != e.rc)
        FAIL("%s in phase %d returned %s, model %s", t5_fw_op_name(op), ph,
             thermo5_rc_name(rc), thermo5_rc_name(e.rc));
    if (dev->bus_writes - w0 != e.writes || dev->bus_reads - r0 != e.reads ||
        dev->rejected_calls - j0 != e.rejected)
        FAIL("%s in phase %d: writes+%u reads+%u rejected+%u, model +%u +%u +%u",
             t5_fw_op_name(op), ph, (unsigned)(dev->bus_writes - w0),
             (unsigned)(dev->bus_reads - r0), (unsigned)(dev->rejected_calls - j0),
             (unsigned)e.writes, (unsigned)e.reads, (unsigned)e.rejected);
    if (dev->state != m->state || dev->commit_pending != m->pending)
        FAIL("%s in phase %d left driver %s/pending=%d, model %s/pending=%d",
             t5_fw_op_name(op), ph, thermo5_state_name(dev->state), dev->commit_pending,
             thermo5_state_name(m->state), m->pending);
    return 0;
}

int t5_fw_noise(t5_fw_model_t *m, thermo5_dev_t *dev, int max_ops)
{
    const int ph = phase_of(m);
    int n;

    if (ph < 0)
        FAIL("no random calls are defined for state %s with pending=%d",
             thermo5_state_name(m->state), m->pending);
    if (dev->state != m->state || dev->commit_pending != m->pending)
        FAIL("driver %s/pending=%d disagrees with model %s/pending=%d before noise",
             thermo5_state_name(dev->state), dev->commit_pending,
             thermo5_state_name(m->state), m->pending);
    n = max_ops > 0 ? (int)t5_fw_rand(m, (uint32_t)max_ops + 1) : 0;
    for (int k = 0; k < n; k++) {
        int op;
        do op = (int)t5_fw_rand(m, T5_FW_OP_COUNT); while (!t5_fw_allowed(op, ph, m->max_taps));
        if (one_op(m, dev, op, ph))
            return -1;
    }
    return 0;
}

int t5_fw_restore(t5_fw_model_t *m, thermo5_dev_t *dev)
{
    for (int i = 0; i < THERMO5_COEFF_COUNT; i++) {
        if (!(m->dirty & (1u << i)))
            continue;
        int rc = thermo5_set_coeff_tap0(dev, (enum thermo5_coeff_index)i, (int16_t)m->legal_lo[i]);
        if (rc != THERMO5_OK)
            FAIL("restore of coefficient %d returned %s", i, thermo5_rc_name(rc));
        m->shadow_lo[i] = m->legal_lo[i];
        m->shadow_hi[i] = 0;
    }
    m->dirty = 0;
    return 0;
}
