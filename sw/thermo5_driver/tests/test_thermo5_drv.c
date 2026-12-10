/* Host unit test for the Thermo5 driver against the register-level mock in
 * thermo5_mock.c. */
#include <stdio.h>
#include <string.h>
#include "thermo5_drv.h"
#include "thermo5_fw_random.h"
#include "thermo5_mock.h"
#include "tx_basic.h"


static int failures, checks;
#define CHECK(cond) do { checks++; if (!(cond)) { failures++; \
    printf("FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); } } while (0)
#define CHECK_RC(expr, want) do { int rc_ = (expr); checks++; if (rc_ != (want)) { \
    failures++; printf("FAIL %s:%d: %s returned %s, expected %s\n", __FILE__, \
    __LINE__, #expr, thermo5_rc_name(rc_), thermo5_rc_name(want)); } } while (0)

static mock_t m;
static thermo5_hal_t hal = {.ctx = &m, .write32 = mock_write, .read32 = mock_read,
                            .wait_cycles = mock_wait};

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

/* ERROR and DONE are separate W1C bits: clearing ERROR must keep DONE. */
static void test_clear_errors_keeps_done(void)
{
    thermo5_dev_t d;
    uint32_t s = 0;
    open_dev(&d, 0);
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
    for (int n = 0; n < 50 && !(s & THERMO5_STATUS_DONE); n++)
        CHECK_RC(thermo5_read_status(&d, &s), THERMO5_OK);
    m.error = 1;
    CHECK_RC(thermo5_clear_errors(&d), THERMO5_OK);
    CHECK(m.done && !m.error);
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_OK);
    CHECK(!m.done);
    CHECK_RC(thermo5_stop(&d), THERMO5_OK);
}

/* Bus-fault sweep: one full lifecycle, with a DECERR injected on bus access
 * k for every k the fault-free run issues. Every API must stop at the fault,
 * return THERMO5_E_BUS and keep the lifecycle state it had before the call. */
static int fault_sequence(thermo5_dev_t *d, thermo5_state_t *state_at_fault)
{
    thermo5_init_opts_t o;
    uint32_t s;
    int rc;
    thermo5_default_opts(&o);
    o.poll_limit = 200;
    o.require_reset_image = 1;
    memset(d, 0, sizeof(*d));      /* UNINIT before thermo5_init */
#define SEQ(call) do { *state_at_fault = d->state; if ((rc = (call)) != THERMO5_OK) return rc; } while (0)
    SEQ(thermo5_init(d, &hal, &o));
    SEQ(thermo5_set_taps(d, 1));
    SEQ(thermo5_set_coeff_tap0(d, THERMO5_C1_RE, 12345));
    m.done = 1;                    /* stale DONE: commit_request clears it */
    SEQ(thermo5_commit_request(d));
    SEQ(thermo5_start(d));
    SEQ(thermo5_commit_wait(d));
    SEQ(thermo5_stop_request(d));
    SEQ(thermo5_wait_idle(d));
    SEQ(thermo5_read_status(d, &s));
    SEQ(thermo5_clear_errors(d));
#undef SEQ
    return THERMO5_OK;
}

static void test_bus_fault_sweep(void)
{
    thermo5_dev_t d;
    thermo5_state_t before;
    unsigned total, faults = 0;

    mock_reset(&m);
    CHECK_RC(fault_sequence(&d, &before), THERMO5_OK);
    total = m.accesses;
    CHECK(total > 20);
    for (unsigned k = 1; k <= total; k++) {
        mock_reset(&m);
        m.fault_at = k;
        int rc = fault_sequence(&d, &before);
        CHECK_RC(rc, THERMO5_E_BUS);
        CHECK(d.last_resp == THERMO5_RESP_DECERR);
        /* A failed call never advances the lifecycle; stop_request writes
         * RUN=0 last, so a failed STOP leaves the driver RUNNING. */
        CHECK(d.state == before);
        faults += rc == THERMO5_E_BUS;
    }
    printf("bus-fault sweep: %u/%u injected faults reported as E_BUS\n", faults, total);
}

/* thermo5_resync(): after an errored access whose effect is unknown, the
 * driver view is rebuilt from the registers. */
static void test_resync(void)
{
    thermo5_dev_t d, before;
    const int16_t c1[4] = {12345, 0, 0, 0};

    memset(&d, 0, sizeof d);
    d.hal = &hal;
    CHECK_RC(thermo5_resync(NULL), THERMO5_E_INVAL);
    CHECK_RC(thermo5_resync(&d), THERMO5_E_STATE);   /* before init */

    /* start: the RUN write landed, the response was an error. resync waits
     * for RUN_ACTIVE and reports RUNNING. */
    open_dev(&d, 1);
    m.fault_at = m.accesses + 2;   /* STATUS read, then the CONTROL write */
    m.fault_landed = 1;
    CHECK_RC(thermo5_start(&d), THERMO5_E_BUS);
    CHECK(d.state == THERMO5_STATE_IDLE && m.run == 1 && !m.active);
    CHECK_RC(thermo5_resync(&d), THERMO5_OK);
    CHECK(d.state == THERMO5_STATE_RUNNING && m.active);
    CHECK(d.last_status & THERMO5_STATUS_RUN_ACTIVE);
    CHECK(d.resyncs == 1);
    CHECK_RC(thermo5_start(&d), THERMO5_E_STATE);    /* no second RUN */
    /* RUN landed and RUN_ACTIVE is slower than the 15 resync reads: resync
     * waits for it. */
    open_dev(&d, 1);
    m.act_delay = 40;
    m.fault_at = m.accesses + 2;
    m.fault_landed = 1;
    CHECK_RC(thermo5_start(&d), THERMO5_E_BUS);
    CHECK_RC(thermo5_resync(&d), THERMO5_OK);
    CHECK(d.state == THERMO5_STATE_RUNNING && m.active && d.last_polls > 1);
    CHECK(d.last_status & THERMO5_STATUS_RUN_ACTIVE);
    /* The same write lost: still IDLE. */
    open_dev(&d, 1);
    m.fault_at = m.accesses + 2;
    CHECK_RC(thermo5_start(&d), THERMO5_E_BUS);
    CHECK_RC(thermo5_resync(&d), THERMO5_OK);
    CHECK(d.state == THERMO5_STATE_IDLE && m.run == 0);
    /* RUN landed but RUN_ACTIVE never comes: the poll budget applies. */
    open_dev(&d, 1);
    m.never_active = 1;
    m.fault_at = m.accesses + 2;
    m.fault_landed = 1;
    CHECK_RC(thermo5_start(&d), THERMO5_E_BUS);
    CHECK_RC(thermo5_resync(&d), THERMO5_E_TIMEOUT);

    /* commit_request: COMMIT landed (parked, BUSY) -> pending and recorded. */
    open_dev(&d, 1);
    CHECK_RC(thermo5_set_coeff(&d, THERMO5_C3_RE, c1), THERMO5_OK);
    m.fault_at = m.accesses + 3;   /* STATUS, TAPS, then the CONTROL write */
    m.fault_landed = 1;
    CHECK_RC(thermo5_commit_request(&d), THERMO5_E_BUS);
    CHECK(!d.commit_pending && !d.have_committed && d.commit_unsure && m.busy);
    CHECK_RC(thermo5_resync(&d), THERMO5_OK);
    CHECK(d.commit_pending && d.have_committed && !d.commit_unsure);
    CHECK(d.committed.coeff_lo[THERMO5_C3_RE] == 12345u);
    CHECK_RC(thermo5_commit_request(&d), THERMO5_E_BUSY); /* no double commit */
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_OK);
    CHECK(m.applied[1 + 2 * THERMO5_C3_RE] == 12345u);
    /* COMMIT lost: nothing pending, nothing recorded, the retry commits. */
    open_dev(&d, 1);
    CHECK_RC(thermo5_set_coeff(&d, THERMO5_C3_RE, c1), THERMO5_OK);
    m.fault_at = m.accesses + 3;
    CHECK_RC(thermo5_commit_request(&d), THERMO5_E_BUS);
    CHECK_RC(thermo5_resync(&d), THERMO5_OK);
    CHECK(!d.commit_pending && !d.have_committed && !d.commit_unsure && !m.busy);
    CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);

    /* commit_wait: the DONE clear was lost while running -> pending again,
     * and the retry clears DONE. While stopped an old DONE is not pending:
     * commit_request clears it. */
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    while (!m.done)
        mock_tick(&m);
    m.fault_at = m.accesses + 2;   /* the STATUS poll, then the DONE clear */
    m.fault_landed = 0;
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_E_BUS);
    CHECK(!d.commit_pending && m.done);
    CHECK_RC(thermo5_resync(&d), THERMO5_OK);
    CHECK(d.commit_pending);
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_OK);
    CHECK(!m.done);
    /* stop_request: RUN=0 landed -> DRAINING, then wait_idle. */
    m.fault_at = m.accesses + 2;
    m.fault_landed = 1;
    CHECK_RC(thermo5_stop_request(&d), THERMO5_E_BUS);
    CHECK(d.state == THERMO5_STATE_RUNNING);
    CHECK_RC(thermo5_resync(&d), THERMO5_OK);
    CHECK(d.state == THERMO5_STATE_DRAINING);
    CHECK_RC(thermo5_wait_idle(&d), THERMO5_OK);

    /* A landed shadow write whose response was an error: the word differs
     * from the driver copy only by the failed write, so resync reloads it. */
    {
        const int16_t im[4] = {0x55, 0, 0, 0};
        m.fault_at = m.accesses + 1;   /* the C1_IM low word */
        m.fault_landed = 1;
        CHECK_RC(thermo5_set_coeff(&d, THERMO5_C1_IM, im), THERMO5_E_BUS);
        CHECK(d.shadow.coeff_lo[THERMO5_C1_IM] == 0u && d.fail_write);
        CHECK_RC(thermo5_resync(&d), THERMO5_OK);
        CHECK(d.shadow.coeff_lo[THERMO5_C1_IM] == 0x55u && !d.fail_write);
        CHECK(d.shadow.taps == 1u);
    }
    /* A real contract violation stays visible. */
    m.error = 1;
    CHECK_RC(thermo5_resync(&d), THERMO5_E_HW);
    m.error = 0;
    /* Every failed resync read leaves the driver untouched. */
    for (unsigned k = 1; k <= 15; k++) {
        before = d;
        m.fault_at = m.accesses + k;
        m.fault_landed = (int)(k & 1u);
        CHECK_RC(thermo5_resync(&d), THERMO5_E_BUS);
        CHECK(d.state == before.state && d.resyncs == before.resyncs);
        CHECK(d.shadow.coeff_lo[THERMO5_C1_IM] == 0x55u);
    }

    /* Differences no failed write explains: the IP lost its state. resync
     * reports E_LOST and keeps the driver view for thermo5_recover(). */
    {
        static const struct { const char *what; int field; } lost[] = {
            {"shadow word", 0}, {"TAPS", 1}, {"RUN cleared while running", 2},
            {"RUN set while idle", 3}, {"RUN set while draining", 4},
            {"pending commit vanished", 5}, {"unrequested BUSY", 6},
            {"unrequested DONE", 7},
        };
        for (unsigned i = 0; i < sizeof lost / sizeof lost[0]; i++) {
            open_dev(&d, 1);
            switch (lost[i].field) {
            case 0: m.coeff[5] = 0x77u; break;
            case 1: m.taps = 2; break;
            case 2: CHECK_RC(thermo5_start(&d), THERMO5_OK); m.run = 0; break;
            case 3: m.run = 1; break;
            case 4:
                CHECK_RC(thermo5_start(&d), THERMO5_OK);
                CHECK_RC(thermo5_stop_request(&d), THERMO5_OK);
                m.run = 1;
                break;
            case 5:
                CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
                m.busy = 0;
                break;
            case 6: m.busy = 1; break;
            default: m.done = 1; break;
            }
            before = d;
            int rc = thermo5_resync(&d);
            CHECK_RC(rc, THERMO5_E_LOST);
            if (rc != THERMO5_E_LOST)
                printf("  resync missed: %s\n", lost[i].what);
            CHECK(d.state == before.state && d.commit_pending == before.commit_pending);
        }
        /* A failed DONE clear explains a DONE without a pending commit. */
        open_dev(&d, 1);
        CHECK_RC(thermo5_start(&d), THERMO5_OK);
        CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
        while (!m.done)
            mock_tick(&m);
        m.fault_at = m.accesses + 2;
        m.fault_landed = 0;
        CHECK_RC(thermo5_commit_wait(&d), THERMO5_E_BUS);
        CHECK_RC(thermo5_resync(&d), THERMO5_OK);
        CHECK(d.commit_pending);
    }
}

