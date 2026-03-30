#include "fractal.h"

void fractal_init(fractal_t *instance, UINTPTR baseAddress) {
    if (instance == NULL) {
        return;
    }

    instance->baseAddress = baseAddress;
}

void fractal_writeReg(fractal_t *instance, uint32_t offset, uint32_t value) {
    Xil_Out32(instance->baseAddress + offset, value);
}

uint32_t fractal_readReg(fractal_t *instance, uint32_t offset) {
    return Xil_In32(instance->baseAddress + offset);
}

void fractal_setInput(fractal_t *instance, int32_t x, int32_t y, uint32_t iter) {
    fractal_writeReg(instance, FRACTAL_COPROCESSOR_X_OFFSET, (uint32_t)x);
    fractal_writeReg(instance, FRACTAL_COPROCESSOR_Y_OFFSET, (uint32_t)y);
    fractal_writeReg(instance, FRACTAL_COPROCESSOR_ITER_OFFSET, iter);
}

void fractal_start(fractal_t *instance, int enableIrq) {
    uint32_t command = FRACTAL_COMMAND_START_MASK;

    if (enableIrq) {
        command |= FRACTAL_COMMAND_IRQ_ENABLE_MASK;
    }

    fractal_writeReg(instance, FRACTAL_COPROCESSOR_COMMAND_OFFSET, command);
}

void fractal_clearDone(fractal_t *instance) {
    fractal_writeReg(instance, FRACTAL_COPROCESSOR_COMMAND_OFFSET, FRACTAL_COMMAND_CLEAR_DONE_MASK | FRACTAL_COMMAND_IRQ_ENABLE_MASK);
}

uint32_t fractal_getStatus(fractal_t *instance) {
    return fractal_readReg(instance, FRACTAL_COPROCESSOR_STATUS_OFFSET);
}

uint32_t fractal_getResult(fractal_t *instance) {
    return fractal_readReg(instance, FRACTAL_COPROCESSOR_RESULT_OFFSET);
}

int fractal_isBusy(fractal_t *instance) {
    return (fractal_getStatus(instance) & FRACTAL_STATUS_BUSY_MASK) != 0;
}

int fractal_isDone(fractal_t *instance) {
    return (fractal_getStatus(instance) & FRACTAL_STATUS_DONE_MASK) != 0;
}

int fractal_isIrqPending(fractal_t *instance) {
    return (fractal_getStatus(instance) & FRACTAL_STATUS_IRQ_PENDING_MASK) != 0;
}
