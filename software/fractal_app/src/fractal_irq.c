#include "fractal_irq.h"
#include "interruption.h"
#include "mandelbrot.h"
#include "mb_interface.h"
#include "xil_io.h"
#include <xil_printf.h>

typedef struct {
    fractal_slot_t slots[FRACTAL_IRQ_MAX_COPROC];
    fractal_job_t queue[FRACTAL_IRQ_QUEUE_DEPTH];

    UINTPTR vram_base;
    timer_t *timer;

    volatile uint32_t num_slots;
    volatile uint32_t queue_head;
    volatile uint32_t queue_tail;
    volatile uint32_t queue_count;
    volatile uint32_t active_jobs;
    volatile uint32_t completed_jobs;
} fractal_irq_state_t;

static fractal_irq_state_t g_fractal_irq;
fractal_trace_t g_fractal_trace;

static void irq_lock(void) {
    microblaze_disable_interrupts();
}

static void irq_unlock(void) {
    microblaze_enable_interrupts();
}

void fractal_trace_reset(fractal_trace_t *trace) {
    trace->frame_ticks = 0;
    trace->submit_ticks = 0;
    trace->wait_ticks = 0;
    trace->isr_total_ticks = 0;
    trace->isr_max_ticks = 0;
    trace->isr_count = 0;
}

static void fractal_trace_add_isr_sample(uint32_t start, uint32_t stop) {
    uint32_t dt = timer_elapsedTicks(start, stop);

    g_fractal_trace.isr_total_ticks += dt;
    g_fractal_trace.isr_count++;

    if (dt > g_fractal_trace.isr_max_ticks) {
        g_fractal_trace.isr_max_ticks = dt;
    }
}

void fractal_trace_print(const fractal_trace_t *trace, timer_t *timer) {
    xil_printf("\r\n=== Frame trace ===\r\n");
    xil_printf("Frame total : %llu us\r\n", timer_ticksToUs(timer, trace->frame_ticks));
    xil_printf("Submit      : %llu us\r\n", timer_ticksToUs(timer, trace->submit_ticks));
    xil_printf("Wait/drain  : %llu us\r\n", timer_ticksToUs(timer, trace->wait_ticks));
    xil_printf("ISR total   : %llu us\r\n", timer_ticksToUs(timer, trace->isr_total_ticks));
    xil_printf("ISR max     : %llu us\r\n", timer_ticksToUs(timer, trace->isr_max_ticks));
    xil_printf("ISR count   : %lu\r\n", (unsigned long)trace->isr_count);
}

static void start_job(fractal_slot_t *slot, const fractal_job_t *job) {
    slot->job = *job;
    slot->busy = 1u;
    g_fractal_irq.active_jobs++;

    fractal_set_input(&slot->hw, job->x, job->y, job->iter);
    fractal_start(&slot->hw);
}

static int find_free_slot(void) {
    for (uint32_t i = 0; i < g_fractal_irq.num_slots; ++i) {
        if (g_fractal_irq.slots[i].busy == 0u) {
            return (int)i;
        }
    }
    return -1;
}

static int queue_push(const fractal_job_t *job) {
    if (g_fractal_irq.queue_count >= FRACTAL_IRQ_QUEUE_DEPTH) {
        return XST_FAILURE;
    }

    g_fractal_irq.queue[g_fractal_irq.queue_tail] = *job;
    g_fractal_irq.queue_tail = (g_fractal_irq.queue_tail + 1u) % FRACTAL_IRQ_QUEUE_DEPTH;
    g_fractal_irq.queue_count++;
    return XST_SUCCESS;
}

static int queue_pop(fractal_job_t *job) {
    if ((g_fractal_irq.queue_count == 0u) || (job == NULL)) {
        return XST_FAILURE;
    }

    *job = g_fractal_irq.queue[g_fractal_irq.queue_head];
    g_fractal_irq.queue_head = (g_fractal_irq.queue_head + 1u) % FRACTAL_IRQ_QUEUE_DEPTH;
    g_fractal_irq.queue_count--;
    return XST_SUCCESS;
}

static void fractal_done_isr(void *callback) {
    fractal_slot_t *slot = (fractal_slot_t *)callback;
    uint32_t t0 = timer_getTicks(g_fractal_irq.timer);

    uint32_t value = fractal_result(&slot->hw);
    fractal_ack(&slot->hw);

    Xil_Out32(g_fractal_irq.vram_base + (slot->job.pixel_index << 2), mandelbrot_color((int)value, (int)slot->job.iter));

    if (g_fractal_irq.active_jobs != 0u) {
        g_fractal_irq.active_jobs--;
    }
    g_fractal_irq.completed_jobs++;

    fractal_job_t next_job;
    if (queue_pop(&next_job) == XST_SUCCESS) {
        start_job(slot, &next_job);
    } else {
        slot->busy = 0u;
    }

    fractal_trace_add_isr_sample(t0, timer_getTicks(g_fractal_irq.timer));
}

int fractal_irq_init(const UINTPTR *bases, const uint16_t *irq_ids, uint32_t count, UINTPTR vram_base, timer_t *timer) {
    g_fractal_irq.num_slots = count;
    g_fractal_irq.vram_base = vram_base;
    g_fractal_irq.timer = timer;
    fractal_irq_reset();

    for (uint32_t i = 0; i < count; ++i) {
        fractal_slot_t *slot = &g_fractal_irq.slots[i];

        fractal_init(&slot->hw, bases[i]);
        slot->irq_id = irq_ids[i];
        slot->busy = 0u;
        fractal_ack(&slot->hw);

        if (interrupt_register(slot->irq_id, (XInterruptHandler)fractal_done_isr, slot) != XST_SUCCESS) {
            return XST_FAILURE;
        }

        interrupt_enable(slot->irq_id);
    }

    return XST_SUCCESS;
}

void fractal_irq_reset(void) {
    g_fractal_irq.queue_head = 0u;
    g_fractal_irq.queue_tail = 0u;
    g_fractal_irq.queue_count = 0u;
    g_fractal_irq.active_jobs = 0u;
    g_fractal_irq.completed_jobs = 0u;

    for (uint32_t i = 0; i < g_fractal_irq.num_slots; ++i) {
        g_fractal_irq.slots[i].busy = 0u;
        g_fractal_irq.slots[i].job.x = 0;
        g_fractal_irq.slots[i].job.y = 0;
        g_fractal_irq.slots[i].job.iter = 0u;
        g_fractal_irq.slots[i].job.pixel_index = 0u;
    }
}

int fractal_irq_submit(int32_t x, int32_t y, uint32_t iter, uint32_t pixel_index) {
    fractal_job_t job;
    job.x = x;
    job.y = y;
    job.iter = iter;
    job.pixel_index = pixel_index;

    while (1) {
        irq_lock();

        int slot_index = find_free_slot();
        if (slot_index >= 0) {
            start_job(&g_fractal_irq.slots[slot_index], &job);
            irq_unlock();
            return XST_SUCCESS;
        }

        if (queue_push(&job) == XST_SUCCESS) {
            irq_unlock();
            return XST_SUCCESS;
        }

        irq_unlock();
    }
}

void fractal_irq_wait_all(void) {
    while ((g_fractal_irq.active_jobs != 0u) || (g_fractal_irq.queue_count != 0u)) {
    }
}

uint32_t fractal_irq_completed(void) {
    return g_fractal_irq.completed_jobs;
}
