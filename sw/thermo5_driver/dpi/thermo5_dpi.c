/* DPI-C glue: binds the Thermo5 driver HAL to SystemVerilog tasks that drive
 * the real UVM AXI-Lite agent, and implements the firmware-side scenarios.
 *
 * Testbench hooks (t5_sv_tb_hook) only synchronize with stimulus and run
 * scoreboard-side checks. They are not part of the driver or the HAL. */
#include <stdio.h>
#include "svdpi.h"
#include "thermo5_drv.h"
#include "thermo5_dpi_scenarios.h"
#include "thermo5_fw_random.h"

/* SystemVerilog exports. Exported tasks return the DPI disable status. */
extern int t5_sv_write32(int offset, int value, int *resp);
extern int t5_sv_read32(int offset, int *value, int *resp);
extern int t5_sv_wait_cycles(int cycles);
extern int t5_sv_tb_hook(int kind, int arg0, int arg1, int *status);
extern void t5_sv_log(const char *message);
extern void t5_sv_fw_op(int op, int phase, int rc);
extern int t5_sv_time_ns(void);
extern void t5_sv_perf(int packet, int start_ns, int start_polls, int parked_ns,
                       int parked_polls, int runtime_ns, int runtime_polls,
                       int drain_ns, int drain_polls);
/* DPI-C import called by thermo5_sw_dpi.svh. */
int t5_sw_run(int scenario, int arg0, int arg1, int arg2, int *result);

static int hal_write32(void *ctx, uint32_t offset, uint32_t value)
{
    int resp = THERMO5_RESP_DECERR;
    (void)ctx;
    t5_sv_write32((int)offset, (int)value, &resp);
    return resp;
}

static int hal_read32(void *ctx, uint32_t offset, uint32_t *value)
{
    int resp = THERMO5_RESP_DECERR, data = 0;
    (void)ctx;
    t5_sv_read32((int)offset, &data, &resp);
    *value = (uint32_t)data;
    return resp;
}

static void hal_wait_cycles(void *ctx, uint32_t cycles)
{
    (void)ctx;
    t5_sv_wait_cycles((int)cycles);
}

static const thermo5_hal_t dpi_hal = {0, hal_write32, hal_read32, hal_wait_cycles};
static thermo5_dev_t dev;
static t5_fw_model_t fw;
static int fw_enabled;

static void log_msg(const char *step, int rc)
{
    char text[200];
    snprintf(text, sizeof text, "%s -> %s (state=%s status=0x%02x writes=%u reads=%u rejected=%u)",
             step, thermo5_rc_name(rc), thermo5_state_name(dev.state),
             (unsigned)dev.last_status, (unsigned)dev.bus_writes,
             (unsigned)dev.bus_reads, (unsigned)dev.rejected_calls);
    t5_sv_log(text);
}

/* Run one driver call; on failure, log it and return a scenario error. */
#define STEP(call, want) do { int rc_ = (call); log_msg(#call, rc_); \
    if (rc_ != (want)) return T5_SC_FAIL_DRIVER; } while (0)

static int hook(int kind, int arg0, int arg1)
{
    int status = 1;
    t5_sv_tb_hook(kind, arg0, arg1, &status);
    return status;
}
#define HOOK(kind, a0, a1) do { if (hook((kind), (a0), (a1)) != 0) \
    return T5_SC_FAIL_CHECK; } while (0)

static int scenario_init(void)
{
    thermo5_init_opts_t opts;
    thermo5_default_opts(&opts);
    opts.max_taps = 1;
    opts.require_reset_image = 1;
    fw_enabled = 0;            /* a new epoch starts without random firmware */
    STEP(thermo5_init(&dev, &dpi_hal, &opts), THERMO5_OK);
    return T5_SC_PASS;
}

/* ---------------------------------------------------------------------
 * Constrained-random firmware (V1.9 step 3). When enabled, random driver
 * calls are inserted at five points of every legal packet; the reference
 * model in thermo5_fw_random.c predicts each result. The legal flow and
 * all scoreboards are unchanged, so the data must stay bit-true.
 * --------------------------------------------------------------------- */
