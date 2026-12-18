/* Separate Gate 3 diagnostic application. The signed Gate 2 ELF is unchanged. */
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include "gate2_soc.h"
#include "thermo5_regs.h"
#include "xil_io.h"
#include "xil_cache.h"
#include "xiltimer.h"

#define MAX_BEATS 4096u
#define SHORT_BEATS 32u
#define DMA_CTL 0u
#define DMA_STATUS 4u
#define DMA_ADDR 0x18u
#define DMA_LENGTH 0x28u
#define DMA_ERRORS 0x4070u
#define DMA_IRQ_RUN 0x4001u
#define STALL 8u
#define TICK_HZ ((uint64_t)COUNTS_PER_SECOND)

static gate2_beat_t packet[MAX_BEATS] __attribute__((aligned(64)));
static const char *phase = "startup";

static uint32_t rd(uint32_t base, uint32_t offset) { return Xil_In32((UINTPTR)base + offset); }
static void wr(uint32_t base, uint32_t offset, uint32_t value) { Xil_Out32((UINTPTR)base + offset, value); }
static uint64_t now(void) { XTime t; XTime_GetTime(&t); return (uint64_t)t; }

static int fail(unsigned line)
{
    printf("G3_FAIL phase=%s line=%u fault=%08" PRIx32 " dma=%08" PRIx32 "\n",
           phase, line, rd(GATE2_BOARD_BASE, GATE2_FAULTS), rd(GATE2_DMA_BASE, DMA_STATUS));
    return -1;
}
#define CHECK(expr) do { if (!(expr)) return fail(__LINE__); } while (0)

static int poll(uint32_t base, uint32_t offset, uint32_t mask, uint32_t expected)
{
    uint64_t start = now();
    do {
        if ((rd(base, offset) & mask) == expected) return 1;
    } while (now() - start < TICK_HZ);
    return 0;
}

static int reset(void)
{
    wr(GATE2_DMA_BASE, DMA_CTL, 4);
    CHECK(poll(GATE2_DMA_BASE, DMA_CTL, 4, 0));
    uint32_t epoch = rd(GATE2_BOARD_BASE, GATE2_RESET_EPOCH);
    wr(GATE2_BOARD_BASE, GATE2_RESET, 1);
    CHECK(poll(GATE2_BOARD_BASE, GATE2_RESET_EPOCH, UINT32_MAX, epoch + 1));
    CHECK(poll(GATE2_BOARD_BASE, GATE2_STATUS, GATE2_READY, GATE2_READY));
    CHECK(rd(GATE2_BOARD_BASE, GATE2_FAULTS) == 0);
    CHECK(rd(GATE2_BOARD_BASE, GATE2_INPUT_BEATS) == 0);
    CHECK(rd(GATE2_BOARD_BASE, GATE2_OUTPUT_WORDS) == 0);
    CHECK(rd(GATE2_DSM_BASE, THERMO5_REG_IP_ID) == THERMO5_IP_ID_VALUE);
    return 0;
}

static uint32_t random_next(uint32_t *state)
{
    uint32_t x = *state;
    x ^= x << 13; x ^= x >> 17; x ^= x << 5;
    return *state = x;
}

static void fill(unsigned beats, uint32_t seed, int two_frames)
{
    for (unsigned j = 0; j < beats; ++j) {
        for (unsigned lane = 0; lane < 14; ++lane) {
            unsigned n = j * 14 + lane;
            int i = seed ? (int)(random_next(&seed) % 16001u) - 8000 : 512 * ((int)(n % 17u) - 8);
            int q = seed ? (int)(random_next(&seed) % 16001u) - 8000 : 384 * ((int)(n % 23u) - 11);
            packet[j].i[lane] = (uint16_t)i;
            packet[j].q[lane] = (uint16_t)q;
        }
        packet[j].gain = 16384;
        packet[j].frame_start = j == 0 || (two_frames && j == beats / 2);
        packet[j].reserved[0] = packet[j].reserved[1] = 0;
    }
}

static int stage(unsigned beats, uint64_t *fill_ticks)
{
    UINTPTR addr = (UINTPTR)packet;
    unsigned bytes = beats * sizeof(packet[0]);
    CHECK(beats && beats <= MAX_BEATS && beats % 32 == 0);
    CHECK(addr < UINT64_C(0x7ff00000) && bytes <= UINT64_C(0x7ff00000) - addr);
    wr(GATE2_BOARD_BASE, GATE2_SOURCE, 0);
    Xil_DCacheFlushRange(addr, bytes);
    __asm__ volatile("dsb sy" ::: "memory");
    wr(GATE2_DMA_BASE, DMA_CTL, DMA_IRQ_RUN);
    wr(GATE2_DMA_BASE, DMA_ADDR, (uint32_t)addr);
    uint64_t start = now();
    wr(GATE2_DMA_BASE, DMA_LENGTH, bytes);
    CHECK(poll(GATE2_DMA_BASE, DMA_STATUS, 2, 2));
    CHECK(poll(GATE2_BOARD_BASE, GATE2_STATUS, GATE2_STAGED, GATE2_STAGED));
    CHECK(!(rd(GATE2_DMA_BASE, DMA_STATUS) & DMA_ERRORS));
    *fill_ticks = now() - start;
    return 0;
}

