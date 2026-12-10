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
#include "tx_basic.h"

/* SystemVerilog exports. Exported tasks return the DPI disable status. */
extern int t5_sv_write32(int offset, int value, int *resp);
extern int t5_sv_read32(int offset, int *value, int *resp);
extern int t5_sv_wait_cycles(int cycles);
extern int t5_sv_tb_hook(int kind, int arg0, int arg1, int *status);
extern void t5_sv_log(const char *message);
extern int t5_sv_read_faults(int *faults);
extern int t5_sv_common_reset(int *status);
extern void t5_sv_example_result(int status, int packets_done, int faults, int fault_packet,
                                 int recoveries);
extern void t5_sv_fw_op(int op, int phase, int rc);
extern int t5_sv_time_ns(void);
extern void t5_sv_perf(int packet, int start_ns, int start_polls, int parked_ns,
                       int parked_polls, int runtime_ns, int runtime_polls,
                       int drain_ns, int drain_polls);
extern void t5_sv_bus_slow(int extra_cycles);
extern void t5_sv_bus_fault(int offset, int is_write, int kind);
extern void t5_sv_bus_result(int lost, int landed, int gaps, int gap_cycles, int bus_errors);
extern int t5_sv_midcall_reset(void);
extern int t5_sv_source_done(void);
extern void t5_sv_reset_result(int window, int k, int injected, int status, int last_rc,
                               int next_verify);
/* DPI-C import called by thermo5_sw_dpi.svh. */
int t5_sw_run(int scenario, int arg0, int arg1, int arg2, int *result);

/* ---------------------------------------------------------------------
 * Bus-error and timing injection (V19-SW-18), enabled per example run by
 * T5_EX_BUS_FAULTS. Seen from the CPU, through the HAL:
 * - a lost access: no transaction, the interconnect answers DECERR;
 * - a landed access: the transaction completes, the response says SLVERR
 *   and read data is garbage;
 * - random gaps before an access (the CPU was interrupted);
 * - slow handshakes: larger AW/W/B/R delays in the AXI-Lite agent.
 * The injection is quiet from the RUN write until the stop write: the
 * oracle vectors fix the frame at which the runtime commit applies, so a
 * retry there would move that frame (a test-bench limit, not a driver
 * one; the host sweep covers every access). After a fault, the next
 * T5_INJ_COOLDOWN accesses stay clean, so one step never needs more than
 * TX_BUS_RETRIES retries.
 * --------------------------------------------------------------------- */
#define T5_INJ_RATE 3u        /* a fault at 1 in 3 eligible accesses */
#define T5_INJ_COOLDOWN 32u
#define T5_INJ_GAP_MAX 64u    /* AXI-Lite cycles */
#define T5_INJ_SLOW 12        /* extra handshake cycles */

static struct {
    int enabled, quiet;
    int target_commit;        /* force a fault on the first parked COMMIT */
    uint32_t seed;
    unsigned since_fault;
    int lost, landed, gaps, gap_cycles;
} inj;

static uint32_t inj_rand(void)
{
    inj.seed = inj.seed * 1664525u + 1013904223u;
    return inj.seed >> 8;
}

static void inj_set_quiet(int quiet)
{
    inj.quiet = quiet;
    t5_sv_bus_slow(inj.enabled && !quiet ? T5_INJ_SLOW : 0);
}

static void inj_start(uint32_t seed)
{
    inj.enabled = 1;
    inj.seed = seed;
    /* Directed corner for half the seeds: the cooldown after a drain-verify
     * fault tends to cover the next parked COMMIT, so force one fault there
     * (one per run, so the per-step retry bound still holds). */
    inj.target_commit = (int)((seed >> 4) & 1u);
    inj.since_fault = T5_INJ_COOLDOWN;
    inj.lost = inj.landed = inj.gaps = inj.gap_cycles = 0;
    inj_set_quiet(0);
}

static void inj_stop(void)
{
    inj.enabled = 0;
    inj_set_quiet(0);
}

