/* Reuse the released board HAL and the shipped tx_run example. */
#define main gate2_frozen_main
#include "../gate2/fw/main.c"
#undef main

int main(void)
{
    static const int16_t start[] = {16384, 15744};
    static const int16_t update[] = {14336, 15360};
    struct gate2_context ctx = {0};
    thermo5_dev_t dev = {0};
    tx_report_t report = {0};
    const thermo5_hal_t hal = {
        .ctx = &ctx, .write32 = write_dsm, .read32 = read_dsm,
        .wait_cycles = wait_cycles, .read_faults = read_faults,
        .common_reset = common_reset
    };
    const tx_platform_t platform = {
        .ctx = &ctx, .source_ready = prepare_packet, .packet_tail = packet_tail,
        .packet_done = packet_done
    };
    const tx_plan_t plan = {
        .packets = 2, .c1_start = start, .c1_update = update,
        .check_reset_image = 1
    };
    uint32_t faults = 0;
    if (rd(GATE2_BOARD_BASE, GATE2_ID) != GATE2_ID_VALUE || common_reset(&ctx))
        return 1;

    /* The next Frame Start is 8.192 us away. Both UART and printf formatting
     * stay outside this control interval; packet_done runs after drain. */
    int result = tx_run(&dev, &hal, &platform, &plan, &report);
    int fault_rc = read_faults(&ctx, &faults);
    if (result != TX_OK || report.packets_done != 2 || fault_rc || faults) {
        xil_printf("Gate 2 tx_run failed %d last_rc %d with faults %08x\r\n",
                   result, report.last_rc, faults);
        (void)common_reset(&ctx);
        return 1;
    }
    xil_printf("tx_basic: thermo5_get_faults(dev, &faults) -> OK\r\n");
    return 0;
}