/* A short descriptor is held at the PA interface until STOP has landed.
 * For the long benchmark, STOP is issued early while data is flowing. */
static int transmit(unsigned beats, int stalled, int runtime_commit, uint64_t *run_ticks)
{
    uint32_t before_i = rd(GATE2_BOARD_BASE, GATE2_INPUT_BEATS);
    uint32_t before_o = rd(GATE2_BOARD_BASE, GATE2_OUTPUT_WORDS);
    uint64_t start = now();
    wr(GATE2_BOARD_BASE, GATE2_SOURCE, GATE2_RELEASE | (stalled ? STALL : 0));
    wr(GATE2_DSM_BASE, THERMO5_REG_CONTROL, THERMO5_CONTROL_RUN);
    CHECK(poll(GATE2_DSM_BASE, THERMO5_REG_STATUS, THERMO5_STATUS_RUN_ACTIVE, THERMO5_STATUS_RUN_ACTIVE));
    uint64_t ingress_start = now();
    while (rd(GATE2_BOARD_BASE, GATE2_INPUT_BEATS) == before_i) {
        CHECK(now() - ingress_start < TICK_HZ);
    }
    if (runtime_commit) {
        uint64_t first_output = now();
        while (rd(GATE2_BOARD_BASE, GATE2_OUTPUT_WORDS) == before_o) {
            CHECK(now() - first_output < TICK_HZ);
        }
        wr(GATE2_DSM_BASE, THERMO5_REG_COEFF, 14336);
        wr(GATE2_DSM_BASE, THERMO5_REG_CONTROL, THERMO5_CONTROL_RUN | THERMO5_CONTROL_COMMIT);
        CHECK(poll(GATE2_DSM_BASE, THERMO5_REG_STATUS, 7, THERMO5_STATUS_DONE));
        CHECK(rd(GATE2_DSM_BASE, THERMO5_REG_COEFF) == 14336);
        wr(GATE2_DSM_BASE, THERMO5_REG_STATUS, THERMO5_STATUS_DONE);
    }
    wr(GATE2_DSM_BASE, THERMO5_REG_CONTROL, 0);
    if (stalled) {
        CHECK(poll(GATE2_DSM_BASE, THERMO5_REG_STATUS, THERMO5_STATUS_DRAINING, THERMO5_STATUS_DRAINING));
        wr(GATE2_BOARD_BASE, GATE2_SOURCE, GATE2_RELEASE);
    }
    CHECK(poll(GATE2_DSM_BASE, THERMO5_REG_STATUS, 0x18, 0));
    CHECK(poll(GATE2_BOARD_BASE, GATE2_OUTPUT_WORDS, UINT32_MAX, before_o + beats * 7u / 4u));
    *run_ticks = now() - start;
    CHECK(rd(GATE2_BOARD_BASE, GATE2_INPUT_BEATS) == before_i + beats);
    CHECK(rd(GATE2_BOARD_BASE, GATE2_FAULTS) == 0);
    CHECK(!(rd(GATE2_DMA_BASE, DMA_STATUS) & DMA_ERRORS));
    CHECK(rd(GATE2_DSM_BASE, THERMO5_REG_STATUS) == 0);
    wr(GATE2_BOARD_BASE, GATE2_SOURCE, 0);
    return 0;
}

static int capture(const char *name, unsigned first, unsigned count)
{
    CHECK(first + count <= 128);
    CHECK(rd(GATE2_BOARD_BASE, GATE2_CAPTURE_COUNT) >= first + count);
    for (unsigned j = 0; j < count; ++j) {
        wr(GATE2_BOARD_BASE, GATE2_CAPTURE_ADDR, first + j);
        CHECK(rd(GATE2_BOARD_BASE, GATE2_CAPTURE_ADDR) == first + j);
        uint32_t words[8];
        for (unsigned k=0; k<8; ++k) words[k]=rd(GATE2_BOARD_BASE, GATE2_CAPTURE_DATA + 4*k);
        printf("G3_PA %s %u ", name, j);
        for (int k=7; k>=0; --k) printf("%08" PRIx32, words[k]);
        printf("\n");
    }
    return 0;
}

static int short_case(const char *name, uint32_t seed, unsigned first)
{
    phase = name;
    uint64_t fill_ticks, run_ticks;
    fill(SHORT_BEATS, seed, 0);
    CHECK(stage(SHORT_BEATS, &fill_ticks) == 0);
    CHECK(transmit(SHORT_BEATS, 1, 0, &run_ticks) == 0);
    CHECK(capture(name, first, 56) == 0);
    printf("G3_CASE %s beats=32 words=56 capture=56\n", name);
    return 0;
}

