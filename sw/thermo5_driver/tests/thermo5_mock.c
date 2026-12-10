/* Register-level mock of the Thermo5 CSR block. See thermo5_mock.h. */
#include <string.h>
#include "thermo5_mock.h"
#include "thermo5_regs.h"


void mock_reset(mock_t *m)
{
    memset(m, 0, sizeof(*m));
    m->taps = 1;
    m->coeff[0] = THERMO5_Q14_ONE;
    m->id = THERMO5_IP_ID_VALUE;
    m->act_delay = 3;
    m->drain_ticks = 20;
    m->commit_ticks = 6;
    m->applied[1] = THERMO5_Q14_ONE;
    m->applied[0] = 1;
}

void mock_tick(mock_t *m)
{
    if (m->run && !m->active && !m->never_active && ++m->act_count >= m->act_delay) {
        m->active = 1;
        m->act_count = 0;
    }
    if (!m->run && m->active) {
        m->draining = 1;
        if (!m->stuck_draining && ++m->drain_count >= m->drain_ticks) {
            m->active = m->draining = 0;
            m->drain_count = 0;
        }
    }
    /* A commit applies only at a frame boundary, i.e. while data runs. */
    if (m->busy && m->active && !m->draining && ++m->commit_count >= m->commit_ticks) {
        memcpy(m->applied, m->mailbox, sizeof(m->applied));
        if (m->applied_count < 16)
            m->applied_c1[m->applied_count] = m->applied[1];
        m->applied_count++;
        m->busy = 0;
        m->done = 1;
        m->commit_count = 0;
    }
}

uint32_t mock_status(const mock_t *m)
{
    return (uint32_t)(m->busy | m->done << 1 | m->error << 2 |
                      m->active << 3 | m->draining << 4);
}

static int do_write(mock_t *m, uint32_t a, uint32_t v)
{
    int resp = THERMO5_RESP_OKAY;
    if (m->inject_write_resp) {
        resp = m->inject_write_resp;
        m->inject_write_resp = 0;
        return resp;
    }
    if (a == THERMO5_REG_CONTROL) {
        if ((v & THERMO5_CONTROL_COMMIT) && (m->busy || m->taps < 1 || m->taps > 1)) {
            m->error = 1;
            return THERMO5_RESP_SLVERR;
        }
        m->run = (int)(v & THERMO5_CONTROL_RUN);
        if (v & THERMO5_CONTROL_COMMIT) {
            m->mailbox[0] = m->taps;
            memcpy(&m->mailbox[1], m->coeff, sizeof(m->coeff));
            m->busy = 1;
            m->done = 0;
        }
    } else if (a == THERMO5_REG_STATUS) {
        if (v & THERMO5_STATUS_DONE) m->done = 0;
        if (v & THERMO5_STATUS_ERROR) m->error = 0;
    } else if (a == THERMO5_REG_TAPS) {
        m->taps = v & THERMO5_TAPS_MASK;
    } else if (a >= THERMO5_REG_COEFF && a <= 0x3C && !(a & 3)) {
        m->coeff[(a - THERMO5_REG_COEFF) / 4] = v;
    } else {
        resp = THERMO5_RESP_DECERR; /* includes the read-only IP_ID */
    }
    return resp;
}

/* The IP part of a reset: registers, run state, active bank, fault pins. */
static void reset_ip(mock_t *m)
{
    m->taps = 1;
    memset(m->coeff, 0, sizeof m->coeff);
    m->coeff[0] = THERMO5_Q14_ONE;
    m->run = m->active = m->draining = m->busy = m->done = m->error = 0;
    m->act_count = m->drain_count = m->commit_count = 0;
    memset(m->mailbox, 0, sizeof m->mailbox);
    memset(m->applied, 0, sizeof m->applied);
    m->applied[0] = 1;
    m->applied[1] = THERMO5_Q14_ONE;
    if (!m->faults_stuck)
        m->fault_pins = 0;
}

