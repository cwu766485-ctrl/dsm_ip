/* Thermo5 AXI-Lite CSR map. Source of truth: docs/SPEC.md section 3 and
 * rtl/interface/axi_lite/thermo5_dpd_axi_lite_cfg.sv. */
#ifndef THERMO5_REGS_H
#define THERMO5_REGS_H

#define THERMO5_REG_CONTROL 0x00u
#define THERMO5_REG_STATUS  0x04u
#define THERMO5_REG_TAPS    0x08u
#define THERMO5_REG_IP_ID   0x0Cu
#define THERMO5_REG_COEFF   0x10u /* six 64-bit registers, low word first */

#define THERMO5_CONTROL_RUN    (1u << 0) /* RW */
#define THERMO5_CONTROL_COMMIT (1u << 1) /* WO, request trigger */

#define THERMO5_STATUS_BUSY       (1u << 0) /* RO */
#define THERMO5_STATUS_DONE       (1u << 1) /* W1C */
#define THERMO5_STATUS_ERROR      (1u << 2) /* W1C */
#define THERMO5_STATUS_RUN_ACTIVE (1u << 3) /* RO, synchronized */
#define THERMO5_STATUS_DRAINING   (1u << 4) /* RO, synchronized */

#define THERMO5_TAPS_MASK 0x7u
#define THERMO5_IP_ID_VALUE 0x54483501u /* "TH5\x01" */

/* Each 64-bit coefficient register packs four signed Q2.14 taps;
 * tap k occupies bits [16k+15:16k]. Product builds use tap 0 only. */
enum thermo5_coeff_index {
    THERMO5_C1_RE = 0, THERMO5_C1_IM, THERMO5_C3_RE,
    THERMO5_C3_IM, THERMO5_C5_RE, THERMO5_C5_IM, THERMO5_COEFF_COUNT
};
#define THERMO5_COEFF_LO(i) (THERMO5_REG_COEFF + 8u * (unsigned)(i))
#define THERMO5_COEFF_HI(i) (THERMO5_COEFF_LO(i) + 4u)
#define THERMO5_Q14_ONE 0x4000

/* AXI responses reported by the HAL. */
#define THERMO5_RESP_OKAY   0
#define THERMO5_RESP_SLVERR 2
#define THERMO5_RESP_DECERR 3

#endif
