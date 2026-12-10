/* Thermo5 reference driver. See thermo5_drv.h for the contract. */
#include "thermo5_drv.h"

#define T5_IDLE_MASK (THERMO5_STATUS_RUN_ACTIVE | THERMO5_STATUS_DRAINING)

static int t5_write(thermo5_dev_t *dev, uint32_t offset, uint32_t value)
{
    dev->bus_writes++;
    if (offset == THERMO5_REG_CONTROL)
        dev->ctl_run = (value & THERMO5_CONTROL_RUN) != 0;
    dev->last_resp = dev->hal->write32(dev->hal->ctx, offset, value);
    if (dev->last_resp == THERMO5_RESP_OKAY)
        return THERMO5_OK;
    dev->fail_write = 1;          /* thermo5_resync() may find it landed */
    dev->fail_offset = offset;
    dev->fail_value = value;
    return THERMO5_E_BUS;
}

static int t5_read(thermo5_dev_t *dev, uint32_t offset, uint32_t *value)
{
    dev->bus_reads++;
    dev->last_resp = dev->hal->read32(dev->hal->ctx, offset, value);
    return dev->last_resp == THERMO5_RESP_OKAY ? THERMO5_OK : THERMO5_E_BUS;
}

static int t5_reject(thermo5_dev_t *dev, int rc)
{
    dev->rejected_calls++;
    return rc;
}

static uint32_t t5_control(const thermo5_dev_t *dev)
{
    /* Every CONTROL write overwrites RUN, so carry the current RUN value. */
    return dev->state == THERMO5_STATE_RUNNING ? THERMO5_CONTROL_RUN : 0u;
}

/* Poll STATUS until (status & mask) == want. */
static int t5_poll(thermo5_dev_t *dev, uint32_t mask, uint32_t want)
{
    dev->last_polls = 0;
    for (uint32_t n = 0; n < dev->poll_limit; n++) {
        dev->last_polls++;
        int rc = t5_read(dev, THERMO5_REG_STATUS, &dev->last_status);
        if (rc != THERMO5_OK)
            return rc;
        if ((dev->last_status & mask) == want)
            return THERMO5_OK;
        if (dev->poll_gap && dev->hal->wait_cycles)
            dev->hal->wait_cycles(dev->hal->ctx, dev->poll_gap);
    }
    return THERMO5_E_TIMEOUT;
}

void thermo5_default_opts(thermo5_init_opts_t *opts)
{
    opts->max_taps = 1;
    opts->poll_limit = 20000;
    opts->poll_gap = 4;
    opts->require_reset_image = 0;
}

const char *thermo5_rc_name(int rc)
{
    switch (rc) {
    case THERMO5_OK: return "OK";
    case THERMO5_E_INVAL: return "E_INVAL";
    case THERMO5_E_STATE: return "E_STATE";
    case THERMO5_E_BUSY: return "E_BUSY";
    case THERMO5_E_TIMEOUT: return "E_TIMEOUT";
    case THERMO5_E_BUS: return "E_BUS";
    case THERMO5_E_NODEV: return "E_NODEV";
    case THERMO5_E_HW: return "E_HW";
    case THERMO5_E_NOTSUP: return "E_NOTSUP";
    case THERMO5_E_LOST: return "E_LOST";
    default: return "E_UNKNOWN";
    }
}

const char *thermo5_state_name(thermo5_state_t state)
{
    switch (state) {
    case THERMO5_STATE_UNINIT: return "UNINIT";
    case THERMO5_STATE_IDLE: return "IDLE";
    case THERMO5_STATE_RUNNING: return "RUNNING";
    case THERMO5_STATE_DRAINING: return "DRAINING";
    default: return "UNKNOWN";
    }
}

