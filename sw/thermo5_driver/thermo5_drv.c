/* Thermo5 reference driver. See thermo5_drv.h for the contract. */
#include "thermo5_drv.h"

#define T5_IDLE_MASK (THERMO5_STATUS_RUN_ACTIVE | THERMO5_STATUS_DRAINING)

static int t5_write(thermo5_dev_t *dev, uint32_t offset, uint32_t value)
{
    dev->bus_writes++;
    dev->last_resp = dev->hal->write32(dev->hal->ctx, offset, value);
    return dev->last_resp == THERMO5_RESP_OKAY ? THERMO5_OK : THERMO5_E_BUS;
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
    dev->state = THERMO5_STATE_UNINIT;
    dev->max_taps = opts->max_taps;
    dev->poll_limit = opts->poll_limit;
    dev->poll_gap = opts->poll_gap;
    dev->commit_pending = 0;
    dev->last_status = 0;
    dev->last_resp = THERMO5_RESP_OKAY;
    dev->bus_writes = dev->bus_reads = dev->rejected_calls = 0;
    dev->last_polls = 0;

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

    if (opts->require_reset_image) {
        if (dev->last_status != 0)
            return THERMO5_E_HW;
        if ((rc = t5_read(dev, THERMO5_REG_TAPS, &value)) != THERMO5_OK)
            return rc;
        if (value != 1u)
            return THERMO5_E_HW;
        for (int i = 0; i < THERMO5_COEFF_COUNT; i++) {
            uint32_t lo, hi;
            if ((rc = t5_read(dev, THERMO5_COEFF_LO(i), &lo)) != THERMO5_OK ||
                (rc = t5_read(dev, THERMO5_COEFF_HI(i), &hi)) != THERMO5_OK)
                return rc;
            if (lo != (i == THERMO5_C1_RE ? (uint32_t)THERMO5_Q14_ONE : 0u) || hi != 0u)
                return THERMO5_E_HW;
        }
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
    return t5_write(dev, THERMO5_REG_TAPS, active_taps);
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
    if ((rc = t5_write(dev, THERMO5_COEFF_LO(index), lo)) != THERMO5_OK)
        return rc;
    return t5_write(dev, THERMO5_COEFF_HI(index), hi);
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
    if ((rc = t5_read(dev, THERMO5_REG_TAPS, &taps)) != THERMO5_OK)
        return rc;
    if (taps < 1 || taps > dev->max_taps)
        return t5_reject(dev, THERMO5_E_INVAL); /* hardware would SLVERR */
    if (dev->last_status & THERMO5_STATUS_DONE) {
        rc = t5_write(dev, THERMO5_REG_STATUS, THERMO5_STATUS_DONE);
        if (rc != THERMO5_OK)
            return rc;
    }
    rc = t5_write(dev, THERMO5_REG_CONTROL, t5_control(dev) | THERMO5_CONTROL_COMMIT);
    if (rc != THERMO5_OK)
        return rc; /* STATUS.ERROR stays set for thermo5_clear_errors() */
    dev->commit_pending = 1;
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
        return THERMO5_E_HW;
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