static void fw_cb(void *ctx, int op, int phase, int rc)
{
    char text[120];
    (void)ctx;
    snprintf(text, sizeof text, "random firmware: %s phase=%d -> %s",
             t5_fw_op_name(op), phase, thermo5_rc_name(rc));
    t5_sv_log(text);
    t5_sv_fw_op(op, phase, rc);
}

static int scenario_fw_seed(int seed)
{
    if (dev.state != THERMO5_STATE_IDLE || dev.commit_pending)
        return T5_SC_FAIL_ARG; /* the model starts from a fresh init */
    t5_fw_init(&fw, (uint32_t)seed, dev.max_taps);
    fw.cb = fw_cb;
    fw_enabled = 1;
    return T5_SC_PASS;
}

#define FW_NOISE(max) do { if (fw_enabled && t5_fw_noise(&fw, &dev, (max))) { \
    t5_sv_log(fw.error); return T5_SC_FAIL_DRIVER; } } while (0)
#define FW_EVENT(ev, arg) do { if (fw_enabled) t5_fw_event(&fw, (ev), (arg)); } while (0)

/* One drained packet: a parked commit applied at the first frame, a runtime
 * commit applied at the second frame, then a graceful stop. */
static int scenario_packet(int index_flags, int c_parked, int c_runtime)
{
    /* Bit 8: the device is in the stopped (ingress closed) state, so even
     * packet 0 starts with the drained-restart flow. Bit 9: record, rather
     * than fail on, a sticky core_underflow (no-reset characterization). */
    const int index = index_flags & 0xff, restart = (index_flags >> 8) & 1;
    const int record_sticky = (index_flags >> 9) & 1;
    FW_NOISE(8);                                   /* IDLE */
    if (fw_enabled && t5_fw_restore(&fw, &dev)) {
        t5_sv_log(fw.error);
        return T5_SC_FAIL_DRIVER;
    }
    STEP(thermo5_set_coeff_tap0(&dev, THERMO5_C1_RE, (int16_t)c_parked), THERMO5_OK);
    FW_EVENT(T5_FW_EV_SET_C1, c_parked);
    STEP(thermo5_commit_request(&dev), THERMO5_OK);
    FW_EVENT(T5_FW_EV_COMMIT_REQUEST, 0);
    HOOK(T5_HOOK_WAIT_CFG_PENDING, 0, 0);
    if (index == 0 && !restart)
        HOOK(T5_HOOK_WAIT_SOURCE_BEATS, 8, 0);
    else
        HOOK(T5_HOOK_CHECK_DRAINED_RESTART, index, 0);
    FW_NOISE(8);                                   /* IDLE, commit parked */
    /* Performance (V1.9 step 5): time and STATUS polls of each wait. */
    int t0 = t5_sv_time_ns(), start_ns, start_polls, parked_ns, parked_polls;
    int runtime_ns, runtime_polls, drain_ns, drain_polls;
    STEP(thermo5_start(&dev), THERMO5_OK);
    start_ns = t5_sv_time_ns() - t0;
    start_polls = (int)dev.last_polls;
    FW_EVENT(T5_FW_EV_START, 0);
    t0 = t5_sv_time_ns();
    STEP(thermo5_commit_wait(&dev), THERMO5_OK);
    parked_ns = t5_sv_time_ns() - t0;
    parked_polls = (int)dev.last_polls;
    FW_EVENT(T5_FW_EV_COMMIT_DONE, 0);
    HOOK(T5_HOOK_CHECK_COMMIT, 2 * index + 1, c_parked);
    FW_NOISE(8);                                   /* RUNNING: no bus traffic */
    HOOK(T5_HOOK_WAIT_CORE_RANDOM, 0, 5);
    STEP(thermo5_set_coeff_tap0(&dev, THERMO5_C1_RE, (int16_t)c_runtime), THERMO5_OK);
    FW_EVENT(T5_FW_EV_SET_C1, c_runtime);
    t0 = t5_sv_time_ns();
    STEP(thermo5_commit_request(&dev), THERMO5_OK);
    FW_EVENT(T5_FW_EV_COMMIT_REQUEST, 0);
    STEP(thermo5_commit_wait(&dev), THERMO5_OK);
    runtime_ns = t5_sv_time_ns() - t0;
    runtime_polls = (int)dev.last_polls;
    FW_EVENT(T5_FW_EV_COMMIT_DONE, 0);
    HOOK(T5_HOOK_CHECK_COMMIT, 2 * index + 2, c_runtime);
    FW_NOISE(8);                                   /* RUNNING: no bus traffic */
    HOOK(T5_HOOK_WAIT_PACKET_TAIL, index, 24);
    t0 = t5_sv_time_ns();
    STEP(thermo5_stop_request(&dev), THERMO5_OK);
    FW_EVENT(T5_FW_EV_STOP_REQUEST, 0);
    FW_NOISE(4);                                   /* DRAINING */
    STEP(thermo5_wait_idle(&dev), THERMO5_OK);
    drain_ns = t5_sv_time_ns() - t0;
    drain_polls = (int)dev.last_polls;
    FW_EVENT(T5_FW_EV_IDLE, 0);
    HOOK(T5_HOOK_CHECK_DRAINED, index, record_sticky);
    t5_sv_perf(index, start_ns, start_polls, parked_ns, parked_polls,
               runtime_ns, runtime_polls, drain_ns, drain_polls);
    return T5_SC_PASS;
}