int thermo5_init(thermo5_dev_t *dev, const thermo5_hal_t *hal,
                 const thermo5_init_opts_t *opts)
{
    thermo5_init_opts_t defaults;
    uint32_t value;
    int rc;

    if (!dev || !hal || !hal->read32 || !hal->write32)
        return THERMO5_E_INVAL;
    if (!opts) {
        thermo5_default_opts(&defaults);
        opts = &defaults;
    }
    if (opts->max_taps < 1 || opts->max_taps > 4 || opts->poll_limit == 0)
        return THERMO5_E_INVAL;

    dev->hal = hal;
    dev->opts = *opts;       /* kept for thermo5_recover() */
    dev->state = THERMO5_STATE_UNINIT;
    dev->max_taps = opts->max_taps;
    dev->poll_limit = opts->poll_limit;
    dev->poll_gap = opts->poll_gap;
    dev->commit_pending = 0;
    dev->last_status = 0;
    dev->last_resp = THERMO5_RESP_OKAY;
    dev->bus_writes = dev->bus_reads = dev->rejected_calls = 0;
    dev->last_polls = 0;
    dev->have_committed = 0;
    dev->commit_unsure = 0;
    dev->fail_write = 0;
    dev->ctl_run = 0;
    dev->recoveries = 0;
    dev->resyncs = 0;

    if ((rc = t5_read(dev, THERMO5_REG_IP_ID, &value)) != THERMO5_OK)
        return rc;
    if (value != THERMO5_IP_ID_VALUE)
        return THERMO5_E_NODEV;
    if ((rc = t5_read(dev, THERMO5_REG_STATUS, &dev->last_status)) != THERMO5_OK)
        return rc;
    if (dev->last_status & (T5_IDLE_MASK | THERMO5_STATUS_BUSY))
        return THERMO5_E_HW; /* not idle: reset the device first */
    if ((rc = t5_read(dev, THERMO5_REG_CONTROL, &value)) != THERMO5_OK)
        return rc;
    if (value & THERMO5_CONTROL_RUN)
        return THERMO5_E_HW;

    /* Read the shadow bank, so the driver copy matches the hardware. */
    if ((rc = t5_read(dev, THERMO5_REG_TAPS, &dev->shadow.taps)) != THERMO5_OK)
        return rc;
    for (int i = 0; i < THERMO5_COEFF_COUNT; i++)
        if ((rc = t5_read(dev, THERMO5_COEFF_LO(i), &dev->shadow.coeff_lo[i])) != THERMO5_OK ||
            (rc = t5_read(dev, THERMO5_COEFF_HI(i), &dev->shadow.coeff_hi[i])) != THERMO5_OK)
            return rc;

    if (opts->require_reset_image) {
        if (dev->last_status != 0)
            return THERMO5_E_HW;
        if (dev->shadow.taps != 1u)
            return THERMO5_E_HW;
        for (int i = 0; i < THERMO5_COEFF_COUNT; i++)
            if (dev->shadow.coeff_lo[i] != (i == THERMO5_C1_RE ? (uint32_t)THERMO5_Q14_ONE : 0u) ||
                dev->shadow.coeff_hi[i] != 0u)
                return THERMO5_E_HW;
    }
    dev->state = THERMO5_STATE_IDLE;
    return THERMO5_OK;
}

int thermo5_set_taps(thermo5_dev_t *dev, uint32_t active_taps)
{
    if (!dev || dev->state == THERMO5_STATE_UNINIT)
        return dev ? t5_reject(dev, THERMO5_E_STATE) : THERMO5_E_INVAL;
    if (active_taps < 1 || active_taps > dev->max_taps)
        return t5_reject(dev, THERMO5_E_INVAL);
    int rc = t5_write(dev, THERMO5_REG_TAPS, active_taps);
    if (rc == THERMO5_OK)
        dev->shadow.taps = active_taps;
    return rc;
}

int thermo5_set_coeff(thermo5_dev_t *dev, enum thermo5_coeff_index index,
                      const int16_t taps[4])
{
    uint32_t lo, hi;
    int rc;

    if (!dev || dev->state == THERMO5_STATE_UNINIT)
        return dev ? t5_reject(dev, THERMO5_E_STATE) : THERMO5_E_INVAL;
    if ((unsigned)index >= THERMO5_COEFF_COUNT || !taps)
        return t5_reject(dev, THERMO5_E_INVAL);
    for (uint32_t k = dev->max_taps; k < 4; k++)
        if (taps[k] != 0)
            return t5_reject(dev, THERMO5_E_INVAL); /* tap not elaborated */
    lo = (uint32_t)(uint16_t)taps[0] | ((uint32_t)(uint16_t)taps[1] << 16);
    hi = (uint32_t)(uint16_t)taps[2] | ((uint32_t)(uint16_t)taps[3] << 16);
    /* The two halves are independent shadow words; the mailbox copies the
     * whole bank only at COMMIT, so the write order does not matter. If the
     * second write fails, the register holds a mixed value: write it again
     * before the next commit. */
    if ((rc = t5_write(dev, THERMO5_COEFF_LO(index), lo)) != THERMO5_OK)
        return rc;
    dev->shadow.coeff_lo[index] = lo;
    if ((rc = t5_write(dev, THERMO5_COEFF_HI(index), hi)) != THERMO5_OK)
        return rc;
    dev->shadow.coeff_hi[index] = hi;
    return THERMO5_OK;
}

