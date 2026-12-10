/* Scenario and hook identifiers shared by thermo5_dpi*.c and
 * verification/uvm/env/thermo5/sw/thermo5_sw_dpi.svh. Keep both in step. */
#ifndef THERMO5_DPI_SCENARIOS_H
#define THERMO5_DPI_SCENARIOS_H

enum t5_scenario {
    T5_SC_INIT = 0,
    T5_SC_PACKET = 1,
    T5_SC_PARK = 2,
    T5_SC_MISUSE = 3,
    T5_SC_FW_SEED = 4,     /* arg0: seed; enables constrained-random firmware */
    T5_SC_EXAMPLE = 5,     /* examples/tx_basic.c, two packets; see T5_EX_* */
    T5_SC_EXAMPLE_RECOVER = 6 /* tx_recover(); arg0: expected restored C1, or
                               * -1: the driver's last committed C1 */
};

/* T5_SC_EXAMPLE: arg0 = c_start0 | c_update0 << 16, arg1 = c_start1 |
 * c_update1 << 16, arg2 = flags | seed << 8 (seed: T5_EX_BUS_FAULTS). */
enum t5_example_flags {
    T5_EX_RESET_IMAGE = 1, /* tx_plan.check_reset_image */
    T5_EX_EXPECT_FAULT = 2, /* the run must stop with a fault after packet 1 */
    T5_EX_BUS_FAULTS = 4,  /* HAL bus-error, gap and slow-response injection */
    T5_EX_RESET_MIDCALL = 8 /* one common reset between two driver accesses */
};

enum t5_scenario_result {
    T5_SC_PASS = 0,
    T5_SC_FAIL_DRIVER = 1,  /* a driver call returned an unexpected code */
    T5_SC_FAIL_CHECK = 2,   /* a testbench check failed */
    T5_SC_FAIL_ARG = 3
};

enum t5_hook {
    T5_HOOK_WAIT_SOURCE_BEATS = 0,     /* arg0: accepted source beats */
    T5_HOOK_WAIT_CFG_PENDING = 1,      /* mailbox reached the core */
    T5_HOOK_WAIT_CORE_RANDOM = 2,      /* arg0..arg1 core cycles */
    T5_HOOK_CHECK_DRAINED_RESTART = 3, /* arg0: packet index */
    T5_HOOK_CHECK_COMMIT = 4,          /* arg0: config id, arg1: C1 */
    T5_HOOK_WAIT_PACKET_TAIL = 5,      /* arg0: packet index, arg1: beats left */
    T5_HOOK_CHECK_DRAINED = 6,         /* arg0: packet index, arg1: record sticky underflow */
    T5_HOOK_CHECK_QUIET = 7,           /* X-free outputs; arg0=1 also no sticky core errors */
    T5_HOOK_PREPARE_RESTART_FIFO = 8,  /* arg0: T5_FIFO_* target occupancy */
    T5_HOOK_SAMPLE_RESTART_FIFO = 9    /* sample occupancy right before raw RUN */
};

/* FIFO occupancy targets for T5_MISUSE_RAW_RESTART (arg2). */
enum t5_fifo_target { T5_FIFO_EMPTY = 0, T5_FIFO_PARTIAL = 1, T5_FIFO_FULL = 2 };

/* Misuse kinds for T5_SC_MISUSE. */
enum t5_misuse {
    T5_MISUSE_HW_REJECTS = 0,      /* A: hardware rejections, exact checks */
    T5_MISUSE_DRIVER_GUARDS = 1,   /* C: driver refuses without bus traffic */
    T5_MISUSE_RAW_RUN_TOGGLE = 2,  /* B: raw RUN 1->0 before RUN_ACTIVE */
    T5_MISUSE_RAW_RESTART = 3      /* B: raw RUN during DRAINING */
};

#endif