/* ---------------------------------------------------------------------
 * Mid-call reset (V19-SW-20), enabled per example run by
 * T5_EX_RESET_MIDCALL: one common reset just before driver access k of a
 * window in which no source beat is in flight (the UVM source agent cannot
 * hold a beat across a reset):
 * - window 0, configuration: from thermo5_init to the first source_ready()
 *   (36 accesses: init 16, shadow write 2, commit 3, verify 15); the source
 *   starts only at source_ready();
 * - window 1, end of epoch: accesses after the source delivered its last
 *   beat (drain polls and the final verify), k in 1..17.
 * A reset during an access is a bus error plus a reset; the host sweep
 * covers it.
 * --------------------------------------------------------------------- */
static struct {
    int enabled, window, armed, injected;
    unsigned k, count;
} rst;

static void rst_before_access(void)
{
    if (!rst.enabled || rst.injected)
        return;
    if (!rst.armed && rst.window == 1 && t5_sv_source_done())
        rst.armed = 1;
    if (!rst.armed || ++rst.count != rst.k)
        return;
    t5_sv_midcall_reset();
    rst.injected = 1;
}

/* Before an access: maybe a gap, then 0 (normal), 1 (lost) or 2 (landed). */
static int inj_before(uint32_t offset, int is_write)
{
    int kind;
    rst_before_access();
    if (!inj.enabled || inj.quiet)
        return 0;
    if (inj.target_commit && is_write && offset == THERMO5_REG_CONTROL) {
        inj.target_commit = 0;    /* an idle CONTROL write is a COMMIT */
        inj.since_fault = 0;
        kind = (inj_rand() & 1u) ? 2 : 1;
        if (kind == 1)
            inj.lost++;
        else
            inj.landed++;
        t5_sv_bus_fault((int)offset, is_write, kind);
        return kind;
    }
    if (inj_rand() % 4u == 0) {
        const uint32_t cycles = inj_rand() % (T5_INJ_GAP_MAX + 1u);
        t5_sv_wait_cycles((int)cycles);
        inj.gaps++;
        inj.gap_cycles += (int)cycles;
    }
    if (++inj.since_fault <= T5_INJ_COOLDOWN || inj_rand() % T5_INJ_RATE)
        return 0;
    inj.since_fault = 0;
    kind = (inj_rand() & 1u) ? 2 : 1;
    if (kind == 1)
        inj.lost++;
    else
        inj.landed++;
    t5_sv_bus_fault((int)offset, is_write, kind);
    return kind;
}

static int hal_write32(void *ctx, uint32_t offset, uint32_t value)
{
    int resp = THERMO5_RESP_DECERR, kind;
    (void)ctx;
    /* From RUN=1 on, the run's timing belongs to the oracle. */
    if (inj.enabled && offset == THERMO5_REG_CONTROL && (value & THERMO5_CONTROL_RUN))
        inj_set_quiet(1);
    kind = inj_before(offset, 1);
    if (kind == 1)
        return THERMO5_RESP_DECERR;
    t5_sv_write32((int)offset, (int)value, &resp);
    if (inj.enabled && offset == THERMO5_REG_CONTROL && resp == THERMO5_RESP_OKAY &&
        !(value & (THERMO5_CONTROL_RUN | THERMO5_CONTROL_COMMIT)))
        inj_set_quiet(0);       /* the stop write landed */
    return kind == 2 ? THERMO5_RESP_SLVERR : resp;
}

static int hal_read32(void *ctx, uint32_t offset, uint32_t *value)
{
    int resp = THERMO5_RESP_DECERR, data = 0, kind;
    (void)ctx;
    kind = inj_before(offset, 0);
    if (kind == 1) {
        *value = 0xDEADBEEFu;
        return THERMO5_RESP_DECERR;
    }
    t5_sv_read32((int)offset, &data, &resp);
    *value = kind == 2 ? 0xDEADBEEFu : (uint32_t)data;
    return kind == 2 ? THERMO5_RESP_SLVERR : resp;
}