int thermo5_set_coeff_tap0(thermo5_dev_t *dev, enum thermo5_coeff_index index,
                           int16_t q14)
{
    const int16_t taps[4] = {q14, 0, 0, 0};
    return thermo5_set_coeff(dev, index, taps);
}

int thermo5_commit_request(thermo5_dev_t *dev)
{
    uint32_t taps;
    int rc;

    if (!dev)
        return THERMO5_E_INVAL;
    /* Driver policy: no new configuration while a stop is draining. */
    if (dev->state != THERMO5_STATE_IDLE && dev->state != THERMO5_STATE_RUNNING)
        return t5_reject(dev, THERMO5_E_STATE);
    if (dev->commit_pending)
        return t5_reject(dev, THERMO5_E_BUSY);
    if ((rc = t5_read(dev, THERMO5_REG_STATUS, &dev->last_status)) != THERMO5_OK)
        return rc;
    if (dev->last_status & THERMO5_STATUS_BUSY)
        return t5_reject(dev, THERMO5_E_BUSY); /* hardware would SLVERR */
    /* A reset clears RUN: writing RUN|COMMIT now would restart the device
     * without the source protocol. */
    if (dev->state == THERMO5_STATE_RUNNING && !(dev->last_status & THERMO5_STATUS_RUN_ACTIVE))
        return THERMO5_E_LOST;
    if ((rc = t5_read(dev, THERMO5_REG_TAPS, &taps)) != THERMO5_OK)
        return rc;
    if (taps < 1 || taps > dev->max_taps)
        return t5_reject(dev, THERMO5_E_INVAL); /* hardware would SLVERR */
    if (dev->last_status & THERMO5_STATUS_DONE) {
        rc = t5_write(dev, THERMO5_REG_STATUS, THERMO5_STATUS_DONE);
        if (rc != THERMO5_OK)
            return rc;
    }
    dev->shadow.taps = taps; /* as read back: TAPS may have been written raw */
    dev->requested = dev->shadow;
    rc = t5_write(dev, THERMO5_REG_CONTROL, t5_control(dev) | THERMO5_CONTROL_COMMIT);
    if (rc != THERMO5_OK) {
        /* The request may have reached the registers: thermo5_resync()
         * decides from BUSY/DONE. A real SLVERR also sets STATUS.ERROR. */
        dev->commit_unsure = 1;
        return rc;
    }
    dev->commit_pending = 1;
    dev->commit_unsure = 0;
    dev->committed = dev->requested;
    dev->have_committed = 1;
    return THERMO5_OK;
}

int thermo5_commit_wait(thermo5_dev_t *dev)
{
    if (!dev)
        return THERMO5_E_INVAL;
    if (!dev->commit_pending)
        return t5_reject(dev, THERMO5_E_STATE);
    if (dev->state != THERMO5_STATE_RUNNING)
        return t5_reject(dev, THERMO5_E_STATE); /* would never complete */
    dev->last_polls = 0;
    for (uint32_t n = 0; n < dev->poll_limit; n++) {
        dev->last_polls++;
        int rc = t5_read(dev, THERMO5_REG_STATUS, &dev->last_status);
        if (rc != THERMO5_OK)
            return rc;
        if (dev->last_status & THERMO5_STATUS_ERROR)
            return THERMO5_E_HW;
        /* BUSY is set by the COMMIT write itself and DONE stays until it is
         * cleared here, so neither bit means the commit was reset away; a
         * reset also drops RUN_ACTIVE. Fail now instead of timing out. */
        if (!(dev->last_status & (THERMO5_STATUS_BUSY | THERMO5_STATUS_DONE)) ||
            !(dev->last_status & THERMO5_STATUS_RUN_ACTIVE))
            return THERMO5_E_LOST;
        if (!(dev->last_status & THERMO5_STATUS_BUSY) &&
            (dev->last_status & THERMO5_STATUS_DONE)) {
            dev->commit_pending = 0;
            return t5_write(dev, THERMO5_REG_STATUS, THERMO5_STATUS_DONE);
        }
        if (dev->poll_gap && dev->hal->wait_cycles)
            dev->hal->wait_cycles(dev->hal->ctx, dev->poll_gap);
    }
    return THERMO5_E_TIMEOUT;
}

