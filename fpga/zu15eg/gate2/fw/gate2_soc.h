#ifndef THERMO5_GATE2_SOC_H
#define THERMO5_GATE2_SOC_H

#include <stdint.h>

#define GATE2_DSM_BASE   UINT32_C(0xa0000000)
#define GATE2_BOARD_BASE UINT32_C(0xa0010000)
#define GATE2_DMA_BASE   UINT32_C(0xa0020000)

enum gate2_register {
    GATE2_ID = 0x00, GATE2_FAULTS = 0x04, GATE2_RESET_EPOCH = 0x08,
    GATE2_INPUT_BEATS = 0x0c, GATE2_OUTPUT_WORDS = 0x10, GATE2_STATUS = 0x14,
    GATE2_SOURCE = 0x18, GATE2_RESET = 0x1c, GATE2_CAPTURE_COUNT = 0x20,
    GATE2_CAPTURE_ADDR = 0x24, GATE2_CAPTURE_DATA = 0x40
};
#define GATE2_ID_VALUE UINT32_C(0x47415432)
#define GATE2_READY 1u
#define GATE2_STAGED 2u
#define GATE2_BAD_PACKET (1u << 3)
#define GATE2_DMA_FAULT (1u << 4)
#define GATE2_RELEASE 1u

/* One descriptor is a multiple of four full 64-byte beats. */
typedef struct gate2_beat {
    uint16_t i[14];
    uint16_t q[14];
    uint16_t gain;
    uint16_t frame_start;
    uint16_t reserved[2];
} gate2_beat_t;
typedef char gate2_beat_size[(sizeof(gate2_beat_t) == 64) ? 1 : -1];

#endif
