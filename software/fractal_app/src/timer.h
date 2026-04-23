#ifndef TIMER_H
#define TIMER_H

#include "xil_types.h"
#include "xtmrctr.h"
#include "xstatus.h"
#include <stdint.h>

typedef struct {
    XTmrCtr instance;
    uint32_t clock_hz;
    uint8_t counter_number;
} timer_t;

static inline int timer_init(timer_t *timer, UINTPTR base_address, uint32_t clock_hz, uint8_t counter_number) {
    int status;

    if ((timer == NULL) || (counter_number > 1u) || (clock_hz == 0u)) {
        return XST_INVALID_PARAM;
    }

    status = XTmrCtr_Initialize(&timer->instance, base_address);
    if (status != XST_SUCCESS) {
        return status;
    }

    timer->clock_hz = clock_hz;
    timer->counter_number = counter_number;

    XTmrCtr_SetOptions(&timer->instance, timer->counter_number, 0u);
    XTmrCtr_Reset(&timer->instance, timer->counter_number);
    XTmrCtr_Start(&timer->instance, timer->counter_number);

    return XST_SUCCESS;
}

static inline void timer_reset(timer_t *timer) {
    XTmrCtr_Reset(&timer->instance, timer->counter_number);
}

static inline void timer_start(timer_t *timer) {
    XTmrCtr_Start(&timer->instance, timer->counter_number);
}

static inline void timer_stop(timer_t *timer) {
    XTmrCtr_Stop(&timer->instance, timer->counter_number);
}

static inline uint32_t timer_getTicks(timer_t *timer) {
    return XTmrCtr_GetValue(&timer->instance, timer->counter_number);
}

static inline uint32_t timer_elapsedTicks(uint32_t start, uint32_t stop) {
    return (uint32_t)(stop - start);
}

static inline uint64_t timer_ticksToUs(timer_t *timer, uint32_t ticks) {
    return ((uint64_t)ticks * 1000000) / (uint64_t)timer->clock_hz;
}

static inline uint64_t timer_ticksToNs(timer_t *timer, uint32_t ticks) {
    return ((uint64_t)ticks * 1000000000) / (uint64_t)timer->clock_hz;
}

#endif /* TIMER_H */