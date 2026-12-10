/* Host unit test for the Thermo5 driver against the register-level mock in
 * thermo5_mock.c. */
#include <stdio.h>
#include <string.h>
#include "thermo5_drv.h"
#include "thermo5_fw_random.h"
#include "thermo5_mock.h"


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

/* Remaining defensive paths: names, argument checks and unexpected STATUS. */
static void test_defensive_paths(void)
{
    thermo5_dev_t d, u;
    thermo5_init_opts_t o;
    const int16_t taps[4] = {1, 0, 0, 0};
    uint32_t s;

    for (int rc = 0; rc >= -9; rc--)
        CHECK(thermo5_rc_name(rc)[0] != '\0');
    CHECK(strcmp(thermo5_rc_name(-8), "E_NOTSUP") == 0);
    CHECK(strcmp(thermo5_rc_name(-9), "E_UNKNOWN") == 0);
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
    CHECK_RC(thermo5_stop_request(&d), THERMO5_E_HW);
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
    test_defensive_paths();
    test_recover();
    test_random_firmware();
    printf("%s: %d checks, %d failures\n", failures ? "FAIL" : "PASS", checks, failures);
    return failures != 0;
}
