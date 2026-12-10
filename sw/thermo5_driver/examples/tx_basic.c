/* Example application. See tx_basic.h. Each step cites the programming
 * guide section it follows. */
#include <stdio.h>
#include "tx_basic.h"

static void say(const tx_platform_t *p, const char *step, int rc)
{
    char text[160];
    if (!p->log)
        return;
    snprintf(text, sizeof text, "tx_basic: %s -> %s", step, thermo5_rc_name(rc));
    p->log(p->ctx, text);
}

#define PLAT(call) do { if ((call) != 0) return TX_E_PLATFORM; } while (0)

/* Guide section 9: time budgets. With poll_gap=4 one poll is about
 * 90-100 ns at 100 MHz; 200 polls cover the 10 us commit budget. Drain
 * time depends on the rest of the packet; packet_tail() keeps it short. */
#define TX_POLL_LIMIT 200u

static int check_faults(thermo5_dev_t *dev, const tx_platform_t *platform,
                        tx_report_t *report, int packet)
{
    uint32_t faults = 0;
    int rc = thermo5_get_faults(dev, &faults);   /* guide section 8, rule 3 */
    if (rc == THERMO5_E_NOTSUP)
        return TX_OK;                            /* SoC has no fault input */
    say(platform, "thermo5_get_faults(dev, &faults)", rc);
    if (rc != THERMO5_OK) {
        report->last_rc = rc;
        return TX_E_DRIVER;
    }
    if (faults) {
        report->faults = faults;
        report->fault_packet = packet;
        return TX_E_FAULT;
    }
    return TX_OK;
}

/* The driver steps of tx_run(). Each one either is idempotent (init and
 * shadow writes) or has a hardware-visible result that thermo5_resync()
 * can see, so a bus error never leaves the run in an unknown state. */
enum tx_step { ST_INIT, ST_COEFF, ST_COMMIT, ST_START, ST_COMMIT_WAIT, ST_STOP, ST_WAIT_IDLE,
                ST_VERIFY };

static const char *const step_name[] = {
    "thermo5_init(dev, hal, &opts)", "thermo5_set_coeff_tap0(dev, THERMO5_C1_RE, c1)",
    "thermo5_commit_request(dev)", "thermo5_start(dev)", "thermo5_commit_wait(dev)",
    "thermo5_stop_request(dev)", "thermo5_wait_idle(dev)", "thermo5_verify(dev)",
};

typedef struct tx_ctx {
    thermo5_dev_t *dev;
    const thermo5_hal_t *hal;
    const thermo5_init_opts_t *opts;
    const tx_platform_t *platform;
    tx_report_t *report;
} tx_ctx_t;

static int attempt(const tx_ctx_t *c, enum tx_step step, int16_t c1)
{
    switch (step) {
    case ST_INIT: return thermo5_init(c->dev, c->hal, c->opts);
    case ST_COEFF: return thermo5_set_coeff_tap0(c->dev, THERMO5_C1_RE, c1);
    case ST_COMMIT: return thermo5_commit_request(c->dev);
    case ST_START: return thermo5_start(c->dev);
    case ST_COMMIT_WAIT: return thermo5_commit_wait(c->dev);
    case ST_STOP: return thermo5_stop_request(c->dev);
    case ST_WAIT_IDLE: return thermo5_wait_idle(c->dev);
    case ST_VERIFY: return thermo5_verify(c->dev);
    }
    return THERMO5_E_INVAL;
}

/* After thermo5_resync(): did the failed step reach the hardware anyway?
 * In tx_run() no commit is pending before ST_COMMIT and the device runs
 * before ST_STOP, so the resynchronized view answers it. */
static int took_effect(const thermo5_dev_t *dev, enum tx_step step)
{
    switch (step) {
    case ST_COMMIT: return dev->commit_pending;
    case ST_START: return dev->state == THERMO5_STATE_RUNNING;
    case ST_COMMIT_WAIT: return !dev->commit_pending;
    case ST_STOP: return dev->state != THERMO5_STATE_RUNNING;
    case ST_WAIT_IDLE: return dev->state == THERMO5_STATE_IDLE;
    case ST_INIT:
    case ST_COEFF:
    case ST_VERIFY: return 0; /* idempotent: just repeat them */
    }
    return 0;
}