/* thermo5_verify(): a read-only comparison of the hardware with the driver
 * view; E_LOST on any difference. */
static void test_verify(void)
{
    thermo5_dev_t d;

    /* While running, a reset clears RUN: commit_request refuses before its
     * COMMIT write (which would set RUN again), and commit_wait fails at
     * the first poll instead of after the poll budget. */
    open_dev(&d, 1);
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    m.run = m.active = 0;
    unsigned before_writes = m.writes;
    CHECK_RC(thermo5_commit_request(&d), THERMO5_E_LOST);
    CHECK(m.writes == before_writes && !m.run && !d.commit_pending);
    open_dev(&d, 1);
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
    m.busy = 0;                    /* the commit was reset away */
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_E_LOST);
    CHECK(d.last_polls == 1);
    open_dev(&d, 1);
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
    m.run = m.active = 0;          /* RUN_ACTIVE dropped, commit still BUSY */
    m.commit_ticks = 1000000;
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_E_LOST);
    CHECK(d.last_polls == 1);

    memset(&d, 0, sizeof d);
    d.hal = &hal;
    CHECK_RC(thermo5_verify(NULL), THERMO5_E_INVAL);
    CHECK_RC(thermo5_verify(&d), THERMO5_E_STATE);
    open_dev(&d, 1);
    unsigned writes = m.writes;
    CHECK_RC(thermo5_verify(&d), THERMO5_OK);
    CHECK(m.writes == writes && d.state == THERMO5_STATE_IDLE);
    m.coeff[0] = 0x1234u;
    CHECK_RC(thermo5_verify(&d), THERMO5_E_LOST);
    m.coeff[0] = THERMO5_Q14_ONE;
    m.taps = 2;
    CHECK_RC(thermo5_verify(&d), THERMO5_E_LOST);
    m.taps = 1;
    m.coeff[11] = 1u;              /* the last coefficient word */
    CHECK_RC(thermo5_verify(&d), THERMO5_E_LOST);
    m.coeff[11] = 0u;
    m.run = 1;                     /* RUN while the driver is idle */
    CHECK_RC(thermo5_verify(&d), THERMO5_E_LOST);
    m.run = 0;
    m.active = 1;                  /* still active while the driver is idle */
    m.stuck_draining = 1;
    CHECK_RC(thermo5_verify(&d), THERMO5_E_LOST);
    open_dev(&d, 1);
    m.busy = 1;                    /* a commit the driver did not request */
    CHECK_RC(thermo5_verify(&d), THERMO5_E_LOST);
    open_dev(&d, 1);
    CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
    CHECK_RC(thermo5_verify(&d), THERMO5_OK);
    m.busy = 0;                    /* the parked commit was reset away */
    CHECK_RC(thermo5_verify(&d), THERMO5_E_LOST);
    open_dev(&d, 1);
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    CHECK_RC(thermo5_verify(&d), THERMO5_OK);
    m.run = 0;                     /* RUN cleared while running */
    CHECK_RC(thermo5_verify(&d), THERMO5_E_LOST);
    m.run = 1;
    m.active = 0;
    m.never_active = 1;            /* RUN_ACTIVE dropped */
    CHECK_RC(thermo5_verify(&d), THERMO5_E_LOST);
    open_dev(&d, 1);
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    CHECK_RC(thermo5_stop_request(&d), THERMO5_OK);
    CHECK_RC(thermo5_verify(&d), THERMO5_OK);   /* DRAINING */
    m.run = 1;
    CHECK_RC(thermo5_verify(&d), THERMO5_E_LOST);
    open_dev(&d, 1);
    m.error = 1;
    CHECK_RC(thermo5_verify(&d), THERMO5_E_HW);
    m.error = 0;
    for (unsigned k = 1; k <= 15; k++) {
        m.fault_at = m.accesses + k;
        CHECK_RC(thermo5_verify(&d), THERMO5_E_BUS);
    }
}