/* Park a commit that cannot apply, so that the testbench resets during it. */
static int scenario_park(int c1)
{
    STEP(thermo5_set_coeff_tap0(&dev, THERMO5_C1_RE, (int16_t)c1), THERMO5_OK);
    STEP(thermo5_commit_request(&dev), THERMO5_OK);
    return T5_SC_PASS;
}

/* ---------------------------------------------------------------------
 * Software-misuse scenarios (V1.9 Phase 3)
 * A  T5_MISUSE_HW_REJECTS:     raw accesses the hardware must reject.
 * C  T5_MISUSE_DRIVER_GUARDS:  contract violations attempted through the
 *                              driver API; no bus write may be issued.
 * B  T5_MISUSE_RAW_RUN_TOGGLE: raw RUN 1 then 0 before RUN_ACTIVE.
 * B  T5_MISUSE_RAW_RESTART:    raw RUN while DRAINING (driver bypassed).
 * B-class behavior is not defined by the SPEC. The scenarios record what
 * the hardware does (t5_sv_outcome); the testbench then requires X-free
 * outputs, recovery and a bit-true legal replay.
 * --------------------------------------------------------------------- */
extern void t5_sv_outcome(int kind, int self_idle, int polls, int status_seen);

#define EXPECT(cond) do { if (!(cond)) { char t_[400]; snprintf(t_, sizeof t_, \
    "misuse check failed at line %d: %s (status=0x%02x)", __LINE__, #cond, \
    (unsigned)dev.last_status); t5_sv_log(t_); return T5_SC_FAIL_CHECK; } } while (0)

static uint32_t raw_read(uint32_t offset, int *resp)
{
    uint32_t value = 0;
    *resp = hal_read32(0, offset, &value);
    return value;
}

static uint32_t status_now(void)
{
    int resp;
    dev.last_status = raw_read(THERMO5_REG_STATUS, &resp);
    return resp == THERMO5_RESP_OKAY ? dev.last_status : 0xffffffffu;
}

