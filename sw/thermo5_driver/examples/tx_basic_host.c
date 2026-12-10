/* Host build of the example application on the register-level mock.
 * It runs three packets, injects an underflow fault pin during packet 1,
 * recovers with tx_recover() and resumes. Exit status 0 means every commit
 * applied the planned coefficient and the recovery restored the device. */
#include <stdio.h>
#include "tx_basic.h"
#include "thermo5_mock.h"

typedef struct host {
    mock_t mock;
    int inject_fault_at;   /* packet whose tail raises the fault pin, or -1 */
    int mismatches;
} host_t;

static int source_ready(void *ctx, int packet, int restart)
{
    (void)ctx;
    printf("  platform: source ready for packet %d (%s)\n", packet,
           restart ? "drained restart" : "first start");
    return 0;
}

static int packet_tail(void *ctx, int packet)
{
    host_t *h = ctx;
    if (packet == h->inject_fault_at) {
        printf("  platform: core_underflow rises during packet %d\n", packet);
        h->mock.fault_pins |= THERMO5_FAULT_CORE_UNDERFLOW;
        h->inject_fault_at = -1;
    }
    return 0;
}

static int committed(void *ctx, int packet, int which, int16_t c1)
{
    host_t *h = ctx;
    const int ok = h->mock.applied[1] == (uint32_t)(uint16_t)c1;
    printf("  check: packet %d %s commit C1=%d applied %s\n", packet,
           which ? "runtime" : "parked", c1, ok ? "OK" : "MISMATCH");
    h->mismatches += !ok;
    return 0;
}

static void log_line(void *ctx, const char *message)
{
    (void)ctx;
    printf("    %s\n", message);
}

int main(void)
{
    static host_t h;
    static const int16_t start[3] = {13000, 14000, 15000};
    static const int16_t update[3] = {17000, 18000, 19000};
    thermo5_dev_t dev;
    tx_report_t report;
    thermo5_hal_t hal;
    const tx_platform_t platform = {
        .ctx = &h, .source_ready = source_ready, .packet_tail = packet_tail,
        .committed = committed, .packet_done = NULL, .log = log_line,
    };
    tx_plan_t plan = {.packets = 3, .c1_start = start, .c1_update = update,
                      .check_reset_image = 1};
    int status;

    mock_reset(&h.mock);
    hal = mock_hal(&h.mock);
    h.inject_fault_at = 1;

    printf("tx_basic: run 3 packets\n");
    status = tx_run(&dev, &hal, &platform, &plan, &report);
    printf("tx_basic: status %d after %d packets, faults 0x%x\n", status,
           report.packets_done, (unsigned)report.faults);
    if (status != TX_E_FAULT || report.fault_packet != 1)
        return 1;

    printf("tx_basic: recover\n");
    if (tx_recover(&dev, &platform, &report) != TX_OK || h.mock.common_resets != 1 ||
        h.mock.coeff[0] != (uint32_t)(uint16_t)update[1])
        return 1;
    printf("  check: shadow C1 restored to the last committed value %d\n", update[1]);

    printf("tx_basic: resume with the remaining packet\n");
    plan.packets = 1;
    plan.c1_start = &start[2];
    plan.c1_update = &update[2];
    plan.check_reset_image = 0;   /* the shadow bank holds the restored bundle */
    status = tx_run(&dev, &hal, &platform, &plan, &report);
    printf("tx_basic: status %d, %d commit mismatches\n", status, h.mismatches);
    return status != TX_OK || h.mismatches != 0;
}
