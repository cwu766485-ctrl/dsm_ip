/* Thermo5 reference driver.
 *
 * The RTL does not enforce the software contracts in docs/SPEC.md
 * section 3.1. It accepts CONTROL.RUN while the core is still draining.
 * This driver enforces those contracts in software. Every API that the
 * contract forbids in the current state returns THERMO5_E_STATE without
 * issuing a bus access.
 *
 * The device has no interrupt; all waits poll STATUS through the HAL.
 */
#ifndef THERMO5_DRV_H
#define THERMO5_DRV_H
#include <stdint.h>
#include "thermo5_hal.h"
#include "thermo5_regs.h"

#ifdef __cplusplus
extern "C" {
#endif

typedef enum thermo5_rc {
    THERMO5_OK = 0,
    THERMO5_E_INVAL = -1,    /* argument outside the legal range */
    THERMO5_E_STATE = -2,    /* forbidden by the software contract */
    THERMO5_E_BUSY = -3,     /* hardware is busy; nothing was written */
    THERMO5_E_TIMEOUT = -4,  /* poll limit reached */
    THERMO5_E_BUS = -5,      /* AXI SLVERR or DECERR */
    THERMO5_E_NODEV = -6,    /* IP_ID mismatch */
    THERMO5_E_HW = -7,       /* STATUS or a fault pin reports an unexpected value */
    THERMO5_E_NOTSUP = -8,   /* the HAL does not provide an optional hook */
    THERMO5_E_LOST = -9      /* the hardware no longer matches the driver: the
                              * IP was reset, or another master wrote it */
} thermo5_rc_t;

typedef enum thermo5_state {
    THERMO5_STATE_UNINIT = 0,
    THERMO5_STATE_IDLE,      /* RUN=0, RUN_ACTIVE=0, DRAINING=0 */
    THERMO5_STATE_RUNNING,   /* RUN=1 and RUN_ACTIVE observed */
    THERMO5_STATE_DRAINING   /* RUN=0 written, idle not yet observed */
} thermo5_state_t;

typedef struct thermo5_init_opts {
    uint32_t max_taps;
    uint32_t poll_limit;
    uint32_t poll_gap;
    int require_reset_image; /* also check the documented reset values */
} thermo5_init_opts_t;

/* One configuration bundle as written to the shadow registers. */
typedef struct thermo5_config {
    uint32_t taps;
    uint32_t coeff_lo[THERMO5_COEFF_COUNT], coeff_hi[THERMO5_COEFF_COUNT];
} thermo5_config_t;

typedef struct thermo5_dev {
    const thermo5_hal_t *hal;
    thermo5_state_t state;
    uint32_t max_taps;       /* elaborated DPD_MAX_TAPS (1 in product) */
    uint32_t poll_limit;     /* STATUS polls before THERMO5_E_TIMEOUT */
    uint32_t poll_gap;       /* AXI-Lite cycles between polls */
    int commit_pending;
    uint32_t last_status;
    int last_resp;
    /* Statistics, used by tests to prove that guarded calls stay silent. */
    uint32_t bus_writes, bus_reads, rejected_calls;
    uint32_t last_polls;     /* STATUS reads used by the last polling call */
    /* Driver copies used by thermo5_recover(). shadow follows every
     * successful shadow write; committed is the bundle of the last accepted
     * commit_request (parked or applied). */
    thermo5_init_opts_t opts;
    thermo5_config_t shadow, committed;
    int have_committed;
    uint32_t recoveries;
    /* Bus-error bookkeeping used by thermo5_resync(): the bundle of the
     * last commit request and whether its COMMIT write failed. */
    thermo5_config_t requested;
    int commit_unsure;
    uint32_t resyncs;
    /* The last write that returned an error, which may have landed. */
    int fail_write;
    uint32_t fail_offset, fail_value;
    int ctl_run;             /* RUN of the last CONTROL write attempted */
} thermo5_dev_t;

void thermo5_default_opts(thermo5_init_opts_t *opts);
const char *thermo5_rc_name(int rc);
const char *thermo5_state_name(thermo5_state_t state);

/* Bind the HAL, check IP_ID and confirm the device is idle. */
int thermo5_init(thermo5_dev_t *dev, const thermo5_hal_t *hal,
                 const thermo5_init_opts_t *opts);

/* Shadow-register programming. It takes effect only after a commit. */
int thermo5_set_taps(thermo5_dev_t *dev, uint32_t active_taps);
int thermo5_set_coeff(thermo5_dev_t *dev, enum thermo5_coeff_index index,
                      const int16_t taps[4]);
int thermo5_set_coeff_tap0(thermo5_dev_t *dev, enum thermo5_coeff_index index,
                           int16_t q14);

/* Request an atomic configuration transfer. It applies at the next DPD frame
 * boundary, so a request made while idle stays parked until data runs. */
int thermo5_commit_request(thermo5_dev_t *dev);
/* Wait for DONE. Allowed only while RUNNING, because a parked commit cannot
 * complete without frames. */
int thermo5_commit_wait(thermo5_dev_t *dev);

/* Start transmission. Requires IDLE (contract: wait for drain before RUN). */
int thermo5_start(thermo5_dev_t *dev);
/* Graceful stop. Requires RUNNING (contract: RUN_ACTIVE before STOP). */
int thermo5_stop_request(thermo5_dev_t *dev);
/* Poll until RUN_ACTIVE=0 and DRAINING=0. */
int thermo5_wait_idle(thermo5_dev_t *dev);
int thermo5_stop(thermo5_dev_t *dev);

int thermo5_read_status(thermo5_dev_t *dev, uint32_t *status);
int thermo5_clear_errors(thermo5_dev_t *dev);

/* Read the SoC fault pins (THERMO5_FAULT_*) through hal->read_faults.
 * THERMO5_E_NOTSUP if the HAL has no such hook. A set bit means the RF
 * output may be muted or corrupt; only thermo5_recover() clears it. */
int thermo5_get_faults(thermo5_dev_t *dev, uint32_t *faults);

/* Recover from any state, including after a contract violation, a timeout
 * or a fault pin: common reset (hal->common_reset), thermo5_init with the
 * options of the last init, check that the fault pins are clear (when
 * hal->read_faults exists), then rewrite TAPS and all coefficient words
 * with the last committed bundle. On success the driver is IDLE with no
 * commit pending; call thermo5_commit_request() and thermo5_start() to
 * resume. Requires a previous thermo5_init call (even a failed one) and
 * hal->common_reset (THERMO5_E_NOTSUP otherwise). */
int thermo5_recover(thermo5_dev_t *dev);

/* Rebuild the driver view after THERMO5_E_BUS. An errored access may or may
 * not have reached the registers, so state, commit_pending and the shadow
 * copy can differ from the hardware. resync only reads: STATUS, CONTROL,
 * TAPS and the 12 coefficient words. It then sets state from CONTROL.RUN
 * and STATUS (waiting for RUN_ACTIVE if RUN landed), commit_pending from
 * BUSY (and an uncleared DONE while running), records a commit whose
 * COMMIT write failed but landed, and reloads the shadow copy. A failed
 * read changes nothing: call it again. THERMO5_E_HW when STATUS.ERROR is
 * set (a real contract violation, not a lost response); THERMO5_E_STATE
 * before a successful thermo5_init. */
int thermo5_resync(thermo5_dev_t *dev);

/* Check that the hardware still matches the driver view, without changing
 * anything: CONTROL.RUN and STATUS agree with the driver state, a pending
 * commit is still BUSY or DONE (and no commit is BUSY otherwise), and TAPS
 * and the 12 coefficient words equal the driver copy. THERMO5_E_LOST on a
 * difference: the IP was reset (or another master wrote it) and only
 * thermo5_recover() restores it. THERMO5_E_HW when STATUS.ERROR is set.
 * Call it after every COMMIT and after every drain (guide section 12). */
int thermo5_verify(thermo5_dev_t *dev);

#ifdef __cplusplus
}
#endif

#endif
