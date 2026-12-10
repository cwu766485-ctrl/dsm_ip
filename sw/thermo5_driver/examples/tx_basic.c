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

/* Stop the run on the first driver error and keep its code. */
#define DRV(call) do { int rc_ = (call); say(platform, #call, rc_); \
    if (rc_ != THERMO5_OK) { report->last_rc = rc_; return TX_E_DRIVER; } } while (0)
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

int tx_run(thermo5_dev_t *dev, const thermo5_hal_t *hal, const tx_platform_t *platform,
           const tx_plan_t *plan, tx_report_t *report)
{
    thermo5_init_opts_t opts;
    int restart = 0, status;

    report->packets_done = 0;
    report->faults = 0;
    report->fault_packet = -1;
    report->last_rc = THERMO5_OK;

    /* Section 3: bring-up. The product build has DPD_MAX_TAPS=1. */
    thermo5_default_opts(&opts);
    opts.max_taps = 1;
    opts.poll_limit = TX_POLL_LIMIT;
    opts.require_reset_image = plan->check_reset_image;
    DRV(thermo5_init(dev, hal, &opts));
    if ((status = check_faults(dev, platform, report, -1)) != TX_OK)
        return status;

    for (int p = 0; p < plan->packets; p++) {
        /* Section 4: shadow write, then a commit. While stopped the commit
         * parks and applies at the first frame after RUN. */
        DRV(thermo5_set_coeff_tap0(dev, THERMO5_C1_RE, plan->c1_start[p]));
        DRV(thermo5_commit_request(dev));
        /* Sections 5 and 8: the source must be ready before RUN. */
        PLAT(platform->source_ready(platform->ctx, p, restart));
        DRV(thermo5_start(dev));
        DRV(thermo5_commit_wait(dev));
        if (platform->committed)
            PLAT(platform->committed(platform->ctx, p, 0, plan->c1_start[p]));

        /* Section 4: a runtime update keeps RUN set (the driver carries it). */
        DRV(thermo5_set_coeff_tap0(dev, THERMO5_C1_RE, plan->c1_update[p]));
        DRV(thermo5_commit_request(dev));
        DRV(thermo5_commit_wait(dev));
        if (platform->committed)
            PLAT(platform->committed(platform->ctx, p, 1, plan->c1_update[p]));

        /* Section 5: graceful stop, then wait for idle before any restart. */
        PLAT(platform->packet_tail(platform->ctx, p));
        DRV(thermo5_stop_request(dev));
        DRV(thermo5_wait_idle(dev));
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
