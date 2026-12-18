#include "gate2_soc.h"
#include "tx_basic.h"
#include "thermo5_regs.h"
#include "xil_cache.h"
#include "xil_io.h"
#include "xil_printf.h"
#include "xiltimer.h"

#define PACKET_BEATS 1024u
#define SECOND_FRAME 512u
#define TIMEOUT_POLLS 1000000u
#define CORE_CLOCK_HZ UINT64_C(109375000)
#define LOW_DDR_LIMIT UINT64_C(0x7ff00000)
#define MM2S_CONTROL 0x00u
#define MM2S_STATUS 0x04u
#define MM2S_ADDRESS 0x18u
#define MM2S_LENGTH 0x28u
#define DMA_RUN 1u
#define DMA_IDLE 2u
#define DMA_RESET 4u
#define DMA_ERROR_IRQ_ENABLE (1u << 14)
#define DMA_ERROR_MASK ((7u << 4) | (1u << 14))

struct gate2_context {
    uint32_t input_start;
    uint32_t output_start;
};
static gate2_beat_t packet[PACKET_BEATS] __attribute__((aligned(64)));

static uint32_t rd(uint32_t base, uint32_t offset)
{
    return Xil_In32((UINTPTR)base + offset);
}

static void wr(uint32_t base, uint32_t offset, uint32_t value)
{
    Xil_Out32((UINTPTR)base + offset, value);
}

static int write_dsm(void *ctx, uint32_t offset, uint32_t value)
{
    (void)ctx;
    wr(GATE2_DSM_BASE, offset, value);
    return THERMO5_RESP_OKAY;
}

static int read_dsm(void *ctx, uint32_t offset, uint32_t *value)
{
    (void)ctx;
    *value = rd(GATE2_DSM_BASE, offset);
    return THERMO5_RESP_OKAY;
}

static void wait_cycles(void *ctx, uint32_t cycles)
{
    (void)ctx;
    XTime start, now;
    uint64_t ticks = ((uint64_t)cycles * COUNTS_PER_SECOND + CORE_CLOCK_HZ - 1u) /
                     CORE_CLOCK_HZ;
    XTime_GetTime(&start);
    do { XTime_GetTime(&now); } while (now - start < ticks);
}

static int read_faults(void *ctx, uint32_t *faults)
{
    (void)ctx;
    *faults = rd(GATE2_BOARD_BASE, GATE2_FAULTS);
    if (rd(GATE2_DMA_BASE, MM2S_STATUS) & DMA_ERROR_MASK)
        *faults |= GATE2_DMA_FAULT;
    return THERMO5_RESP_OKAY;
}

static int reset_dma(void)
{
    wr(GATE2_DMA_BASE, MM2S_CONTROL, DMA_RESET);
    for (unsigned n = 0; n < TIMEOUT_POLLS; ++n)
        if (!(rd(GATE2_DMA_BASE, MM2S_CONTROL) & DMA_RESET))
            return 0;
    return -1;
}

static int common_reset(void *ctx)
{
    (void)ctx;
    if (reset_dma())
        return -1;
    uint32_t epoch = rd(GATE2_BOARD_BASE, GATE2_RESET_EPOCH);
    wr(GATE2_BOARD_BASE, GATE2_RESET, 1u);
    for (unsigned n = 0; n < TIMEOUT_POLLS; ++n)
        if (rd(GATE2_BOARD_BASE, GATE2_RESET_EPOCH) == epoch + 1u &&
            (rd(GATE2_BOARD_BASE, GATE2_STATUS) & GATE2_READY))
            return 0;
    return -1;
}

