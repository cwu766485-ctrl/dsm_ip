/* Host unit test for the Thermo5 driver. The mock follows the CSR behavior of
 * rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv at the register level:
 * CONTROL writes overwrite RUN, COMMIT returns SLVERR while BUSY or with an
 * illegal TAPS value and then sets ERROR, IP_ID and unmapped writes return
 * DECERR, DONE/ERROR are W1C. Time advances by one tick per bus access plus
 * the HAL wait cycles. It is not a cycle-accurate model. */
#include <stdio.h>
#include <string.h>
#include "thermo5_drv.h"

typedef struct mock {
    uint32_t taps, coeff[12], id;
    int run, active, draining, busy, done, error;
    int act_delay, drain_ticks, commit_ticks;
    int act_count, drain_count, commit_count;
    int stuck_draining, never_active, inject_write_resp;
    uint32_t mailbox[13], applied[13];
    unsigned writes, reads;
} mock_t;

static void mock_reset(mock_t *m)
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

static void mock_tick(mock_t *m)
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
        m->busy = 0;
        m->done = 1;
        m->commit_count = 0;
    }
}

static uint32_t mock_status(const mock_t *m)
{
    return (uint32_t)(m->busy | m->done << 1 | m->error << 2 |
                      m->active << 3 | m->draining << 4);
}

static int mock_write(void *ctx, uint32_t a, uint32_t v)
{
    mock_t *m = ctx;
    int resp = THERMO5_RESP_OKAY;
    m->writes++;
    mock_tick(m);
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

static int mock_read(void *ctx, uint32_t a, uint32_t *v)
{
    mock_t *m = ctx;
    m->reads++;
    mock_tick(m);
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

static void mock_wait(void *ctx, uint32_t cycles)
{
    while (cycles--) mock_tick(ctx);
}

static int failures, checks;
#define CHECK(cond) do { checks++; if (!(cond)) { failures++; \
    printf("FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); } } while (0)
#define CHECK_RC(expr, want) do { int rc_ = (expr); checks++; if (rc_ != (want)) { \
    failures++; printf("FAIL %s:%d: %s returned %s, expected %s\n", __FILE__, \
    __LINE__, #expr, thermo5_rc_name(rc_), thermo5_rc_name(want)); } } while (0)

static mock_t m;
static thermo5_hal_t hal = {&m, mock_write, mock_read, mock_wait};

static void open_dev(thermo5_dev_t *d, int reset_image)
{
    thermo5_init_opts_t o;
    thermo5_default_opts(&o);
    o.poll_limit = 200;
    o.require_reset_image = reset_image;
    mock_reset(&m);
    CHECK_RC(thermo5_init(d, &hal, &o), THERMO5_OK);
}

static void test_init(void)
{
    thermo5_dev_t d;
    open_dev(&d, 1);
    CHECK(d.state == THERMO5_STATE_IDLE);
    CHECK(d.bus_writes == 0);

    mock_reset(&m);
    m.id = 0x12345678;
    CHECK_RC(thermo5_init(&d, &hal, NULL), THERMO5_E_NODEV);

    mock_reset(&m);
    m.run = 1;
    CHECK_RC(thermo5_init(&d, &hal, NULL), THERMO5_E_HW);

    thermo5_init_opts_t o;
    thermo5_default_opts(&o);
    o.require_reset_image = 1;
    mock_reset(&m);
    m.coeff[0] = 0x1234;
    CHECK_RC(thermo5_init(&d, &hal, &o), THERMO5_E_HW);
    o.max_taps = 0;
    CHECK_RC(thermo5_init(&d, &hal, &o), THERMO5_E_INVAL);
}

static void test_lifecycle(void)
{
    thermo5_dev_t d;
    open_dev(&d, 1);
    /* Parked commit while idle, applied once RUN starts frames. */
    CHECK_RC(thermo5_set_coeff_tap0(&d, THERMO5_C1_RE, 15000), THERMO5_OK);
    CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
    CHECK(m.busy && !m.run);
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    CHECK(d.state == THERMO5_STATE_RUNNING);
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_OK);
    CHECK(m.applied[1] == 15000 && !m.done);
    /* Runtime commit keeps RUN asserted. */
    CHECK_RC(thermo5_set_coeff_tap0(&d, THERMO5_C1_RE, 19000), THERMO5_OK);
    CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
    CHECK(m.run == 1);
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_OK);
    CHECK(m.applied[1] == 19000);
    CHECK_RC(thermo5_stop(&d), THERMO5_OK);
    CHECK(d.state == THERMO5_STATE_IDLE && !m.active && !m.draining);
    /* Drained restart is legal. */
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    CHECK_RC(thermo5_stop(&d), THERMO5_OK);
}

static void test_contract_guards(void)
{
    thermo5_dev_t d;
    uint32_t w;
    open_dev(&d, 0);

    w = d.bus_writes;
    CHECK_RC(thermo5_stop_request(&d), THERMO5_E_STATE);   /* STOP before RUN */
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_E_STATE);    /* nothing pending */
    CHECK_RC(thermo5_set_taps(&d, 0), THERMO5_E_INVAL);
    CHECK_RC(thermo5_set_taps(&d, 2), THERMO5_E_INVAL);    /* product cap */
    const int16_t taps[4] = {1, 2, 0, 0};
    CHECK_RC(thermo5_set_coeff(&d, THERMO5_C3_RE, taps), THERMO5_E_INVAL);
    CHECK_RC(thermo5_set_coeff_tap0(&d, (enum thermo5_coeff_index)6, 1), THERMO5_E_INVAL);
    CHECK(d.bus_writes == w);

    /* Parked commit: waiting while idle can never complete. */
    CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
    w = d.bus_writes;
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_E_STATE);
    CHECK_RC(thermo5_commit_request(&d), THERMO5_E_BUSY);  /* second commit */
    CHECK(d.bus_writes == w && !m.error);

    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_OK);
    CHECK_RC(thermo5_stop_request(&d), THERMO5_OK);
    CHECK(m.draining || m.active);
    w = d.bus_writes;
    unsigned rejected = d.rejected_calls;
    CHECK_RC(thermo5_start(&d), THERMO5_E_STATE);          /* RUN during drain */
    CHECK_RC(thermo5_commit_request(&d), THERMO5_E_STATE); /* driver policy */
    CHECK(d.bus_writes == w && d.rejected_calls == rejected + 2);
    CHECK_RC(thermo5_wait_idle(&d), THERMO5_OK);
    CHECK_RC(thermo5_start(&d), THERMO5_OK);

    thermo5_dev_t u;
    memset(&u, 0, sizeof(u));
    CHECK_RC(thermo5_set_taps(&u, 1), THERMO5_E_STATE);
    CHECK_RC(thermo5_start(NULL), THERMO5_E_INVAL);
}