int thermo5_start(thermo5_dev_t *dev)
{
    int rc;

    if (!dev)
        return THERMO5_E_INVAL;
    if (dev->state != THERMO5_STATE_IDLE)
        return t5_reject(dev, THERMO5_E_STATE); /* restart before drain */
    if ((rc = t5_read(dev, THERMO5_REG_STATUS, &dev->last_status)) != THERMO5_OK)
        return rc;
    if (dev->last_status & T5_IDLE_MASK)
        return t5_reject(dev, THERMO5_E_BUSY);
    if ((rc = t5_write(dev, THERMO5_REG_CONTROL, THERMO5_CONTROL_RUN)) != THERMO5_OK)
        return rc;
    rc = t5_poll(dev, THERMO5_STATUS_RUN_ACTIVE, THERMO5_STATUS_RUN_ACTIVE);
    if (rc == THERMO5_OK)
        dev->state = THERMO5_STATE_RUNNING;
    return rc;
}

int thermo5_stop_request(thermo5_dev_t *dev)
{
    int rc;

    if (!dev)
        return THERMO5_E_INVAL;
    if (dev->state != THERMO5_STATE_RUNNING)
        return t5_reject(dev, THERMO5_E_STATE);
    if ((rc = t5_read(dev, THERMO5_REG_STATUS, &dev->last_status)) != THERMO5_OK)
        return rc;
    if (!(dev->last_status & THERMO5_STATUS_RUN_ACTIVE))
        return THERMO5_E_LOST;   /* RUN was cleared behind the driver: reset */
    if ((rc = t5_write(dev, THERMO5_REG_CONTROL, 0u)) != THERMO5_OK)
        return rc;
    dev->state = THERMO5_STATE_DRAINING;
    return THERMO5_OK;
}

int thermo5_wait_idle(thermo5_dev_t *dev)
{
    int rc;

    if (!dev)
        return THERMO5_E_INVAL;
    if (dev->state != THERMO5_STATE_DRAINING && dev->state != THERMO5_STATE_IDLE)
        return t5_reject(dev, THERMO5_E_STATE);
    rc = t5_poll(dev, T5_IDLE_MASK, 0u);
    if (rc == THERMO5_OK)
        dev->state = THERMO5_STATE_IDLE;
    return rc;
}

int thermo5_stop(thermo5_dev_t *dev)
{
    int rc = thermo5_stop_request(dev);
    return rc == THERMO5_OK ? thermo5_wait_idle(dev) : rc;
}

int thermo5_read_status(thermo5_dev_t *dev, uint32_t *status)
{
    if (!dev || !status || !dev->hal)
        return THERMO5_E_INVAL;
    int rc = t5_read(dev, THERMO5_REG_STATUS, &dev->last_status);
    *status = dev->last_status;
    return rc;
}

int thermo5_clear_errors(thermo5_dev_t *dev)
{
    if (!dev || !dev->hal)
        return THERMO5_E_INVAL;
    return t5_write(dev, THERMO5_REG_STATUS, THERMO5_STATUS_ERROR);
}

int thermo5_get_faults(thermo5_dev_t *dev, uint32_t *faults)
{
    if (!dev || !faults || !dev->hal)
        return THERMO5_E_INVAL;
    if (!dev->hal->read_faults)
        return THERMO5_E_NOTSUP;
    *faults = 0;
    return dev->hal->read_faults(dev->hal->ctx, faults) == 0 ? THERMO5_OK : THERMO5_E_BUS;
}