/* Platform for the example application on the mock, without logs. */
typedef struct sweep_host {
    int mismatches, committed;
} sweep_host_t;

static int sweep_source_ready(void *ctx, int packet, int restart)
{
    (void)ctx, (void)packet, (void)restart;
    return 0;
}

static int sweep_packet_tail(void *ctx, int packet)
{
    (void)ctx, (void)packet;
    return 0;
}

static int sweep_committed(void *ctx, int packet, int which, int16_t c1)
{
    sweep_host_t *h = ctx;
    (void)packet, (void)which;
    h->committed++;
    h->mismatches += m.applied[1] != (uint32_t)(uint16_t)c1;
    return 0;
}

static const int16_t sweep_start[2] = {13000, 14000};
static const int16_t sweep_update[2] = {17000, 18000};

/* Run packets [first, 2) of the two-packet plan. */
static int sweep_run_from(thermo5_dev_t *d, sweep_host_t *h, tx_report_t *r, int first,
                          int reset_image)
{
    static thermo5_hal_t full;
    const tx_platform_t platform = {
        .ctx = h, .source_ready = sweep_source_ready, .packet_tail = sweep_packet_tail,
        .committed = sweep_committed, .packet_done = NULL, .log = NULL,
    };
    const tx_plan_t plan = {.packets = 2 - first, .c1_start = sweep_start + first,
                            .c1_update = sweep_update + first,
                            .check_reset_image = reset_image};
    full = mock_hal(&m);
    memset(h, 0, sizeof *h);
    return tx_run(d, &full, &platform, &plan, r);
}

