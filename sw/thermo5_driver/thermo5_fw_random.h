/* Constrained-random firmware for the Thermo5 driver (V1.9 step 3).
 *
 * t5_fw_noise() issues a seeded random sequence of driver API calls at a
 * point of the legal lifecycle. An independent reference model, kept here
 * and not derived from the driver, predicts for every call:
 *   - the return code,
 *   - the number of bus writes and reads the call issues,
 *   - whether the call counts as a rejected call,
 *   - the resulting driver state,
 *   - the STATUS value and the shadow-register readback values.
 *
 * The random calls are constrained so that they never change the data the
 * oracle expects: random coefficient writes go to the shadow bank only while
 * no commit is pending, and t5_fw_restore() puts the legal values back before
 * the next commit_request (the mailbox snapshots the shadow bank at COMMIT). Calls that touch the bus are
 * only chosen while the device is idle or draining, so the data path timing
 * stays within the legal lifecycle; in RUNNING only calls that the driver
 * must reject without bus traffic are chosen. */
#ifndef THERMO5_FW_RANDOM_H
#define THERMO5_FW_RANDOM_H
#include <stdint.h>
#include "thermo5_drv.h"

enum t5_fw_op {
    T5_FW_SET_TAPS_LEGAL = 0,  /* set_taps(1) */
    T5_FW_SET_TAPS_BAD,        /* set_taps(0 or >max_taps) */
    T5_FW_COEFF_BAD_INDEX,     /* set_coeff(index >= 6) */
    T5_FW_COEFF_BAD_TAP,       /* set_coeff with a non-elaborated tap */
    T5_FW_COEFF_NULL,          /* set_coeff(taps == NULL) */
    T5_FW_COEFF_RANDOM,        /* shadow write of a random tap0 value */
    T5_FW_READBACK,            /* raw shadow readback against the model */
    T5_FW_COMMIT_REQUEST,      /* only where it must be refused */
    T5_FW_COMMIT_WAIT,         /* only where it must be refused */
    T5_FW_START,               /* only where it must be refused */
    T5_FW_STOP_REQUEST,        /* only where it must be refused */
    T5_FW_WAIT_IDLE,           /* refused while RUNNING, a no-op poll in IDLE */
    T5_FW_READ_STATUS,
    T5_FW_CLEAR_ERRORS,
    T5_FW_OP_COUNT
};

enum t5_fw_phase {
    T5_FW_PH_IDLE = 0,         /* IDLE, no commit pending */
    T5_FW_PH_IDLE_PENDING,     /* IDLE, a parked commit pending */
    T5_FW_PH_RUNNING,          /* RUNNING, no commit pending */
    T5_FW_PH_DRAINING,         /* stop requested, idle not yet observed */
    T5_FW_PH_COUNT
};

/* Legal lifecycle events the scenario performs; they move the model. */
enum t5_fw_event {
    T5_FW_EV_SET_C1 = 0,       /* arg: the legal C1_RE tap0 value */
    T5_FW_EV_COMMIT_REQUEST,
    T5_FW_EV_COMMIT_DONE,
    T5_FW_EV_START,
    T5_FW_EV_STOP_REQUEST,
    T5_FW_EV_IDLE
};

typedef void (*t5_fw_op_cb)(void *ctx, int op, int phase, int rc);

typedef struct t5_fw_model {
    uint32_t rng;
    thermo5_state_t state;
    int pending;
    uint32_t max_taps, taps;
    uint32_t shadow_lo[THERMO5_COEFF_COUNT], shadow_hi[THERMO5_COEFF_COUNT];
    uint32_t legal_lo[THERMO5_COEFF_COUNT];
    unsigned dirty;            /* shadow words that differ from legal */
    uint32_t ops, hits[T5_FW_OP_COUNT][T5_FW_PH_COUNT];
    t5_fw_op_cb cb;
    void *cb_ctx;
    char error[200];
} t5_fw_model_t;

/* Start from the documented reset image of a freshly initialized device. */
void t5_fw_init(t5_fw_model_t *m, uint32_t seed, uint32_t max_taps);
void t5_fw_event(t5_fw_model_t *m, enum t5_fw_event ev, int32_t arg);
/* Issue 0..max_ops random calls. Return 0, or -1 with m->error set. */
int t5_fw_noise(t5_fw_model_t *m, thermo5_dev_t *dev, int max_ops);
/* Write back every dirty shadow word through the driver. */
int t5_fw_restore(t5_fw_model_t *m, thermo5_dev_t *dev);
uint32_t t5_fw_rand(t5_fw_model_t *m, uint32_t n);
const char *t5_fw_op_name(int op);
/* The constraint: 1 if the call may be chosen in the phase. */
int t5_fw_allowed(int op, int ph, uint32_t max_taps);

#endif