static int performance(void)
{
    phase = "benchmark";
    CHECK(reset() == 0);
    fill(MAX_BEATS, 73, 0);
    uint64_t fill_sum = 0, run_sum = 0, begin = now();
    for (unsigned j=0; j<8; ++j) {
        uint64_t a, b;
        CHECK(stage(MAX_BEATS, &a) == 0);
        CHECK(transmit(MAX_BEATS, 0, 0, &b) == 0);
        fill_sum += a; run_sum += b;
    }
    uint64_t elapsed = now() - begin;
    CHECK(rd(GATE2_BOARD_BASE, GATE2_INPUT_BEATS) == MAX_BEATS*8);
    CHECK(rd(GATE2_BOARD_BASE, GATE2_OUTPUT_WORDS) == MAX_BEATS*14);
    CHECK(rd(GATE2_BOARD_BASE, GATE2_CAPTURE_COUNT) == 128);
    CHECK(rd(GATE2_BOARD_BASE, GATE2_STATUS) & 32);
    CHECK(capture("benchmark", 0, 128) == 0);
    printf("G3_METRIC beats=%u words=%u packets=8 fill_ticks=%" PRIu64
           " run_ticks=%" PRIu64 " e2e_ticks=%" PRIu64 "\n", MAX_BEATS*8, MAX_BEATS*14,
           fill_sum, run_sum, elapsed);
    printf("G3_CASE benchmark beats=%u words=%u capture=128\n", MAX_BEATS*8, MAX_BEATS*14);
    return 0;
}

static int fault_cases(void)
{
    phase = "dma_fault";
    CHECK(reset() == 0);
    /* Read-only MM2S transaction outside the mapped HP0 DDR address window. */
    wr(GATE2_DMA_BASE, DMA_CTL, DMA_IRQ_RUN);
    wr(GATE2_DMA_BASE, DMA_ADDR, 0x90000000u);
    wr(GATE2_DMA_BASE, DMA_LENGTH, 64);
    CHECK(poll(GATE2_BOARD_BASE, GATE2_FAULTS, GATE2_DMA_FAULT, GATE2_DMA_FAULT));
    CHECK(rd(GATE2_DMA_BASE, DMA_STATUS) & 0x70);
    printf("G3_FAULT dma status=%08" PRIx32 " board=%08" PRIx32 "\n",
           rd(GATE2_DMA_BASE, DMA_STATUS), rd(GATE2_BOARD_BASE, GATE2_FAULTS));
    CHECK(reset() == 0);
    CHECK(short_case("dma_recovery", 19, 0) == 0);

    phase = "underflow";
    CHECK(reset() == 0);
    fill(SHORT_BEATS, 23, 0);
    uint64_t unused;
    CHECK(stage(SHORT_BEATS, &unused) == 0);
    wr(GATE2_BOARD_BASE, GATE2_SOURCE, GATE2_RELEASE);
    wr(GATE2_DSM_BASE, THERMO5_REG_CONTROL, THERMO5_CONTROL_RUN);
    CHECK(poll(GATE2_BOARD_BASE, GATE2_FAULTS, 1, 1));
    printf("G3_FAULT underflow board=%08" PRIx32 "\n", rd(GATE2_BOARD_BASE, GATE2_FAULTS));
    CHECK(reset() == 0);
    CHECK(short_case("underflow_recovery", 29, 0) == 0);
    return 0;
}

static int suite(void)
{
    CHECK(rd(GATE2_BOARD_BASE, GATE2_ID) == GATE2_ID_VALUE);
    CHECK(reset() == 0);
    unsigned sku = (rd(GATE2_BOARD_BASE, GATE2_STATUS) >> 3) & 1;
    printf("G3_BEGIN sku=%s tick_hz=%" PRIu64 "\n", sku ? "mash11" : "ef1", TICK_HZ);
    CHECK(rd(GATE2_DSM_BASE, THERMO5_REG_TAPS) == 1);
    CHECK(rd(GATE2_DSM_BASE, THERMO5_REG_COEFF) == 16384);
    CHECK(short_case("normal", 0, 0) == 0);
    CHECK(short_case("restart", 11, 56) == 0);
    for (unsigned j=0; j<8; ++j) {
        char name[16];
        snprintf(name, sizeof(name), "random%u", j);
        CHECK(reset() == 0);
        CHECK(short_case(name, 100+j, 0) == 0);
    }

    phase = "runtime_commit";
    CHECK(reset() == 0);
    fill(MAX_BEATS, 41, 1);
    uint64_t a, b;
    CHECK(stage(MAX_BEATS, &a) == 0);
    CHECK(transmit(MAX_BEATS, 0, 1, &b) == 0);
    CHECK(capture("runtime_commit", 0, 128) == 0);
    printf("G3_CASE runtime_commit beats=4096 words=7168 capture=128\n");
    CHECK(fault_cases() == 0);
    CHECK(performance() == 0);
    printf("G3_COMPLETE\n");
    return 0;
}

int main(void)
{
    int result = suite();
    if (result) (void)reset();
    return result ? 1 : 0;
}