static int sweep_run(thermo5_dev_t *d, sweep_host_t *h, tx_report_t *r)
{
    return sweep_run_from(d, h, r, 0, 1);
}

/* The run ended as if no bus error had happened. */
static int sweep_clean(const thermo5_dev_t *d, const sweep_host_t *h)
{
    return h->mismatches == 0 && h->committed == 4 && d->state == THERMO5_STATE_IDLE &&
           !d->commit_pending && !m.run && !m.active && !m.busy && !m.done && !m.error &&
           m.applied[1] == (uint32_t)sweep_update[1] && m.coeff[0] == (uint32_t)sweep_update[1] &&
           d->committed.coeff_lo[THERMO5_C1_RE] == (uint32_t)sweep_update[1];
}

/* The same lifecycle with the naive policy: repeat the failed call. */
#define NAIVE(call) do { int rc_ = THERMO5_E_BUS; \
    for (int t_ = 0; t_ < 3 && rc_ == THERMO5_E_BUS; t_++) rc_ = (call); \
    if (rc_ != THERMO5_OK) return 1; } while (0)

static int naive_run(thermo5_dev_t *d)
{
    thermo5_init_opts_t o;
    thermo5_default_opts(&o);
    o.poll_limit = 200;
    NAIVE(thermo5_init(d, &hal, &o));
    for (int p = 0; p < 2; p++) {
        NAIVE(thermo5_set_coeff_tap0(d, THERMO5_C1_RE, sweep_start[p]));
        NAIVE(thermo5_commit_request(d));
        NAIVE(thermo5_start(d));
        NAIVE(thermo5_commit_wait(d));
        if (m.applied[1] != (uint32_t)sweep_start[p])
            return 1;
        NAIVE(thermo5_set_coeff_tap0(d, THERMO5_C1_RE, sweep_update[p]));
        NAIVE(thermo5_commit_request(d));
        NAIVE(thermo5_commit_wait(d));
        if (m.applied[1] != (uint32_t)sweep_update[p])
            return 1;
        NAIVE(thermo5_stop_request(d));
        NAIVE(thermo5_wait_idle(d));
    }
    return 0;
}

/* Bus-error policy of the example application (guide section 11): one
 * fault at every access of a two-packet run, lost or landed, then random
 * multi-fault runs. The run either completes bit-exact or reports
 * TX_E_DRIVER with E_BUS; it never ends with wrong coefficients. */
