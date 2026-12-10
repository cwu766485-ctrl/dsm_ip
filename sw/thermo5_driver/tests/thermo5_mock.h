/* Register-level mock of the Thermo5 AXI-Lite CSR block, shared by the host
 * unit test and the host build of the example application. It follows
 * rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv at the register level:
 * CONTROL writes overwrite RUN, COMMIT returns SLVERR while BUSY or with an
 * illegal TAPS value and then sets ERROR, IP_ID and unmapped writes return
 * DECERR, DONE/ERROR are W1C, the mailbox snapshots the shadow bank at
 * COMMIT. Time advances by one tick per bus access plus the HAL wait cycles.
 * It is not a cycle-accurate model. */
#ifndef THERMO5_MOCK_H
#define THERMO5_MOCK_H
#include "thermo5_hal.h"

typedef struct mock {
    uint32_t taps, coeff[12], id;
    int run, active, draining, busy, done, error;
    int act_delay, drain_ticks, commit_ticks;
    int act_count, drain_count, commit_count;
    int stuck_draining, never_active, inject_write_resp;
    unsigned fault_at, accesses;  /* access number fault_at (1-based) fails */
    int fault_landed;             /* 0: access lost (DECERR); 1: done, then SLVERR */
    /* Random faults: each access fails with probability 1/fault_rate (0 =
     * off), lost or landed at random, from the LCG state fault_seed. */
    unsigned fault_rate, faults_injected;
    uint32_t fault_seed;
    /* Mid-call reset: the IP is reset just before access number reset_at
     * (registers, run state, active bank, fault pins; knobs and counters
     * stay). reset_during=1: that access is lost in the reset (DECERR). */
    unsigned reset_at, resets_injected;
    int reset_during;
    /* C1 (tap 0) of every bundle a commit applied, in order. */
    uint32_t applied_c1[16];
    unsigned applied_count;
    uint32_t mailbox[13], applied[13];
    unsigned writes, reads;
    /* SoC fault pins (THERMO5_FAULT_*): sticky until mock_common_reset(). */
    uint32_t fault_pins;
    unsigned common_resets;
    int reset_fails, faults_stuck, faults_read_fails;
} mock_t;

void mock_reset(mock_t *m);
void mock_tick(mock_t *m);
uint32_t mock_status(const mock_t *m);
int mock_write(void *ctx, uint32_t a, uint32_t v);
int mock_read(void *ctx, uint32_t a, uint32_t *v);
void mock_wait(void *ctx, uint32_t cycles);
/* Optional HAL hooks. mock_common_reset() keeps the test knobs (fault_at
 * counts accesses after the reset, faults_stuck keeps the fault pins).
 * Optional HAL hooks: fault pins and the common reset. */
int mock_read_faults(void *ctx, uint32_t *faults);
int mock_common_reset(void *ctx);
/* A HAL bound to the given mock, with every hook. */
thermo5_hal_t mock_hal(mock_t *m);

#endif
