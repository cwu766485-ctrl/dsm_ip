/* Hardware abstraction used by the Thermo5 driver. A SoC port maps these to
 * volatile MMIO accesses and a bus-fault handler; the UVM build maps them to
 * DPI-C exported tasks that drive the real AXI-Lite agent. */
#ifndef THERMO5_HAL_H
#define THERMO5_HAL_H
#include <stdint.h>

typedef struct thermo5_hal {
    void *ctx;
    /* Return the AXI response (THERMO5_RESP_*). */
    int (*write32)(void *ctx, uint32_t offset, uint32_t value);
    int (*read32)(void *ctx, uint32_t offset, uint32_t *value);
    /* Wait for approximately the given number of AXI-Lite clock cycles. */
    void (*wait_cycles)(void *ctx, uint32_t cycles);
} thermo5_hal_t;

#endif