#define BUS_SEEDS 2000
static void test_bus_error_policy(void)
{
    thermo5_dev_t d;
    sweep_host_t h;
    tx_report_t r;
    unsigned total, ok[2] = {0, 0}, naive_bad[2] = {0, 0};
    unsigned completed = 0, gave_up = 0, injected = 0;

    mock_reset(&m);
    CHECK_RC(sweep_run(&d, &h, &r), TX_OK);
    CHECK(sweep_clean(&d, &h) && r.bus_errors == 0);
    total = m.accesses;
    for (int landed = 0; landed < 2; landed++) {
        for (unsigned k = 1; k <= total; k++) {
            mock_reset(&m);
            m.fault_at = k;
            m.fault_landed = landed;
            int status = sweep_run(&d, &h, &r);
            CHECK_RC(status, TX_OK);
            CHECK(sweep_clean(&d, &h));
            CHECK(r.bus_errors == 1 && m.faults_injected == 1);
            ok[landed] += status == TX_OK && sweep_clean(&d, &h);
            mock_reset(&m);
            m.fault_at = k;
            m.fault_landed = landed;
            naive_bad[landed] += (unsigned)naive_run(&d);
        }
    }
    /* Without resync the same faults break runs (the reason for the API). */
    CHECK(naive_bad[0] > 0 && naive_bad[1] > 0);
    printf("bus-error policy: one fault at each of %u accesses: lost %u/%u, landed %u/%u "
           "runs bit-exact; naive retry fails %u lost, %u landed\n", total, ok[0], total,
           ok[1], total, naive_bad[0], naive_bad[1]);

    for (uint32_t seed = 1; seed <= BUS_SEEDS; seed++) {
        mock_reset(&m);
        m.fault_rate = 40;
        m.fault_seed = seed;
        int status = sweep_run(&d, &h, &r);
        injected += m.faults_injected;
        if (status == TX_OK) {
            completed++;
            CHECK(sweep_clean(&d, &h));
            CHECK(r.bus_errors > 0 || m.faults_injected == 0);
        } else {
            gave_up++;
            CHECK_RC(status, TX_E_DRIVER);
            CHECK_RC(r.last_rc, THERMO5_E_BUS);
            CHECK(h.mismatches == 0);
        }
    }
    CHECK(completed > BUS_SEEDS / 2);

    /* tx_recover() repeats thermo5_recover() on E_BUS. fault_at survives
     * the common reset, so every attempt fails here and it gives up. */
    {
        sweep_host_t hr;
        const tx_platform_t platform = {
            .ctx = &hr, .source_ready = sweep_source_ready,
            .packet_tail = sweep_packet_tail, .committed = NULL,
            .packet_done = NULL, .log = NULL,
        };
        mock_reset(&m);
        CHECK_RC(sweep_run(&d, &h, &r), TX_OK);
        r.bus_errors = 0;
        m.fault_at = 1;
        CHECK_RC(tx_recover(&d, &platform, &r), TX_E_DRIVER);
        CHECK_RC(r.last_rc, THERMO5_E_BUS);
        CHECK(r.bus_errors == TX_BUS_RETRIES && m.common_resets == TX_BUS_RETRIES + 1);
        m.fault_at = 0;
        CHECK_RC(tx_recover(&d, &platform, &r), TX_OK);
        CHECK(m.coeff[0] == (uint32_t)sweep_update[1]);
    }
    printf("bus-error policy: %d random runs (1/40 accesses fail, %u faults): %u complete "
           "bit-exact, %u give up with E_BUS, 0 wrong values\n", BUS_SEEDS, injected,
           completed, gave_up);
}

/* Mid-call reset (guide section 12): the IP is reset just before one access
 * of a two-packet run, or during it (the access is lost), for every access.
 * The run must either end bit-exact (the reset changed nothing the
 * application relies on) or report the reset; then tx_recover and a resume
 * from the interrupted packet must end bit-exact. A commit of the reset
 * image (C1 = 1.0, never planned) must never go unreported. */
static void test_reset_midcall(void)
{
    thermo5_dev_t d;
    sweep_host_t h, hr;
    tx_report_t r;
    const tx_platform_t platform = {
        .ctx = &hr, .source_ready = sweep_source_ready, .packet_tail = sweep_packet_tail,
        .committed = NULL, .packet_done = NULL, .log = NULL,
    };
    unsigned total, harmless = 0, before_wrong = 0, after_wrong = 0, silent = 0;
    unsigned by_lost = 0, by_timeout = 0, next_call = 0;

    mock_reset(&m);
    CHECK_RC(sweep_run(&d, &h, &r), TX_OK);
    total = m.accesses;
    for (int during = 0; during < 2; during++) {
        for (unsigned k = 1; k <= total; k++) {
            unsigned wrong = 0;
            mock_reset(&m);
            m.reset_at = k;
            m.reset_during = during;
            int status = sweep_run(&d, &h, &r);
            CHECK(m.resets_injected == 1);
            for (unsigned i = 0; i < m.applied_count && i < 16; i++)
                wrong += m.applied_c1[i] == (uint32_t)THERMO5_Q14_ONE;
            if (status == TX_OK) {
                /* Nothing reported: nothing wrong may have been applied. */
                if (wrong || h.mismatches) {
                    silent++;
                    printf("  silent reset: k=%u during=%d\n", k, during);
                }
                int rc = thermo5_verify(&d);
                CHECK(rc == THERMO5_OK || rc == THERMO5_E_LOST);
                if (rc == THERMO5_OK)
                    harmless++;
                else
                    next_call++;  /* inside the last verify, after its compare */
                continue;
            }
            CHECK_RC(status, TX_E_DRIVER);
            CHECK(r.last_rc == THERMO5_E_LOST || r.last_rc == THERMO5_E_TIMEOUT);
            by_lost += r.last_rc == THERMO5_E_LOST;
            by_timeout += r.last_rc == THERMO5_E_TIMEOUT;
            if (wrong)
                after_wrong++;
            else
                before_wrong++;
            int done = r.packets_done;
            CHECK_RC(tx_recover(&d, &platform, &r), TX_OK);
            CHECK_RC(thermo5_verify(&d), THERMO5_OK);
            CHECK_RC(sweep_run_from(&d, &h, &r, done, 0), TX_OK);
            CHECK(h.mismatches == 0 && h.committed == 2 * (2 - done));
            CHECK_RC(thermo5_verify(&d), THERMO5_OK);
            CHECK(m.applied[1] == (uint32_t)sweep_update[1]);
        }
    }
    CHECK(silent == 0);
    CHECK(harmless + before_wrong + after_wrong + next_call == 2 * total);
    printf("mid-call reset: %u resets (each access, between and during): %u harmless, "
           "%u reported before any wrong commit, %u reported after a reset-image commit, "
           "%u seen by the next call, %u silent; reported as E_LOST %u, E_TIMEOUT %u\n",
           2 * total, harmless, before_wrong, after_wrong, next_call, silent, by_lost,
           by_timeout);
}

