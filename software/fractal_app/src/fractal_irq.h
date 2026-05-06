#ifndef FRACTAL_IRQ_H
#define FRACTAL_IRQ_H

#include "fractal.h"
#include "timer.h"
#include "xstatus.h"
#include <stdint.h>

#define FRACTAL_IRQ_MAX_COPROC   10
#define FRACTAL_IRQ_QUEUE_DEPTH  128

#define FRACTAL_0_INTERRUPT_ID 3
#define FRACTAL_1_INTERRUPT_ID 4
#define FRACTAL_2_INTERRUPT_ID 5
#define FRACTAL_3_INTERRUPT_ID 6
#define FRACTAL_4_INTERRUPT_ID 7
#define FRACTAL_5_INTERRUPT_ID 8
#define FRACTAL_6_INTERRUPT_ID 9
#define FRACTAL_7_INTERRUPT_ID 10
#define FRACTAL_8_INTERRUPT_ID 11
#define FRACTAL_9_INTERRUPT_ID 12

typedef struct {
    int32_t x;
    int32_t y;
    uint32_t iter;
    uint32_t pixel_index;
} fractal_job_t;

typedef struct {
    uint32_t isr_count;

    uint32_t isr_total_ticks;
    uint32_t isr_max_ticks;

    uint32_t read_total_ticks;
    uint32_t read_max_ticks;

    uint32_t color_total_ticks;
    uint32_t color_max_ticks;

    uint32_t write_total_ticks;
    uint32_t write_max_ticks;
} fractal_slot_trace_t;

typedef struct {
    fractal_t hw;
    uint16_t irq_id;
    uint8_t busy;
    fractal_job_t job;
    fractal_slot_trace_t trace;
} fractal_slot_t;

typedef struct {
    uint32_t frame_ticks;
    uint32_t submit_ticks;
    uint32_t submit_row_worst;
    uint32_t wait_ticks;

    uint32_t sched_total_ticks;
    uint32_t sched_max_ticks;
    uint32_t sched_count;
    uint32_t sched_spin_count;
} fractal_trace_t;

int fractal_irq_init(const UINTPTR *bases, const uint16_t *irq_ids, uint32_t count, UINTPTR vram_base, timer_t *timer);

void trace_add(uint32_t *total, uint32_t *max, uint32_t dt);

void fractal_irq_reset(void);
int fractal_irq_submit(int32_t x, int32_t y, uint32_t iter, uint32_t pixel_index);
void fractal_irq_wait_all(void);
uint32_t fractal_irq_completed(void);
fractal_slot_t *fractal_irq_get_slot0(void);
UINTPTR fractal_irq_get_vram_base(void);

void fractal_trace_reset(fractal_trace_t *trace);
void fractal_trace_print(const fractal_trace_t *trace, timer_t *timer);

extern fractal_trace_t g_fractal_trace;

#endif