static void hal_wait_cycles(void *ctx, uint32_t cycles)
{
    (void)ctx;
    t5_sv_wait_cycles((int)cycles);
}

/* Optional HAL hooks: the SoC fault pins and the common reset, both
 * implemented by the testbench (thermo5_sw_dpi.svh). */
static int hal_read_faults(void *ctx, uint32_t *faults)
{
    int value = 0, status;
    (void)ctx;
    status = t5_sv_read_faults(&value);
    *faults = (uint32_t)value;
    return status;
}

static int hal_common_reset(void *ctx)
{
    int status = 1;
    (void)ctx;
    t5_sv_common_reset(&status);
    return status;
}

static const thermo5_hal_t dpi_hal = {.ctx = 0, .write32 = hal_write32, .read32 = hal_read32,
                                     .wait_cycles = hal_wait_cycles,
                                     .read_faults = hal_read_faults,
                                     .common_reset = hal_common_reset};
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

/* ---------------------------------------------------------------------
 * Example application (examples/tx_basic.c) on the real RTL. The platform
 * callbacks are the simulation's view of the SoC: they synchronize with the
 * stream source and run the scoreboard-side checks. The application code is
 * the same as in the host build.
 * --------------------------------------------------------------------- */
typedef struct sim_platform {
    int record_sticky;
} sim_platform_t;

static int sim_source_ready(void *ctx, int packet, int restart)
{
    (void)ctx;
    if (rst.enabled && rst.window == 0)
        rst.armed = 0;            /* the source starts now: window closed */
    if (hook(T5_HOOK_WAIT_CFG_PENDING, 0, 0))
        return 1;
    return packet == 0 && !restart ? hook(T5_HOOK_WAIT_SOURCE_BEATS, 8, 0)
                                   : hook(T5_HOOK_CHECK_DRAINED_RESTART, packet, 0);
}

static int sim_packet_tail(void *ctx, int packet)
{
    (void)ctx;
    return hook(T5_HOOK_WAIT_PACKET_TAIL, packet, 24);
}

static int sim_committed(void *ctx, int packet, int which, int16_t c1)
{
    (void)ctx;
    return hook(T5_HOOK_CHECK_COMMIT, 2 * packet + 1 + which, c1);
}

static int sim_packet_done(void *ctx, int packet)
{
    /* arg1=2: a mid-call reset restarted the scoreboards; check the drain
     * state only. */
    return hook(T5_HOOK_CHECK_DRAINED, packet,
                rst.injected ? 2 : ((sim_platform_t *)ctx)->record_sticky);
}

static void sim_log(void *ctx, const char *message)
{
    (void)ctx;
    t5_sv_log(message);
}

static sim_platform_t sim_ctx;
static const tx_platform_t sim_platform = {
    .ctx = &sim_ctx, .source_ready = sim_source_ready, .packet_tail = sim_packet_tail,
    .committed = sim_committed, .packet_done = sim_packet_done, .log = sim_log,
};
static tx_report_t example_report;