/* Remaining defensive paths: names, argument checks and unexpected STATUS. */
static void test_defensive_paths(void)
{
    thermo5_dev_t d, u;
    thermo5_init_opts_t o;
    const int16_t taps[4] = {1, 0, 0, 0};
    uint32_t s;

    for (int rc = 0; rc >= -10; rc--)
        CHECK(thermo5_rc_name(rc)[0] != '\0');
    CHECK(strcmp(thermo5_rc_name(-9), "E_LOST") == 0);
    CHECK(strcmp(thermo5_rc_name(-10), "E_UNKNOWN") == 0);
    for (int st = 0; st <= 4; st++)
        CHECK(thermo5_state_name((thermo5_state_t)st)[0] != '\0');
    CHECK(strcmp(thermo5_state_name((thermo5_state_t)4), "UNKNOWN") == 0);

    /* Argument checks. */
    CHECK_RC(thermo5_init(NULL, &hal, NULL), THERMO5_E_INVAL);
    CHECK_RC(thermo5_init(&d, NULL, NULL), THERMO5_E_INVAL);
    thermo5_default_opts(&o);
    o.poll_limit = 0;
    CHECK_RC(thermo5_init(&d, &hal, &o), THERMO5_E_INVAL);
    CHECK_RC(thermo5_set_taps(NULL, 1), THERMO5_E_INVAL);
    CHECK_RC(thermo5_set_coeff(NULL, THERMO5_C1_RE, taps), THERMO5_E_INVAL);
    CHECK_RC(thermo5_commit_request(NULL), THERMO5_E_INVAL);
    CHECK_RC(thermo5_commit_wait(NULL), THERMO5_E_INVAL);
    CHECK_RC(thermo5_stop_request(NULL), THERMO5_E_INVAL);
    CHECK_RC(thermo5_wait_idle(NULL), THERMO5_E_INVAL);
    CHECK_RC(thermo5_read_status(NULL, &s), THERMO5_E_INVAL);
    CHECK_RC(thermo5_clear_errors(NULL), THERMO5_E_INVAL);
    memset(&u, 0, sizeof(u));
    CHECK_RC(thermo5_set_coeff(&u, THERMO5_C1_RE, taps), THERMO5_E_STATE);
    CHECK_RC(thermo5_wait_idle(&u), THERMO5_E_STATE);

    /* init: device not idle, or a reset image that does not match. */
    mock_reset(&m);
    m.busy = 1;
    CHECK_RC(thermo5_init(&d, &hal, NULL), THERMO5_E_HW);
    o.poll_limit = 200;
    o.require_reset_image = 1;
    mock_reset(&m);
    m.done = 1;
    CHECK_RC(thermo5_init(&d, &hal, &o), THERMO5_E_HW);
    mock_reset(&m);
    m.taps = 0;
    CHECK_RC(thermo5_init(&d, &hal, &o), THERMO5_E_HW);

    /* commit_wait: STATUS.ERROR during the wait, and a commit that never
     * applies. */
    open_dev(&d, 0);
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
    m.error = 1;
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_E_HW);
    m.error = 0;
    m.busy = 0;
    m.done = 0;
    m.commit_ticks = 1000000;
    m.busy = 1;
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_E_TIMEOUT);

    /* start: the hardware is still active although the driver is idle. */
    open_dev(&d, 0);
    m.active = 1;
    m.draining = 1;
    m.stuck_draining = 1;
    CHECK_RC(thermo5_start(&d), THERMO5_E_BUSY);

    /* stop_request: RUN_ACTIVE dropped behind the driver's back. */
    open_dev(&d, 0);
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    m.active = 0;
    m.never_active = 1;
    CHECK_RC(thermo5_stop_request(&d), THERMO5_E_LOST);
}

