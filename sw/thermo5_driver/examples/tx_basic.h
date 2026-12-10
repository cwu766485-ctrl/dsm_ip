/* Example application: bring-up, configuration, transmission, runtime
 * coefficient update, graceful stop and fault recovery, written against
 * docs/sw/THERMO5_PROGRAMMING_GUIDE.md and the public driver API only.
 *
 * The same code runs on the host (examples/tx_basic_host.c, register-level
 * mock) and in the UVM testbench (dpi/thermo5_dpi.c, real RTL through the
 * AXI-Lite agent). Only the platform callbacks differ. */
#ifndef TX_BASIC_H
#define TX_BASIC_H
#include <stdint.h>
#include "thermo5_drv.h"

#ifdef __cplusplus
extern "C" {
#endif

/* What the SoC must provide around the IP. Every callback returns 0 on
 * success; a non-zero value aborts the run with TX_E_PLATFORM. */
typedef struct tx_platform {
    void *ctx;
    /* Before every RUN=1: the stream source has data queued and will keep
     * TVALID high without gaps (guide sections 3 and 8). restart is 1 when
     * the device was stopped since the last reset. */
    int (*source_ready)(void *ctx, int packet, int restart);
    /* While transmitting: the source is close to the packet's TLAST, so the
     * application may request the graceful stop. */
    int (*packet_tail)(void *ctx, int packet);
    /* Optional (NULL allowed): trace points for test benches. */
    int (*committed)(void *ctx, int packet, int which, int16_t c1);
    int (*packet_done)(void *ctx, int packet);
    void (*log)(void *ctx, const char *message);
} tx_platform_t;

typedef struct tx_plan {
    int packets;
    const int16_t *c1_start;   /* C1 tap 0 committed before each packet */
    const int16_t *c1_update;  /* C1 tap 0 committed while each packet runs */
    int check_reset_image;     /* require the reset image at init */
} tx_plan_t;

typedef struct tx_report {
    int packets_done;
    uint32_t faults;           /* THERMO5_FAULT_* seen after the last packet */
    int fault_packet;          /* first packet after which a fault was seen, or -1 */
    int last_rc;               /* last driver return code that stopped the run */
    int bus_errors;            /* THERMO5_E_BUS results absorbed by retries */
} tx_report_t;

enum {
    TX_OK = 0,
    TX_E_DRIVER = 1,           /* a driver call failed: see report.last_rc */
    TX_E_FAULT = 2,            /* a fault pin is set: call tx_recover() */
    TX_E_PLATFORM = 3
};

/* Run plan->packets packets. Stops at the first fault pin or error. A bus
 * error (THERMO5_E_BUS) is retried up to TX_BUS_RETRIES times per step:
 * thermo5_resync() first, then the step again unless it already took
 * effect (guide section 11). */
#define TX_BUS_RETRIES 4
int tx_run(thermo5_dev_t *dev, const thermo5_hal_t *hal, const tx_platform_t *platform,
           const tx_plan_t *plan, tx_report_t *report);

/* The application's recovery handler: common reset, re-init and restore of
 * the last committed configuration (thermo5_recover), then a check that the
 * fault pins are clear. */
int tx_recover(thermo5_dev_t *dev, const tx_platform_t *platform, tx_report_t *report);

#ifdef __cplusplus
}
#endif

#endif