int thermo5_recover(thermo5_dev_t *dev)
{
    thermo5_config_t committed;
    thermo5_init_opts_t opts;
    uint32_t faults = 0, recoveries;
    int have_committed, image_check, rc;

    if (!dev || !dev->hal)
        return THERMO5_E_INVAL;
    if (dev->opts.poll_limit == 0)
        return THERMO5_E_STATE; /* thermo5_init was never called */
    if (!dev->hal->common_reset)
        return THERMO5_E_NOTSUP;
    committed = dev->committed;
    have_committed = dev->have_committed;
    recoveries = dev->recoveries;
    opts = dev->opts;
    image_check = opts.require_reset_image;
    /* After the reset the registers hold the documented reset image. */
    opts.require_reset_image = 1;

    if (dev->hal->common_reset(dev->hal->ctx) != 0)
        return THERMO5_E_HW;
    rc = thermo5_init(dev, dev->hal, &opts);
    dev->opts.require_reset_image = image_check; /* keep the caller's choice */
    dev->recoveries = recoveries + 1;
    dev->committed = committed;
    dev->have_committed = have_committed;
    if (rc != THERMO5_OK)
        return rc;
    if (dev->hal->read_faults) {
        if (dev->hal->read_faults(dev->hal->ctx, &faults) != 0)
            return THERMO5_E_BUS;
        if (faults)
            return THERMO5_E_HW; /* the reset did not clear the fault pins */
    }
    if (!have_committed)
        return THERMO5_OK;    /* nothing committed yet: keep the reset image */
    if ((rc = t5_write(dev, THERMO5_REG_TAPS, committed.taps)) != THERMO5_OK)
        return rc;
    dev->shadow.taps = committed.taps;
    for (int i = 0; i < THERMO5_COEFF_COUNT; i++) {
        if ((rc = t5_write(dev, THERMO5_COEFF_LO(i), committed.coeff_lo[i])) != THERMO5_OK)
            return rc;
        dev->shadow.coeff_lo[i] = committed.coeff_lo[i];
        if ((rc = t5_write(dev, THERMO5_COEFF_HI(i), committed.coeff_hi[i])) != THERMO5_OK)
            return rc;
        dev->shadow.coeff_hi[i] = committed.coeff_hi[i];
    }
    return THERMO5_OK;
}

/* Read TAPS, the coefficient words, CONTROL and STATUS into locals. The run
 * and commit state come last: a reset during the call clears them, so it is
 * seen even after the words it no longer changes. */
static int t5_read_view(thermo5_dev_t *dev, uint32_t *status, uint32_t *control,
                        thermo5_config_t *shadow)
{
    int rc;
    if ((rc = t5_read(dev, THERMO5_REG_TAPS, &shadow->taps)) != THERMO5_OK)
        return rc;
    for (int i = 0; i < THERMO5_COEFF_COUNT; i++)
        if ((rc = t5_read(dev, THERMO5_COEFF_LO(i), &shadow->coeff_lo[i])) != THERMO5_OK ||
            (rc = t5_read(dev, THERMO5_COEFF_HI(i), &shadow->coeff_hi[i])) != THERMO5_OK)
            return rc;
    if ((rc = t5_read(dev, THERMO5_REG_CONTROL, control)) != THERMO5_OK ||
        (rc = t5_read(dev, THERMO5_REG_STATUS, status)) != THERMO5_OK)
        return rc;
    return THERMO5_OK;
}

/* A register differs from the driver copy only because the failed write
 * landed. */
static int t5_landed(const thermo5_dev_t *dev, uint32_t offset, uint32_t hw)
{
    const uint32_t mask = offset == THERMO5_REG_TAPS ? THERMO5_TAPS_MASK : 0xffffffffu;
    return dev->fail_write && dev->fail_offset == offset && (dev->fail_value & mask) == hw;
}

/* After an errored access, every difference between the hardware and the
 * driver view must be explained by the failed write (or by an unsure
 * COMMIT). Anything else means the IP lost its state. */
static int t5_explained(const thermo5_dev_t *dev, uint32_t status, uint32_t control,
                        const thermo5_config_t *hw)
{
    const int run = (control & THERMO5_CONTROL_RUN) != 0;
    const int busy = (status & THERMO5_STATUS_BUSY) != 0;
    const int done = (status & THERMO5_STATUS_DONE) != 0;

    if (hw->taps != dev->shadow.taps && !t5_landed(dev, THERMO5_REG_TAPS, hw->taps))
        return 0;
    for (int i = 0; i < THERMO5_COEFF_COUNT; i++)
        if ((hw->coeff_lo[i] != dev->shadow.coeff_lo[i] &&
             !t5_landed(dev, THERMO5_COEFF_LO(i), hw->coeff_lo[i])) ||
            (hw->coeff_hi[i] != dev->shadow.coeff_hi[i] &&
             !t5_landed(dev, THERMO5_COEFF_HI(i), hw->coeff_hi[i])))
            return 0;
    /* RUN must be what the driver state implies, or what the last CONTROL
     * write asked for (a start whose poll failed, a stop whose response
     * failed). A reset clears RUN while both say 1. */
    if (run != (dev->state == THERMO5_STATE_RUNNING) && run != dev->ctl_run)
        return 0;
    if (dev->commit_pending && !busy && !done)
        return 0;                 /* the pending commit vanished */
    if (!dev->commit_pending && !dev->commit_unsure &&
        (busy || (done && !(dev->fail_write && dev->fail_offset == THERMO5_REG_STATUS &&
                            (dev->fail_value & THERMO5_STATUS_DONE)))))
        return 0;                 /* a commit the driver never requested */
    return 1;
}