static void test_hardware_rejections(void)
{
    thermo5_dev_t d;
    uint32_t s;
    open_dev(&d, 0);

    /* An illegal TAPS value written behind the driver is caught before
     * the bus write that would return SLVERR. */
    CHECK(mock_write(&m, THERMO5_REG_TAPS, 0) == THERMO5_RESP_OKAY);
    unsigned w = d.bus_writes;
    CHECK_RC(thermo5_commit_request(&d), THERMO5_E_INVAL);
    CHECK(d.bus_writes == w && !m.error);
    CHECK(mock_write(&m, THERMO5_REG_TAPS, 1) == THERMO5_RESP_OKAY);

    /* Hardware BUSY that the driver did not start is reported, not hit. */
    m.busy = 1;
    CHECK_RC(thermo5_commit_request(&d), THERMO5_E_BUSY);
    CHECK(!m.error);
    m.busy = 0;

    /* Raw HAL view of the hardware rejections the driver relies on. */
    CHECK(mock_write(&m, THERMO5_REG_IP_ID, 0) == THERMO5_RESP_DECERR);
    CHECK(mock_write(&m, 0x40, 0) == THERMO5_RESP_DECERR);
    m.busy = 1;
    CHECK(mock_write(&m, THERMO5_REG_CONTROL, THERMO5_CONTROL_COMMIT) == THERMO5_RESP_SLVERR);
    m.busy = 0;
    CHECK_RC(thermo5_read_status(&d, &s), THERMO5_OK);
    CHECK(s & THERMO5_STATUS_ERROR);
    CHECK_RC(thermo5_clear_errors(&d), THERMO5_OK);
    CHECK_RC(thermo5_read_status(&d, &s), THERMO5_OK);
    CHECK(!(s & THERMO5_STATUS_ERROR));

    /* A bus error on the commit write is surfaced as E_BUS. */
    m.inject_write_resp = THERMO5_RESP_SLVERR;
    CHECK_RC(thermo5_commit_request(&d), THERMO5_E_BUS);
    CHECK(d.last_resp == THERMO5_RESP_SLVERR && !d.commit_pending);
}

static void test_timeouts(void)
{
    thermo5_dev_t d;
    open_dev(&d, 0);
    m.never_active = 1;
    CHECK_RC(thermo5_start(&d), THERMO5_E_TIMEOUT);
    CHECK(d.state == THERMO5_STATE_IDLE);

    open_dev(&d, 0);
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    m.stuck_draining = 1;
    CHECK_RC(thermo5_stop(&d), THERMO5_E_TIMEOUT);
    CHECK(d.state == THERMO5_STATE_DRAINING);
    CHECK_RC(thermo5_start(&d), THERMO5_E_STATE);
}

static void test_coefficient_packing(void)
{
    thermo5_dev_t d;
    thermo5_init_opts_t o;
    thermo5_default_opts(&o);
    mock_reset(&m);
    o.max_taps = 4;
    CHECK_RC(thermo5_init(&d, &hal, &o), THERMO5_OK);
    const int16_t taps[4] = {-16384, 0x1234, -1, 0x7fff};
    CHECK_RC(thermo5_set_coeff(&d, THERMO5_C5_IM, taps), THERMO5_OK);
    CHECK(m.coeff[10] == 0x1234C000u);
    CHECK(m.coeff[11] == 0x7fffFFFFu);
    CHECK_RC(thermo5_set_coeff_tap0(&d, THERMO5_C1_RE, -2), THERMO5_OK);
    CHECK(m.coeff[0] == 0x0000FFFEu && m.coeff[1] == 0);
}

int main(void)
{
    test_init();
    test_lifecycle();
    test_contract_guards();
    test_hardware_rejections();
    test_timeouts();
    test_coefficient_packing();
    printf("%s: %d checks, %d failures\n", failures ? "FAIL" : "PASS", checks, failures);
    return failures != 0;
}
