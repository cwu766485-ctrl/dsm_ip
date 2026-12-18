#include "gate2_soc.h"
#include "tx_basic.h"

extern int gate2_mmio_read(int address, int *data);
extern int gate2_mmio_write(int address, int data);
extern int gate2_stage_packet(void);

static int write32(void *context, uint32_t offset, uint32_t value)
{
    (void)context;
    return gate2_mmio_write((int)(GATE2_DSM_BASE + offset), (int)value);
}

static int read32(uint32_t base, uint32_t offset, uint32_t *value)
{
    int result = 0;
    int status = gate2_mmio_read((int)(base + offset), &result);
    *value = (uint32_t)result;
    return status;
}

static int read_dsm(void *context, uint32_t offset, uint32_t *value)
{
    (void)context;
    return read32(GATE2_DSM_BASE, offset, value);
}

static int read_faults(void *context, uint32_t *value)
{
    (void)context;
    return read32(GATE2_BOARD_BASE, GATE2_FAULTS, value);
}

static int prepare(void *context, int packet, int restart)
{
    (void)context;
    (void)packet;
    (void)restart;
    return gate2_stage_packet() ||
           gate2_mmio_write((int)(GATE2_BOARD_BASE + GATE2_SOURCE), GATE2_RELEASE);
}

static int tail(void *context, int packet)
{
    (void)context;
    (void)packet;
    return 0;
}

static int check_counts(void *context, int packet)
{
    (void)context;
    (void)packet;
    uint32_t inputs, outputs;
    if (read32(GATE2_BOARD_BASE, GATE2_INPUT_BEATS, &inputs) ||
        read32(GATE2_BOARD_BASE, GATE2_OUTPUT_WORDS, &outputs))
        return -1;
    return (inputs == 128 && outputs == 224) ? 0 : -1;
}

int gate2_tx_run(int *status)
{
    thermo5_dev_t dev;
    tx_report_t report;
    static const int16_t first[] = {16384}, updated[] = {14336};
    const thermo5_hal_t hal = {
        .write32 = write32, .read32 = read_dsm, .read_faults = read_faults
    };
    const tx_platform_t platform = {
        .source_ready = prepare, .packet_tail = tail, .packet_done = check_counts
    };
    const tx_plan_t plan = {
        .packets = 1, .c1_start = first, .c1_update = updated, .check_reset_image = 1
    };
    *status = tx_run(&dev, &hal, &platform, &plan, &report);
    return 0;
}