/* Fault pins and recovery (thermo5_get_faults / thermo5_recover). */
static void test_recover(void)
{
    thermo5_dev_t d;
    thermo5_init_opts_t o;
    thermo5_hal_t full;
    uint32_t f = 0;
    const int16_t c3[4] = {-200, 0, 0, 0};

    thermo5_default_opts(&o);
    o.poll_limit = 200;
    mock_reset(&m);
    full = mock_hal(&m);
    CHECK_RC(thermo5_init(&d, &full, &o), THERMO5_OK);
    CHECK(d.shadow.taps == 1 && d.shadow.coeff_lo[THERMO5_C1_RE] == THERMO5_Q14_ONE);
    /* Recovery before any commit keeps the reset image. */
    CHECK_RC(thermo5_recover(&d), THERMO5_OK);
    CHECK(m.common_resets == 1 && d.recoveries == 1 && !d.have_committed);
    CHECK(m.coeff[0] == THERMO5_Q14_ONE && d.bus_writes == 0);

    /* Commit a bundle, run, then a fault pin rises while RUNNING. */
    CHECK_RC(thermo5_set_coeff_tap0(&d, THERMO5_C1_RE, 12345), THERMO5_OK);
    CHECK_RC(thermo5_set_coeff(&d, THERMO5_C3_RE, c3), THERMO5_OK);
    CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_OK);
    CHECK_RC(thermo5_set_coeff_tap0(&d, THERMO5_C1_RE, 999), THERMO5_OK); /* not committed */
    CHECK_RC(thermo5_get_faults(&d, &f), THERMO5_OK);
    CHECK(f == 0);
    m.fault_pins = THERMO5_FAULT_CORE_UNDERFLOW;
    CHECK_RC(thermo5_get_faults(&d, &f), THERMO5_OK);
    CHECK(f == THERMO5_FAULT_CORE_UNDERFLOW);
    CHECK_RC(thermo5_recover(&d), THERMO5_OK);
    CHECK(m.common_resets == 2 && d.recoveries == 2 && m.fault_pins == 0);
    CHECK(d.state == THERMO5_STATE_IDLE && !d.commit_pending && !m.run && !m.busy);
    /* The last committed bundle is back in the shadow bank, not the
     * uncommitted 999, and nothing was committed by recover(). */
    CHECK(m.coeff[0] == 12345 && m.coeff[4] == 0xFF38u && m.taps == 1);
    CHECK(d.shadow.coeff_lo[THERMO5_C1_RE] == 12345 && d.have_committed);
    CHECK(m.applied[1] == THERMO5_Q14_ONE);
    CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
    CHECK_RC(thermo5_start(&d), THERMO5_OK);
    CHECK_RC(thermo5_commit_wait(&d), THERMO5_OK);
    CHECK(m.applied[1] == 12345 && m.applied[5] == 0xFF38u);
    CHECK(d.opts.require_reset_image == 0);

    /* Recovery from a stuck drain (timeout) and from a failed init. */
    m.stuck_draining = 1;
    CHECK_RC(thermo5_stop(&d), THERMO5_E_TIMEOUT);
    CHECK_RC(thermo5_recover(&d), THERMO5_OK);
    CHECK(d.state == THERMO5_STATE_IDLE && !m.draining);
    m.busy = 1;
    CHECK_RC(thermo5_init(&d, &full, &o), THERMO5_E_HW);
    CHECK_RC(thermo5_recover(&d), THERMO5_OK);
    CHECK(d.state == THERMO5_STATE_IDLE);

    /* Failures: pins that survive the reset, a reset that fails, a fault
     * hook that fails, and bus faults during the restore writes. */
    CHECK_RC(thermo5_set_coeff_tap0(&d, THERMO5_C1_RE, 4321), THERMO5_OK);
    CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
    m.fault_pins = THERMO5_FAULT_RF_STREAM;
    m.faults_stuck = 1;
    CHECK_RC(thermo5_recover(&d), THERMO5_E_HW);
    m.faults_stuck = 0;
    m.fault_pins = 0;
    m.faults_read_fails = 1;
    CHECK_RC(thermo5_get_faults(&d, &f), THERMO5_E_BUS);
    CHECK_RC(thermo5_recover(&d), THERMO5_E_BUS);
    m.faults_read_fails = 0;
    m.reset_fails = 1;
    CHECK_RC(thermo5_recover(&d), THERMO5_E_HW);
    m.reset_fails = 0;
    CHECK_RC(thermo5_recover(&d), THERMO5_OK);
    CHECK(m.coeff[0] == 4321);
    unsigned total;
    m.fault_at = 0;
    m.accesses = 0;
    CHECK_RC(thermo5_recover(&d), THERMO5_OK);
    total = m.accesses;             /* accesses after the reset */
    for (unsigned k = 1; k <= total; k++) {
        m.fault_at = k;
        CHECK_RC(thermo5_recover(&d), THERMO5_E_BUS);
        m.fault_at = 0;
        CHECK_RC(thermo5_recover(&d), THERMO5_OK);
        CHECK(m.coeff[0] == 4321);
    }

    /* Optional hooks absent, and recover before any init. */
    thermo5_hal_t bare = {.ctx = &m, .write32 = mock_write, .read32 = mock_read,
                          .wait_cycles = mock_wait};
    open_dev(&d, 0);
    d.hal = &bare;
    CHECK_RC(thermo5_get_faults(&d, &f), THERMO5_E_NOTSUP);
    CHECK_RC(thermo5_recover(&d), THERMO5_E_NOTSUP);
    CHECK_RC(thermo5_get_faults(NULL, &f), THERMO5_E_INVAL);
    CHECK_RC(thermo5_recover(NULL), THERMO5_E_INVAL);
    thermo5_dev_t u;
    memset(&u, 0, sizeof(u));
    u.hal = &full;
    CHECK_RC(thermo5_recover(&u), THERMO5_E_STATE);
    printf("recover: %u restore bus faults reported as E_BUS\n", total);
}