static int scenario_example(int pair0, int pair1, int flags)
{
    const int16_t start[2] = {(int16_t)(pair0 & 0xffff), (int16_t)(pair1 & 0xffff)};
    const int16_t update[2] = {(int16_t)((pair0 >> 16) & 0xffff),
                               (int16_t)((pair1 >> 16) & 0xffff)};
    const tx_plan_t plan = {.packets = 2, .c1_start = start, .c1_update = update,
                            .check_reset_image = flags & T5_EX_RESET_IMAGE};
    const int expect_fault = (flags & T5_EX_EXPECT_FAULT) != 0;
    int status;

    fw_enabled = 0;
    /* With an expected fault the drain check records the sticky underflow;
     * every other drain condition is still enforced. */
    sim_ctx.record_sticky = expect_fault;
    if (flags & T5_EX_BUS_FAULTS)
        inj_start((uint32_t)flags >> 8);
    if (flags & T5_EX_RESET_MIDCALL) {
        const uint32_t seed = (uint32_t)flags >> 8;
        rst.enabled = 1;
        rst.injected = 0;
        rst.count = 0;
        rst.window = (int)(seed & 1u);
        rst.armed = rst.window == 0;
        /* After the last source beat at least one drain poll and the
         * 16-read verify remain, so k <= 17 is always reached. */
        rst.k = 1u + (seed >> 1) % (rst.window == 0 ? 36u : 17u);
    }
    status = tx_run(&dev, &dpi_hal, &sim_platform, &plan, &example_report);
    if (rst.enabled) {
        /* The next driver call after the run: a reset that came after the
         * run's last comparison shows up here. */
        const int next = status == TX_OK ? thermo5_verify(&dev) : THERMO5_OK;
        rst.enabled = 0;
        t5_sv_reset_result(rst.window, (int)rst.k, rst.injected, status,
                           example_report.last_rc, next);
        if (!rst.injected || status == TX_E_PLATFORM)
            return T5_SC_FAIL_CHECK;
        if (status == TX_OK)
            return next == THERMO5_OK || next == THERMO5_E_LOST ? T5_SC_PASS
                                                                : T5_SC_FAIL_DRIVER;
        return status == TX_E_DRIVER && (example_report.last_rc == THERMO5_E_LOST ||
                                         example_report.last_rc == THERMO5_E_TIMEOUT)
               ? T5_SC_PASS : T5_SC_FAIL_DRIVER;
    }
    if (inj.enabled) {
        inj_stop();
        t5_sv_bus_result(inj.lost, inj.landed, inj.gaps, inj.gap_cycles,
                         example_report.bus_errors);
        /* Every injected fault surfaced once as E_BUS and was absorbed. */
        if (example_report.bus_errors != inj.lost + inj.landed)
            return T5_SC_FAIL_CHECK;
    }
    t5_sv_example_result(status, example_report.packets_done, (int)example_report.faults,
                         example_report.fault_packet, (int)dev.recoveries);
    if (status == TX_E_PLATFORM)
        return T5_SC_FAIL_CHECK;
    if (expect_fault)
        return status == TX_E_FAULT && example_report.fault_packet == 1 &&
               (example_report.faults & THERMO5_FAULT_CORE_UNDERFLOW)
               ? T5_SC_PASS : T5_SC_FAIL_CHECK;
    return status == TX_OK && example_report.packets_done == 2 ? T5_SC_PASS
                                                               : T5_SC_FAIL_DRIVER;
}

static int scenario_example_recover(int c1_expected)
{
    uint32_t lo = 0, faults = 0;
    int status = tx_recover(&dev, &sim_platform, &example_report);
    t5_sv_example_result(status, example_report.packets_done, (int)example_report.faults,
                         example_report.fault_packet, (int)dev.recoveries);
    if (status != TX_OK)
        return T5_SC_FAIL_DRIVER;
    /* Independent of the driver copy: read the shadow register back. */
    EXPECT(hal_read32(0, THERMO5_COEFF_LO(THERMO5_C1_RE), &lo) == THERMO5_RESP_OKAY);
    if (c1_expected < 0)        /* the driver's last committed C1, or 1.0 */
        EXPECT(lo == (dev.have_committed ? dev.committed.coeff_lo[THERMO5_C1_RE]
                                         : (uint32_t)THERMO5_Q14_ONE));
    else
        EXPECT(lo == (uint32_t)(uint16_t)c1_expected);
    EXPECT(thermo5_verify(&dev) == THERMO5_OK);
    EXPECT(thermo5_get_faults(&dev, &faults) == THERMO5_OK && faults == 0);
    EXPECT(dev.state == THERMO5_STATE_IDLE && !dev.commit_pending);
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
    case T5_SC_EXAMPLE: *result = scenario_example(arg0, arg1, arg2); break;
    case T5_SC_EXAMPLE_RECOVER: *result = scenario_example_recover(arg0); break;
    default: *result = T5_SC_FAIL_ARG; break;
    }
    return 0;
}