static int t5_same_config(const thermo5_config_t *a, const thermo5_config_t *b)
{
    if (a->taps != b->taps)
        return 0;
    for (int i = 0; i < THERMO5_COEFF_COUNT; i++)
        if (a->coeff_lo[i] != b->coeff_lo[i] || a->coeff_hi[i] != b->coeff_hi[i])
            return 0;
    return 1;
}

int thermo5_resync(thermo5_dev_t *dev)
{
    thermo5_config_t shadow;
    uint32_t status, control;
    int rc;

    if (!dev || !dev->hal)
        return THERMO5_E_INVAL;
    if (dev->state == THERMO5_STATE_UNINIT)
        return t5_reject(dev, THERMO5_E_STATE); /* retry thermo5_init instead */
    /* Read everything first: a failed read changes nothing, so the call can
     * simply be repeated. */
    if ((rc = t5_read_view(dev, &status, &control, &shadow)) != THERMO5_OK)
        return rc;
    dev->last_status = status;
    if (!t5_explained(dev, status, control, &shadow))
        return THERMO5_E_LOST;   /* a reset, not a lost response */
    if (control & THERMO5_CONTROL_RUN) {
        /* RUN reached the registers; wait for RUN_ACTIVE as start() does. */
        if (!(status & THERMO5_STATUS_RUN_ACTIVE)) {
            if ((rc = t5_poll(dev, THERMO5_STATUS_RUN_ACTIVE,
                              THERMO5_STATUS_RUN_ACTIVE)) != THERMO5_OK)
                return rc;
            status = dev->last_status;
        }
        dev->state = THERMO5_STATE_RUNNING;
    } else if (status & T5_IDLE_MASK) {
        dev->state = THERMO5_STATE_DRAINING;
    } else {
        dev->state = THERMO5_STATE_IDLE;
    }
    /* commit_request() clears DONE before COMMIT, so BUSY or DONE after an
     * unsure request means it landed. */
    if (dev->commit_unsure && (status & (THERMO5_STATUS_BUSY | THERMO5_STATUS_DONE))) {
        dev->committed = dev->requested;
        dev->have_committed = 1;
    }
    dev->commit_unsure = 0;
    dev->fail_write = 0;
    /* A DONE that is not yet cleared still needs commit_wait() while
     * running; while stopped, commit_request() clears it. */
    dev->commit_pending = (status & THERMO5_STATUS_BUSY) ||
        ((status & THERMO5_STATUS_DONE) && dev->state == THERMO5_STATE_RUNNING);
    dev->shadow = shadow;
    dev->last_status = status;
    dev->resyncs++;
    return (status & THERMO5_STATUS_ERROR) ? THERMO5_E_HW : THERMO5_OK;
}

int thermo5_verify(thermo5_dev_t *dev)
{
    thermo5_config_t shadow;
    uint32_t status, control;
    int rc, same;

    if (!dev || !dev->hal)
        return THERMO5_E_INVAL;
    if (dev->state == THERMO5_STATE_UNINIT)
        return t5_reject(dev, THERMO5_E_STATE);
    if ((rc = t5_read_view(dev, &status, &control, &shadow)) != THERMO5_OK)
        return rc;
    dev->last_status = status;
    switch (dev->state) {
    case THERMO5_STATE_RUNNING:
        same = (control & THERMO5_CONTROL_RUN) && (status & THERMO5_STATUS_RUN_ACTIVE);
        break;
    case THERMO5_STATE_DRAINING:
        same = !(control & THERMO5_CONTROL_RUN);
        break;
    case THERMO5_STATE_IDLE:
    case THERMO5_STATE_UNINIT:
    default:
        same = !(control & THERMO5_CONTROL_RUN) && !(status & T5_IDLE_MASK);
        break;
    }
    if (dev->commit_pending)
        same = same && (status & (THERMO5_STATUS_BUSY | THERMO5_STATUS_DONE));
    else
        same = same && !(status & THERMO5_STATUS_BUSY);
    same = same && t5_same_config(&shadow, &dev->shadow);
    if (!same)
        return THERMO5_E_LOST;
    return (status & THERMO5_STATUS_ERROR) ? THERMO5_E_HW : THERMO5_OK;
}