/* Guide section 11: bus-error policy. Other errors stop the run. */
static int step(const tx_ctx_t *c, enum tx_step st, int16_t c1)
{
    int rc = attempt(c, st, c1);
    say(c->platform, step_name[st], rc);
    for (int retry = 0; rc == THERMO5_E_BUS && retry < TX_BUS_RETRIES; retry++) {
        c->report->bus_errors++;
        /* init and verify only read: nothing can have landed, repeat them. */
        if (st != ST_INIT && st != ST_VERIFY) {
            rc = thermo5_resync(c->dev);
            say(c->platform, "thermo5_resync(dev)", rc);
            if (rc == THERMO5_E_BUS)
                continue;
            if (rc != THERMO5_OK)
                break;
            if (took_effect(c->dev, st))
                break;
        }
        rc = attempt(c, st, c1);
        say(c->platform, step_name[st], rc);
    }
    if (rc != THERMO5_OK) {
        c->report->last_rc = rc;
        return TX_E_DRIVER;
    }
    return TX_OK;
}

#define DRV(st, c1) do { int s_ = step(&c, (st), (c1)); \
    if (s_ != TX_OK) return s_; } while (0)

int tx_run(thermo5_dev_t *dev, const thermo5_hal_t *hal, const tx_platform_t *platform,
           const tx_plan_t *plan, tx_report_t *report)
{
    thermo5_init_opts_t opts;
    const tx_ctx_t c = { dev, hal, &opts, platform, report };
    int restart = 0, status;

    report->packets_done = 0;
    report->faults = 0;
    report->fault_packet = -1;
    report->last_rc = THERMO5_OK;
    report->bus_errors = 0;

    /* Section 3: bring-up. The product build has DPD_MAX_TAPS=1. */
    thermo5_default_opts(&opts);
    opts.max_taps = 1;
    opts.poll_limit = TX_POLL_LIMIT;
    opts.require_reset_image = plan->check_reset_image;
    DRV(ST_INIT, 0);
    if ((status = check_faults(dev, platform, report, -1)) != TX_OK)
        return status;

    for (int p = 0; p < plan->packets; p++) {
        /* Section 4: shadow write, then a commit. While stopped the commit
         * parks and applies at the first frame after RUN. */
        DRV(ST_COEFF, plan->c1_start[p]);
        DRV(ST_COMMIT, 0);
        /* Section 12: a reset between the shadow write and COMMIT would park
         * the reset image; the readback after COMMIT shows it. */
        DRV(ST_VERIFY, 0);
        /* Sections 5 and 8: the source must be ready before RUN. */
        PLAT(platform->source_ready(platform->ctx, p, restart));
        DRV(ST_START, 0);
        DRV(ST_COMMIT_WAIT, 0);
        if (platform->committed)
            PLAT(platform->committed(platform->ctx, p, 0, plan->c1_start[p]));

        /* Section 4: a runtime update keeps RUN set (the driver carries it). */
        DRV(ST_COEFF, plan->c1_update[p]);
        DRV(ST_COMMIT, 0);
        DRV(ST_COMMIT_WAIT, 0);
        /* No readback here: the stop must be issued before TLAST, and while
         * running a reset is already visible (RUN_ACTIVE drops; checked by
         * commit_request, commit_wait and stop_request). */
        if (platform->committed)
            PLAT(platform->committed(platform->ctx, p, 1, plan->c1_update[p]));

        /* Section 5: graceful stop, then wait for idle before any restart. */
        PLAT(platform->packet_tail(platform->ctx, p));
        DRV(ST_STOP, 0);
        DRV(ST_WAIT_IDLE, 0);
        /* Section 12: a reset makes the device look idle; only the
         * configuration readback shows it. */
        DRV(ST_VERIFY, 0);
        restart = 1;
        if (platform->packet_done)
            PLAT(platform->packet_done(platform->ctx, p));
        report->packets_done = p + 1;
        if ((status = check_faults(dev, platform, report, p)) != TX_OK)
            return status;
    }
    return TX_OK;
}

int tx_recover(thermo5_dev_t *dev, const tx_platform_t *platform, tx_report_t *report)
{
    uint32_t faults = 0;
    int rc;

    /* Section 8, rule 2: a fault pin, a timeout or a contract violation is
     * handled as a full reinitialization. */
    rc = thermo5_recover(dev);
    say(platform, "thermo5_recover(dev)", rc);
    /* recover starts with a reset, so a bus error is retried as a whole. */
    for (int retry = 0; rc == THERMO5_E_BUS && retry < TX_BUS_RETRIES; retry++) {
        report->bus_errors++;
        rc = thermo5_recover(dev);
        say(platform, "thermo5_recover(dev)", rc);
    }
    if (rc != THERMO5_OK) {
        report->last_rc = rc;
        return TX_E_DRIVER;
    }
    rc = thermo5_get_faults(dev, &faults);
    if (rc == THERMO5_OK && faults) {
        report->faults = faults;
        return TX_E_FAULT;
    }
    report->faults = 0;
    return TX_OK;
}
