/* Hardware abstraction used by the Thermo5 driver. A SoC port maps these to
 * volatile MMIO accesses and a bus-fault handler; the UVM build maps them to
 * DPI-C exported tasks that drive the real AXI-Lite agent.
 *
 * Use 32-bit accesses only. Every register is 32 bits wide and the driver
 * never relies on byte or halfword accesses, so CPU endianness does not
 * matter. */
#ifndef THERMO5_HAL_H
#define THERMO5_HAL_H
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* SoC-level sticky fault pins reported by read_faults(). They are not CSR
 * bits: only the common reset clears them (SPEC section 2). */
#define THERMO5_FAULT_CORE_UNDERFLOW (1u << 0) /* core_underflow */
#define THERMO5_FAULT_CORE_PROTOCOL  (1u << 1) /* core_protocol_error */
#define THERMO5_FAULT_RF_STREAM      (1u << 2) /* rf_stream_fault (ASIC top only) */

typedef struct thermo5_hal {
    void *ctx;
    /* Return the AXI response (THERMO5_RESP_*). */
    int (*write32)(void *ctx, uint32_t offset, uint32_t value);
    int (*read32)(void *ctx, uint32_t offset, uint32_t *value);
    /* Wait for approximately the given number of AXI-Lite clock cycles. */
    void (*wait_cycles)(void *ctx, uint32_t cycles);
    /* Optional (may be NULL). Read the SoC fault pins as THERMO5_FAULT_*
     * bits, for example from a GPIO or interrupt-status register. Return 0
     * on success. */
    int (*read_faults)(void *ctx, uint32_t *faults);
    /* Optional (may be NULL). Assert the common reset of all three Thermo5
     * domains (s_axil_aresetn, s_axis_aresetn, core_aresetn) together,
     * release it, and return 0 once the device can be accessed again. */
    int (*common_reset)(void *ctx);
} thermo5_hal_t;

#ifdef __cplusplus
}
#endif

#endif
