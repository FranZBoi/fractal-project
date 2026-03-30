#ifndef FRACTAL_COPROCESSOR_H
#define FRACTAL_COPROCESSOR_H

#include "xil_io.h"
#include "xil_types.h"
#include <stdint.h>

#define FRACTAL_INTERRUPT_ID 2

typedef struct {
    UINTPTR baseAddress;
} fractal_t;

// Register offsets
#define FRACTAL_COPROCESSOR_X_OFFSET 0x00
#define FRACTAL_COPROCESSOR_Y_OFFSET 0x04
#define FRACTAL_COPROCESSOR_ITER_OFFSET 0x08
#define FRACTAL_COPROCESSOR_RESULT_OFFSET 0x0C
#define FRACTAL_COPROCESSOR_STATUS_OFFSET 0x10
#define FRACTAL_COPROCESSOR_COMMAND_OFFSET 0x14

// STATUS register bits
#define FRACTAL_STATUS_BUSY_MASK 0x01
#define FRACTAL_STATUS_DONE_MASK 0x02
#define FRACTAL_STATUS_IRQ_PENDING_MASK 0x04
#define FRACTAL_STATUS_IRQ_ENABLE_MASK 0x08

// COMMAND register bits
#define FRACTAL_COMMAND_START_MASK 0x01
#define FRACTAL_COMMAND_IRQ_ENABLE_MASK 0x02
#define FRACTAL_COMMAND_CLEAR_DONE_MASK 0x04

void fractal_init(fractal_t *instance, UINTPTR baseAddress);
void fractal_writeReg(fractal_t *instance, uint32_t offset, uint32_t value);
uint32_t fractal_readReg(fractal_t *instance, uint32_t offset);
void fractal_setInput(fractal_t *instance, int32_t x, int32_t y, uint32_t iter);
void fractal_start(fractal_t *instance, int enableIrq);
void fractal_clearDone(fractal_t *instance);
uint32_t fractal_getStatus(fractal_t *instance);
uint32_t fractal_getResult(fractal_t *instance);
int fractal_isBusy(fractal_t *instance);
int fractal_isDone(fractal_t *instance);
int fractal_isIrqPending(fractal_t *instance);

#endif /* FRACTAL_COPROCESSOR_H */