static int misuse_hw_rejects(void)
{
    int resp;
    uint32_t w, s;
    const uint32_t bad_taps[] = {0u, 2u, 7u};

    EXPECT(hal_write32(0, THERMO5_REG_IP_ID, 0) == THERMO5_RESP_DECERR);
    EXPECT(raw_read(THERMO5_REG_IP_ID, &resp) == THERMO5_IP_ID_VALUE && resp == 0);
    EXPECT(hal_write32(0, 0x40, 0x1) == THERMO5_RESP_DECERR);
    raw_read(0x40, &resp);
    EXPECT(resp == THERMO5_RESP_DECERR);
    EXPECT(status_now() == 0);

    for (unsigned i = 0; i < sizeof bad_taps / sizeof bad_taps[0]; i++) {
        EXPECT(hal_write32(0, THERMO5_REG_TAPS, bad_taps[i]) == THERMO5_RESP_OKAY);
        EXPECT(raw_read(THERMO5_REG_TAPS, &resp) == bad_taps[i]);
        /* The driver refuses before the write that hardware would reject. */
        w = dev.bus_writes;
        STEP(thermo5_commit_request(&dev), THERMO5_E_INVAL);
        EXPECT(dev.bus_writes == w);
        /* Raw COMMIT: SLVERR, sticky ERROR, no BUSY, RUN unchanged. */
        EXPECT(hal_write32(0, THERMO5_REG_CONTROL, THERMO5_CONTROL_COMMIT) == THERMO5_RESP_SLVERR);
        s = status_now();
        EXPECT((s & 0x7u) == THERMO5_STATUS_ERROR);
        EXPECT(raw_read(THERMO5_REG_CONTROL, &resp) == 0);
        STEP(thermo5_clear_errors(&dev), THERMO5_OK);
        EXPECT(status_now() == 0);
    }
    EXPECT(hal_write32(0, THERMO5_REG_TAPS, 1) == THERMO5_RESP_OKAY);

    /* COMMIT while BUSY: SLVERR and ERROR, the parked commit stays BUSY. */
    STEP(thermo5_commit_request(&dev), THERMO5_OK);
    EXPECT(status_now() & THERMO5_STATUS_BUSY);
    EXPECT(hal_write32(0, THERMO5_REG_CONTROL, THERMO5_CONTROL_COMMIT) == THERMO5_RESP_SLVERR);
    s = status_now();
    EXPECT((s & 0x7u) == (THERMO5_STATUS_BUSY | THERMO5_STATUS_ERROR));
    w = dev.bus_writes;
    STEP(thermo5_commit_request(&dev), THERMO5_E_BUSY);
    EXPECT(dev.bus_writes == w);
    STEP(thermo5_clear_errors(&dev), THERMO5_OK);
    /* Writes to read-only STATUS bits are ignored. */
    EXPECT(hal_write32(0, THERMO5_REG_STATUS, 0x19u) == THERMO5_RESP_OKAY);
    EXPECT(status_now() == THERMO5_STATUS_BUSY);
    HOOK(T5_HOOK_CHECK_QUIET, 1, 0);
    t5_sv_outcome(T5_MISUSE_HW_REJECTS, 0, 0, (int)s);
    return T5_SC_PASS; /* leaves a parked commit; the testbench resets */
}

/* A legal packet with every forbidden call attempted at the point where the
 * contract forbids it. None of them may reach the bus. */