/* Constrained-random firmware: random API calls at every lifecycle point,
 * each predicted by the independent model in thermo5_fw_random.c. The
 * legal flow around them must still apply exactly the legal coefficients. */
#define FW_SEEDS 400
static void fw_check(t5_fw_model_t *fm, int rc)
{
    checks++;
    if (rc) {
        failures++;
        printf("FAIL random firmware seed state: %s\n", fm->error);
    }
}

static void test_random_firmware(void)
{
    static uint32_t hits[T5_FW_OP_COUNT][T5_FW_PH_COUNT];
    uint32_t ops = 0;

    for (uint32_t seed = 1; seed <= FW_SEEDS; seed++) {
        thermo5_dev_t d;
        t5_fw_model_t fm;
        open_dev(&d, 1);
        t5_fw_init(&fm, seed * 2654435761u, 1);
        for (int packet = 0; packet < 2; packet++) {
            const int16_t c_parked = (int16_t)(12000 + 100 * packet + (int)seed);
            const int16_t c_runtime = (int16_t)(c_parked + 3000);
            fw_check(&fm, t5_fw_noise(&fm, &d, 8));
            fw_check(&fm, t5_fw_restore(&fm, &d));
            CHECK_RC(thermo5_set_coeff_tap0(&d, THERMO5_C1_RE, c_parked), THERMO5_OK);
            t5_fw_event(&fm, T5_FW_EV_SET_C1, c_parked);
            CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
            t5_fw_event(&fm, T5_FW_EV_COMMIT_REQUEST, 0);
            fw_check(&fm, t5_fw_noise(&fm, &d, 8));
            CHECK_RC(thermo5_start(&d), THERMO5_OK);
            t5_fw_event(&fm, T5_FW_EV_START, 0);
            CHECK_RC(thermo5_commit_wait(&d), THERMO5_OK);
            t5_fw_event(&fm, T5_FW_EV_COMMIT_DONE, 0);
            CHECK(m.applied[1] == (uint32_t)(uint16_t)c_parked);
            for (int c = 2; c < 13; c++)
                CHECK(m.applied[c] == 0);
            fw_check(&fm, t5_fw_noise(&fm, &d, 8));
            CHECK_RC(thermo5_set_coeff_tap0(&d, THERMO5_C1_RE, c_runtime), THERMO5_OK);
            t5_fw_event(&fm, T5_FW_EV_SET_C1, c_runtime);
            CHECK_RC(thermo5_commit_request(&d), THERMO5_OK);
            t5_fw_event(&fm, T5_FW_EV_COMMIT_REQUEST, 0);
            CHECK_RC(thermo5_commit_wait(&d), THERMO5_OK);
            t5_fw_event(&fm, T5_FW_EV_COMMIT_DONE, 0);
            CHECK(m.applied[1] == (uint32_t)(uint16_t)c_runtime && m.applied[0] == 1);
            for (int c = 2; c < 13; c++)
                CHECK(m.applied[c] == 0);
            fw_check(&fm, t5_fw_noise(&fm, &d, 8));
            CHECK_RC(thermo5_stop_request(&d), THERMO5_OK);
            t5_fw_event(&fm, T5_FW_EV_STOP_REQUEST, 0);
            fw_check(&fm, t5_fw_noise(&fm, &d, 8));
            CHECK_RC(thermo5_wait_idle(&d), THERMO5_OK);
            t5_fw_event(&fm, T5_FW_EV_IDLE, 0);
        }
        CHECK(!m.error);
        ops += fm.ops;
        for (int o = 0; o < T5_FW_OP_COUNT; o++)
            for (int p = 0; p < T5_FW_PH_COUNT; p++)
                hits[o][p] += fm.hits[o][p];
    }
    /* Every legal (call, phase) pair of the constraint must have been hit. */
    unsigned bins = 0, hit = 0;
    for (int o = 0; o < T5_FW_OP_COUNT; o++)
        for (int p = 0; p < T5_FW_PH_COUNT; p++)
            if (hits[o][p]) hit++;
    for (int o = 0; o < T5_FW_OP_COUNT; o++)
        for (int p = 0; p < T5_FW_PH_COUNT; p++)
            bins += t5_fw_allowed(o, p, 1);
    CHECK(hit == bins);
    printf("random firmware: %d seeds, %u calls, %u/%u (call, phase) bins\n",
           FW_SEEDS, (unsigned)ops, hit, bins);
}

int main(void)
{
    test_init();
    test_lifecycle();
    test_contract_guards();
    test_hardware_rejections();
    test_timeouts();
    test_coefficient_packing();
    test_clear_errors_keeps_done();
    test_bus_fault_sweep();
    test_resync();
    test_verify();
    test_bus_error_policy();
    test_reset_midcall();
    test_defensive_paths();
    test_recover();
    test_random_firmware();
    printf("%s: %d checks, %d failures\n", failures ? "FAIL" : "PASS", checks, failures);
    return failures != 0;
}
