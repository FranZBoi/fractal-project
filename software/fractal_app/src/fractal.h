#ifndef FRACTAL_H
#define FRACTAL_H

#include "xil_io.h"
#include "xil_types.h"
#include <stdint.h>

typedef struct {
    UINTPTR base;
} fractal_t;

// Register offsets
#define FRACTAL_X_OFFSET       0x00u
#define FRACTAL_Y_OFFSET       0x04u
#define FRACTAL_ITER_OFFSET    0x08u
#define FRACTAL_RESULT_OFFSET  0x0Cu
#define FRACTAL_STATUS_OFFSET  0x10u
#define FRACTAL_CMD_OFFSET     0x14u
#define FRACTAL_COLOR_OFFSET   0x18u

// STATUS bits
#define FRACTAL_STATUS_BUSY        0x01u
#define FRACTAL_STATUS_DONE        0x02u
#define FRACTAL_STATUS_IRQ_PENDING 0x04u
#define FRACTAL_STATUS_IRQ_ENABLE  0x08u

// COMMAND bits
#define FRACTAL_CMD_START       0x01u
#define FRACTAL_CMD_IRQ_ENABLE  0x02u
#define FRACTAL_CMD_CLEAR_DONE  0x04u

static inline void fractal_init(fractal_t *f, UINTPTR base) {
    f->base = base;
}

static inline void fractal_set_input(fractal_t *f, int32_t x, int32_t y, uint32_t iter) {
    Xil_Out32(f->base + FRACTAL_X_OFFSET, (uint32_t)x);
    Xil_Out32(f->base + FRACTAL_Y_OFFSET, (uint32_t)y);
    Xil_Out32(f->base + FRACTAL_ITER_OFFSET, iter);
}

static inline void fractal_start(fractal_t *f) {
    Xil_Out32(f->base + FRACTAL_CMD_OFFSET, FRACTAL_CMD_START | FRACTAL_CMD_IRQ_ENABLE);
}

static inline uint32_t fractal_result(const fractal_t *f) {
    return Xil_In32(f->base + FRACTAL_RESULT_OFFSET);
}

static inline uint32_t fractal_color(const fractal_t *f) {
    return Xil_In32(f->base + FRACTAL_COLOR_OFFSET);
}

static inline void fractal_ack(fractal_t *f) {
    Xil_Out32(f->base + FRACTAL_CMD_OFFSET, FRACTAL_CMD_CLEAR_DONE | FRACTAL_CMD_IRQ_ENABLE);
}

#endif /* FRACTAL_H */