static int misuse_driver_guards(int index, int c_parked, int c_runtime)
{
    uint32_t w = dev.bus_writes, r = dev.rejected_calls;
    const int16_t tap1[4] = {0x4000, 0x0100, 0, 0};

    STEP(thermo5_stop_request(&dev), THERMO5_E_STATE);          /* STOP before RUN */
    STEP(thermo5_set_taps(&dev, 2), THERMO5_E_INVAL);           /* above DPD_MAX_TAPS */
    STEP(thermo5_set_coeff(&dev, THERMO5_C1_RE, tap1), THERMO5_E_INVAL);
    STEP(thermo5_commit_wait(&dev), THERMO5_E_STATE);           /* nothing pending */
    EXPECT(dev.bus_writes == w && dev.rejected_calls == r + 4);

    STEP(thermo5_set_coeff_tap0(&dev, THERMO5_C1_RE, (int16_t)c_parked), THERMO5_OK);
    STEP(thermo5_commit_request(&dev), THERMO5_OK);
    w = dev.bus_writes;
    STEP(thermo5_commit_wait(&dev), THERMO5_E_STATE);           /* parked while idle */
    STEP(thermo5_commit_request(&dev), THERMO5_E_BUSY);         /* second commit */
    EXPECT(dev.bus_writes == w);
    HOOK(T5_HOOK_WAIT_CFG_PENDING, 0, 0);
    HOOK(T5_HOOK_WAIT_SOURCE_BEATS, 8, 0);
    STEP(thermo5_start(&dev), THERMO5_OK);
    w = dev.bus_writes;
    STEP(thermo5_start(&dev), THERMO5_E_STATE);                 /* double RUN */
    EXPECT(dev.bus_writes == w);
    STEP(thermo5_commit_wait(&dev), THERMO5_OK);
    HOOK(T5_HOOK_CHECK_COMMIT, 2 * index + 1, c_parked);
    HOOK(T5_HOOK_WAIT_CORE_RANDOM, 0, 5);
    STEP(thermo5_set_coeff_tap0(&dev, THERMO5_C1_RE, (int16_t)c_runtime), THERMO5_OK);
    STEP(thermo5_commit_request(&dev), THERMO5_OK);
    STEP(thermo5_commit_wait(&dev), THERMO5_OK);
    HOOK(T5_HOOK_CHECK_COMMIT, 2 * index + 2, c_runtime);
    HOOK(T5_HOOK_WAIT_PACKET_TAIL, index, 24);
    STEP(thermo5_stop_request(&dev), THERMO5_OK);
    /* Contract: no RUN until idle; driver policy: no commit while draining. */
    w = dev.bus_writes;
    r = dev.rejected_calls;
    STEP(thermo5_start(&dev), THERMO5_E_STATE);
    STEP(thermo5_commit_request(&dev), THERMO5_E_STATE);
    STEP(thermo5_stop_request(&dev), THERMO5_E_STATE);
    EXPECT(dev.bus_writes == w && dev.rejected_calls == r + 3);
    STEP(thermo5_wait_idle(&dev), THERMO5_OK);
    HOOK(T5_HOOK_CHECK_DRAINED, index, 0);
    t5_sv_outcome(T5_MISUSE_DRIVER_GUARDS, 1, 0, (int)dev.rejected_calls);
    return T5_SC_PASS;
}

/* Poll STATUS until idle or the limit; return polls used, OR of statuses. */
static int poll_idle(int limit, uint32_t *seen)
{
    for (int n = 1; n <= limit; n++) {
        uint32_t s = status_now();
        *seen |= s;
        if (!(s & (THERMO5_STATUS_RUN_ACTIVE | THERMO5_STATUS_DRAINING)))
            return n;
        hal_wait_cycles(0, 4);
    }
    return 0;
}

static int misuse_raw_run_toggle(void)
{
    uint32_t seen = 0;
    int polls;

    /* No source data. RUN=1 then RUN=0 back to back, before any STATUS read
     * could observe RUN_ACTIVE: the SPEC requires RUN_ACTIVE before STOP. */
    EXPECT(hal_write32(0, THERMO5_REG_CONTROL, THERMO5_CONTROL_RUN) == THERMO5_RESP_OKAY);
    EXPECT(hal_write32(0, THERMO5_REG_CONTROL, 0) == THERMO5_RESP_OKAY);
    polls = poll_idle(2000, &seen);
    HOOK(T5_HOOK_CHECK_QUIET, 1, 0);
    EXPECT(!(seen & (THERMO5_STATUS_ERROR | THERMO5_STATUS_BUSY)));
    t5_sv_outcome(T5_MISUSE_RAW_RUN_TOGGLE, polls != 0, polls, (int)seen);
    return T5_SC_PASS;
}

