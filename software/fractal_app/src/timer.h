#ifndef PERF_TIMER_H
#define PERF_TIMER_H

#include "xil_types.h"
#include "xtmrctr.h"
#include <stdint.h>

typedef struct {
    XTmrCtr instance;
    uint32_t clock_hz;
    uint8_t counter_number;
} timer_t;

int timer_init(timer_t *timer, UINTPTR base_address, uint32_t clock_hz, uint8_t counter_number);
void timer_reset_and_start(timer_t *timer);
void timer_start(timer_t *timer);
void timer_stop(timer_t *timer);
uint32_t timer_getTicks(timer_t *timer);
uint32_t timer_elapsedTicks(uint32_t start, uint32_t stop);
uint64_t timer_ticksToUs(timer_t *timer, uint32_t ticks);
uint64_t timer_ticksToNs(timer_t *timer, uint32_t ticks);

#endif /* PERF_TIMER_H */
