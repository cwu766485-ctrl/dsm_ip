#define main gate3_frozen_main
#include "../gate3/fw/board_test.c"
#undef main

/* Reset the common datapath while a staged, valid packet is active and the
 * receiver is stalled. This gives software a stable in-flight test window. */
static int streaming_reset(void)
{
    phase = "streaming_reset";
    CHECK(reset() == 0);
    fill(MAX_BEATS, 41, 0);
    uint64_t unused;
    CHECK(stage(MAX_BEATS, &unused) == 0);
    wr(GATE2_BOARD_BASE, GATE2_SOURCE, GATE2_RELEASE | STALL);
    wr(GATE2_DSM_BASE, THERMO5_REG_CONTROL, THERMO5_CONTROL_RUN);
    CHECK(poll(GATE2_DSM_BASE, THERMO5_REG_STATUS,
               THERMO5_STATUS_RUN_ACTIVE, THERMO5_STATUS_RUN_ACTIVE));
    uint64_t start = now();
    uint32_t accepted;
    do {
        accepted = rd(GATE2_BOARD_BASE, GATE2_INPUT_BEATS);
        CHECK(now() - start < TICK_HZ);
    } while (accepted == 0);
    CHECK(accepted < MAX_BEATS);
    CHECK(rd(GATE2_BOARD_BASE, GATE2_OUTPUT_WORDS) == 0);
    CHECK(rd(GATE2_BOARD_BASE, GATE2_FAULTS) == 0);
    uint32_t epoch = rd(GATE2_BOARD_BASE, GATE2_RESET_EPOCH);
    CHECK(reset() == 0);
    CHECK(rd(GATE2_BOARD_BASE, GATE2_INPUT_BEATS) == 0);
    CHECK(rd(GATE2_BOARD_BASE, GATE2_OUTPUT_WORDS) == 0);
    CHECK(short_case("streaming_reset_recovery", 29, 0) == 0);
    printf("G3_STREAM_RESET accepted=%" PRIu32 " epoch_before=%" PRIu32
           " epoch_after=%" PRIu32 "\n",
           accepted, epoch, rd(GATE2_BOARD_BASE, GATE2_RESET_EPOCH));
    return 0;
}

static int extended_stress(void)
{
    phase = "extended_stress";
    CHECK(reset() == 0);
    fill(MAX_BEATS, 73, 0);
    uint64_t start = now(), fill_ticks, run_ticks;
    unsigned packets = 0;
    do {
        CHECK(stage(MAX_BEATS, &fill_ticks) == 0);
        CHECK(transmit(MAX_BEATS, 0, 0, &run_ticks) == 0);
        ++packets;
    } while (now() - start < 60 * TICK_HZ);
    uint64_t elapsed = now() - start;
    CHECK(rd(GATE2_BOARD_BASE, GATE2_INPUT_BEATS) == packets * MAX_BEATS);
    CHECK(rd(GATE2_BOARD_BASE, GATE2_OUTPUT_WORDS) == packets * (MAX_BEATS * 7u / 4u));
    CHECK(capture("stress_prefix", 0, 128) == 0);
    printf("G3_STRESS packets=%u beats=%u words=%u tick_hz=%" PRIu64
           " elapsed_ticks=%" PRIu64 "\n", packets, packets * MAX_BEATS,
           packets * (MAX_BEATS * 7u / 4u), TICK_HZ, elapsed);
    return 0;
}

int main(void)
{
#ifdef CLOSURE_STREAM_ONLY
    unsigned sku = (rd(GATE2_BOARD_BASE, GATE2_STATUS) >> 3) & 1;
    printf("G3_BEGIN sku=%s tick_hz=%" PRIu64 "\n", sku ? "mash11" : "ef1", TICK_HZ);
    int result = streaming_reset() || extended_stress();
#else
    int result = suite() || streaming_reset() || extended_stress();
#endif
    if (result) {
        (void)reset();
        return 1;
    }
    puts("G3_CLOSURE_COMPLETE");
    return 0;
}