static int prepare_packet(void *opaque, int packet_index, int restart)
{
    struct gate2_context *ctx = opaque;
    (void)restart;
    wr(GATE2_BOARD_BASE, GATE2_SOURCE, 0);
    ctx->input_start = rd(GATE2_BOARD_BASE, GATE2_INPUT_BEATS);
    ctx->output_start = rd(GATE2_BOARD_BASE, GATE2_OUTPUT_WORDS);
    for (unsigned beat = 0; beat < PACKET_BEATS; ++beat) {
        for (unsigned lane = 0; lane < 14; ++lane) {
            unsigned sample = beat * 14u + lane;
            packet[beat].i[lane] = (uint16_t)(512 * ((int)((sample + (unsigned)packet_index) % 17u) - 8));
            packet[beat].q[lane] = (uint16_t)(384 * ((int)(sample % 23u) - 11));
        }
        packet[beat].gain = THERMO5_Q14_ONE;
        packet[beat].frame_start = beat == 0 || beat == SECOND_FRAME;
    }
    UINTPTR address = (UINTPTR)packet;
    if (address >= LOW_DDR_LIMIT ||
        (UINTPTR)sizeof packet > LOW_DDR_LIMIT - address)
        return -1;
    Xil_DCacheFlushRange(address, sizeof packet);
    __asm__ volatile("dsb sy" ::: "memory");
    wr(GATE2_DMA_BASE, MM2S_CONTROL, DMA_RUN | DMA_ERROR_IRQ_ENABLE);
    wr(GATE2_DMA_BASE, MM2S_ADDRESS, (uint32_t)address);
    wr(GATE2_DMA_BASE, MM2S_LENGTH, sizeof packet);

    for (unsigned n = 0; n < TIMEOUT_POLLS; ++n) {
        uint32_t dma = rd(GATE2_DMA_BASE, MM2S_STATUS);
        uint32_t status = rd(GATE2_BOARD_BASE, GATE2_STATUS);
        if ((dma & DMA_ERROR_MASK) || (rd(GATE2_BOARD_BASE, GATE2_FAULTS) & GATE2_BAD_PACKET))
            return -1;
        if ((dma & DMA_IDLE) && (status & GATE2_STAGED)) {
            wr(GATE2_BOARD_BASE, GATE2_SOURCE, GATE2_RELEASE);
            return 0;
        }
    }
    return -1;
}

static int packet_tail(void *ctx, int index)
{
    (void)ctx;
    (void)index;
    return 0;
}

static int packet_done(void *opaque, int index)
{
    struct gate2_context *ctx = opaque;
    (void)index;
    wr(GATE2_BOARD_BASE, GATE2_SOURCE, 0);
    uint32_t inputs = rd(GATE2_BOARD_BASE, GATE2_INPUT_BEATS) - ctx->input_start;
    uint32_t outputs = rd(GATE2_BOARD_BASE, GATE2_OUTPUT_WORDS) - ctx->output_start;
    xil_printf("Gate 2 input beats %u, output words %u\r\n", inputs, outputs);
    return (inputs == PACKET_BEATS && outputs == PACKET_BEATS * 7u / 4u) ? 0 : -1;
}

static void log_step(void *ctx, const char *message)
{
    (void)ctx;
    xil_printf("%s\r\n", message);
}

int main(void)
{
    static const int16_t start[] = {16384, 15744};
    static const int16_t update[] = {14336, 15360};
    struct gate2_context ctx = {0};
    thermo5_dev_t dev = {0};
    tx_report_t report;
    const thermo5_hal_t hal = {
        .ctx = &ctx, .write32 = write_dsm, .read32 = read_dsm,
        .wait_cycles = wait_cycles, .read_faults = read_faults, .common_reset = common_reset
    };
    const tx_platform_t platform = {
        .ctx = &ctx, .source_ready = prepare_packet, .packet_tail = packet_tail,
        .packet_done = packet_done, .log = log_step
    };
    const tx_plan_t plan = {
        .packets = 2, .c1_start = start, .c1_update = update, .check_reset_image = 1
    };
    if (rd(GATE2_BOARD_BASE, GATE2_ID) != GATE2_ID_VALUE || common_reset(&ctx))
        return 1;
    int result = tx_run(&dev, &hal, &platform, &plan, &report);
    if (result != TX_OK) {
        xil_printf("Gate 2 tx_run failed %d with faults %08x\r\n", result, report.faults);
        /* A platform failure can precede driver's own fault sampling. */
        uint32_t faults;
        if (!read_faults(&ctx, &faults) && faults)
            xil_printf("Gate 2 current faults %08x\r\n", faults);
        if (dev.hal != NULL)
            (void)tx_recover(&dev, &platform, &report);
        else
            (void)common_reset(&ctx);
    }
    return result == TX_OK ? 0 : 1;
}