/* A mid-call reset before this access; 1 when the access is lost in it. */
static int reset_now(mock_t *m)
{
    if (!m->reset_at || m->accesses + 1 != m->reset_at)
        return 0;
    reset_ip(m);
    m->resets_injected++;
    if (!m->reset_during)
        return 0;
    m->accesses++;
    return 1;
}

/* Decide whether this access fails, and how. */
static int fault_now(mock_t *m, int *landed)
{
    *landed = m->fault_landed;
    if (++m->accesses == m->fault_at) {
        m->faults_injected++;
        return 1;
    }
    if (!m->fault_rate)
        return 0;
    m->fault_seed = m->fault_seed * 1664525u + 1013904223u;
    if ((m->fault_seed >> 8) % m->fault_rate)
        return 0;
    *landed = (int)(m->fault_seed >> 31);
    m->faults_injected++;
    return 1;
}

/* Access number fault_at fails. fault_landed=0: the access is lost (DECERR,
 * nothing changes). fault_landed=1: the access reaches the registers, but
 * the response reports SLVERR and read data is garbage. */
int mock_write(void *ctx, uint32_t a, uint32_t v)
{
    mock_t *m = ctx;
    int landed;
    m->writes++;
    mock_tick(m);
    if (reset_now(m))
        return THERMO5_RESP_DECERR;
    if (fault_now(m, &landed)) {
        if (!landed)
            return THERMO5_RESP_DECERR;
        (void)do_write(m, a, v);
        return THERMO5_RESP_SLVERR;
    }
    return do_write(m, a, v);
}

static int do_read(mock_t *m, uint32_t a, uint32_t *v)
{
    *v = 0;
    if (a == THERMO5_REG_CONTROL) *v = (uint32_t)m->run;
    else if (a == THERMO5_REG_STATUS) *v = mock_status(m);
    else if (a == THERMO5_REG_TAPS) *v = m->taps;
    else if (a == THERMO5_REG_IP_ID) *v = m->id;
    else if (a >= THERMO5_REG_COEFF && a <= 0x3C && !(a & 3))
        *v = m->coeff[(a - THERMO5_REG_COEFF) / 4];
    else return THERMO5_RESP_DECERR;
    return THERMO5_RESP_OKAY;
}

int mock_read(void *ctx, uint32_t a, uint32_t *v)
{
    mock_t *m = ctx;
    int landed;
    m->reads++;
    mock_tick(m);
    if (reset_now(m)) {
        *v = 0xDEADBEEFu;
        return THERMO5_RESP_DECERR;
    }
    if (fault_now(m, &landed)) {
        if (landed)
            (void)do_read(m, a, v);
        *v = 0xDEADBEEFu;
        return landed ? THERMO5_RESP_SLVERR : THERMO5_RESP_DECERR;
    }
    return do_read(m, a, v);
}

void mock_wait(void *ctx, uint32_t cycles)
{
    while (cycles--) mock_tick(ctx);
}

int mock_read_faults(void *ctx, uint32_t *faults)
{
    const mock_t *m = ctx;
    if (m->faults_read_fails)
        return -1;
    *faults = m->fault_pins;
    return 0;
}

int mock_common_reset(void *ctx)
{
    mock_t *m = ctx;
    const mock_t keep = *m;
    if (m->reset_fails)
        return -1;
    mock_reset(m);
    m->common_resets = keep.common_resets + 1;
    m->fault_at = keep.fault_at;
    m->fault_landed = keep.fault_landed;
    m->fault_rate = keep.fault_rate;
    m->fault_seed = keep.fault_seed;
    m->faults_injected = keep.faults_injected;
    m->faults_stuck = keep.faults_stuck;
    m->faults_read_fails = keep.faults_read_fails;
    if (keep.faults_stuck)
        m->fault_pins = keep.fault_pins;
    return 0;
}

thermo5_hal_t mock_hal(mock_t *m)
{
    const thermo5_hal_t hal = {
        .ctx = m, .write32 = mock_write, .read32 = mock_read, .wait_cycles = mock_wait,
        .read_faults = mock_read_faults, .common_reset = mock_common_reset,
    };
    return hal;
}