static int misuse_raw_restart(int c_parked, int fifo_target)
{
    uint32_t seen = 0, w, s;
    int polls;

    /* Legal prefix: the parked first-frame commit the oracle expects, so the
     * internal DPD stream of the accepted beats stays bit-true. PA is held
     * by the testbench, except while it drains the FIFO for the empty case. */
    STEP(thermo5_set_coeff_tap0(&dev, THERMO5_C1_RE, (int16_t)c_parked), THERMO5_OK);
    STEP(thermo5_commit_request(&dev), THERMO5_OK);
    HOOK(T5_HOOK_WAIT_CFG_PENDING, 0, 0);
    HOOK(T5_HOOK_WAIT_SOURCE_BEATS, 4, 0);
    STEP(thermo5_start(&dev), THERMO5_OK);
    HOOK(T5_HOOK_WAIT_SOURCE_BEATS, 8, 0);
    STEP(thermo5_stop_request(&dev), THERMO5_OK);
    s = status_now();
    EXPECT((s & (THERMO5_STATUS_RUN_ACTIVE | THERMO5_STATUS_DRAINING)) ==
           (THERMO5_STATUS_RUN_ACTIVE | THERMO5_STATUS_DRAINING));
    w = dev.bus_writes;
    STEP(thermo5_start(&dev), THERMO5_E_STATE);                 /* driver refuses */
    EXPECT(dev.bus_writes == w);
    /* Bring the ingress FIFO to the requested occupancy while DRAINING. */
    HOOK(T5_HOOK_PREPARE_RESTART_FIFO, fifo_target, 0);
    s = status_now();
    EXPECT(s & THERMO5_STATUS_DRAINING);
    /* Bypass the driver: RUN during DRAINING. The RTL accepts it. */
    HOOK(T5_HOOK_SAMPLE_RESTART_FIFO, fifo_target, 0);
    EXPECT(hal_write32(0, THERMO5_REG_CONTROL, THERMO5_CONTROL_RUN) == THERMO5_RESP_OKAY);
    hal_wait_cycles(0, 16);
    s = status_now();
    seen |= s;
    HOOK(T5_HOOK_CHECK_QUIET, 0, 0); /* X-free; sticky flags are recorded */
    /* Stop again; with PA held and the packet open the drain cannot finish. */
    EXPECT(hal_write32(0, THERMO5_REG_CONTROL, 0) == THERMO5_RESP_OKAY);
    polls = poll_idle(200, &seen);
    HOOK(T5_HOOK_CHECK_QUIET, 0, 0);
    EXPECT(!(seen & THERMO5_STATUS_ERROR));
    t5_sv_outcome(T5_MISUSE_RAW_RESTART, polls != 0, polls, (int)((s << 8) | seen));
    return T5_SC_PASS;
}

static int scenario_misuse(int kind_index, int arg1, int arg2)
{
    switch (kind_index & 0xff) {
    case T5_MISUSE_HW_REJECTS: return misuse_hw_rejects();
    case T5_MISUSE_DRIVER_GUARDS: return misuse_driver_guards(kind_index >> 8, arg1, arg2);
    case T5_MISUSE_RAW_RUN_TOGGLE: return misuse_raw_run_toggle();
    case T5_MISUSE_RAW_RESTART: return misuse_raw_restart(arg1, arg2);
    default: return T5_SC_FAIL_ARG;
    }
}

int t5_sw_run(int scenario, int arg0, int arg1, int arg2, int *result)
{
    switch (scenario) {
    case T5_SC_INIT: *result = scenario_init(); break;
    case T5_SC_PACKET: *result = scenario_packet(arg0, arg1, arg2); break;
    case T5_SC_PARK: *result = scenario_park(arg0); break;
    case T5_SC_MISUSE: *result = scenario_misuse(arg0, arg1, arg2); break;
    case T5_SC_FW_SEED: *result = scenario_fw_seed(arg0); break;
    default: *result = T5_SC_FAIL_ARG; break;
    }
    return 0;
}
