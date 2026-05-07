#include "fractal_irq.h"
#include "interruption.h"
#include "mandelbrot.h"
#include "mb_interface.h"
#include "xil_io.h"
#include "uart.h"
#include "config.h"

typedef struct {
    fractal_slot_t slots[FRACTAL_IRQ_MAX_COPROC];
    fractal_job_t queue[FRACTAL_IRQ_QUEUE_DEPTH];

    UINTPTR vram_base;
    timer_t *timer;

    volatile uint32_t max_slots;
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

void trace_add(uint32_t *total, uint32_t *max, uint32_t dt) {
    *total += dt;

    if (dt > *max) {
        *max = dt;
    }
}

void fractal_trace_reset(fractal_trace_t *trace) {
    trace->frame_ticks = 0;
    trace->submit_ticks = 0;
    trace->submit_row_worst = 0;
    trace->wait_ticks = 0;
    trace->sched_total_ticks = 0;
    trace->sched_max_ticks = 0;
    trace->sched_count = 0;
    trace->sched_spin_count = 0;

    for (uint32_t i = 0; i < g_fractal_irq.num_slots; ++i) {
        fractal_slot_trace_t *t = &g_fractal_irq.slots[i].trace;

        t->isr_count = 0;
        t->isr_total_ticks = 0;
        t->isr_max_ticks = 0;

        t->read_total_ticks = 0;
        t->read_max_ticks = 0;

        t->color_total_ticks = 0;
        t->color_max_ticks = 0;

        t->write_total_ticks = 0;
        t->write_max_ticks = 0;
    }
}

static inline void print_m(const char *label, uint32_t ticks, timer_t *timer) {
    uart_printf(
        "%s: %d ticks / %dus\r\n",
        label,
        ticks,
        (uint32_t)timer_ticksToUs(timer, ticks)
    );
}

static inline void print_am(
    const char *label,
    uint32_t total,
    uint32_t max,
    uint32_t count,
    timer_t *timer
) {
    if (count == 0u) {
        uart_printf("%s: no samples\r\n", label);
        return;
    }

    uint32_t avg = total / count;

    uart_printf(
        "%s: avg %d ticks / %dus  max %d ticks / %dus\r\n",
        label,
        avg,
        (uint32_t)timer_ticksToUs(timer, avg),
        max,
        (uint32_t)timer_ticksToUs(timer, max)
    );
}

static inline void print_part(
    const char *label,
    uint32_t part,
    uint32_t total,
    timer_t *timer
) {
    uint32_t pct = (total > 0u)
        ? (uint32_t)((uint64_t)part * 100u / total)
        : 0u;

    uart_printf(
        "%s: %d%% / %dus\r\n",
        label,
        pct,
        (uint32_t)timer_ticksToUs(timer, part)
    );
}

void fractal_trace_print(const fractal_trace_t *trace, timer_t *timer) {
    uart_printf("\r\n=== Frame trace ===\r\n");
    uart_printf("Coprocesseurs actifs: %d\r\n", g_fractal_irq.num_slots);
    uart_printf(
        "1us = %d ticks\r\n",
        (uint32_t)((uint64_t)timer->clock_hz / 1000000u)
    );

    print_m("Frame total      ", trace->frame_ticks, timer);
    print_m("  Submit         ", trace->submit_ticks, timer);
    print_m("  Submit row max ", trace->submit_row_worst, timer);
    print_m("  Wait           ", trace->wait_ticks, timer);

    uart_printf(
        "\r\n--- Scheduler (%d calls, %d spins) ---\r\n",
        trace->sched_count,
        trace->sched_spin_count
    );

    print_m("  Total  ", trace->sched_total_ticks, timer);

    if (trace->sched_count > 0u) {
        print_am(
            "  Per call",
            trace->sched_total_ticks,
            trace->sched_max_ticks,
            trace->sched_count,
            timer
        );
    }

    for (uint32_t i = 0; i < g_fractal_irq.num_slots; ++i) {
        const fractal_slot_trace_t *t = &g_fractal_irq.slots[i].trace;

        uart_printf("\r\n--- Coproc %d (%d ISR) ---\r\n", i, t->isr_count);

        if (t->isr_count == 0u) {
            uart_printf("  (no jobs)\r\n");
            continue;
        }

        print_m("  ISR total ", t->isr_total_ticks, timer);
        print_m("  ISR max   ", t->isr_max_ticks, timer);

        print_am(
            "  Read+Ack  ",
            t->read_total_ticks,
            t->read_max_ticks,
            t->isr_count,
            timer
        );

        print_am(
            "  Color     ",
            t->color_total_ticks,
            t->color_max_ticks,
            t->isr_count,
            timer
        );

        print_am(
            "  FB write  ",
            t->write_total_ticks,
            t->write_max_ticks,
            t->isr_count,
            timer
        );

        uart_printf("  -- Proportions --\r\n");

        print_part(
            "  Read+Ack  ",
            t->read_total_ticks,
            t->isr_total_ticks,
            timer
        );

        print_part(
            "  Color     ",
            t->color_total_ticks,
            t->isr_total_ticks,
            timer
        );

        print_part(
            "  FB write  ",
            t->write_total_ticks,
            t->isr_total_ticks,
            timer
        );

        uint32_t accounted =
            t->read_total_ticks +
            t->color_total_ticks +
            t->write_total_ticks;

        if (t->isr_total_ticks >= accounted) {
            print_part(
                "  Other     ",
                t->isr_total_ticks - accounted,
                t->isr_total_ticks,
                timer
            );
        } else {
            uart_printf("  Other     : overflow/accounting error\r\n");
        }
    }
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
    g_fractal_irq.queue_tail =
        (g_fractal_irq.queue_tail + 1u) % FRACTAL_IRQ_QUEUE_DEPTH;

    g_fractal_irq.queue_count++;

    return XST_SUCCESS;
}

static int queue_pop(fractal_job_t *job) {
    if ((g_fractal_irq.queue_count == 0u) || (job == NULL)) {
        return XST_FAILURE;
    }

    *job = g_fractal_irq.queue[g_fractal_irq.queue_head];
    g_fractal_irq.queue_head =
        (g_fractal_irq.queue_head + 1u) % FRACTAL_IRQ_QUEUE_DEPTH;

    g_fractal_irq.queue_count--;

    return XST_SUCCESS;
}

static void fractal_done_isr(void *callback) {
    fractal_slot_t *slot = (fractal_slot_t *)callback;

    uint32_t t0;
    uint32_t t1;
    uint32_t t2;
    uint32_t t3;
    uint32_t t4;

#if USE_COLOR_CPU
    t0 = timer_getTicks(g_fractal_irq.timer);

    uint32_t value = fractal_result(&slot->hw);
    fractal_ack(&slot->hw);

    t1 = timer_getTicks(g_fractal_irq.timer);

    uint32_t color = mandelbrot_color((int)value, (int)slot->job.iter);

    t2 = timer_getTicks(g_fractal_irq.timer);

#elif USE_COLOR_COPRO
    t0 = timer_getTicks(g_fractal_irq.timer);

    uint32_t color = fractal_color(&slot->hw);

    t1 = timer_getTicks(g_fractal_irq.timer);

    fractal_ack(&slot->hw);

    t2 = timer_getTicks(g_fractal_irq.timer);
#else
    #error "Il faut definir USE_COLOR_CPU ou USE_COLOR_COPRO."
#endif

    Xil_Out32(
        g_fractal_irq.vram_base + (slot->job.pixel_index << 2),
        color
    );

    t3 = timer_getTicks(g_fractal_irq.timer);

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

    t4 = timer_getTicks(g_fractal_irq.timer);

    fractal_slot_trace_t *tr = &slot->trace;

#if USE_COLOR_CPU
    trace_add(
        &tr->read_total_ticks,
        &tr->read_max_ticks,
        timer_elapsedTicks(t0, t1)
    );

    trace_add(
        &tr->color_total_ticks,
        &tr->color_max_ticks,
        timer_elapsedTicks(t1, t2)
    );

    trace_add(
        &tr->write_total_ticks,
        &tr->write_max_ticks,
        timer_elapsedTicks(t2, t3)
    );
#elif USE_COLOR_COPRO
    trace_add(
        &tr->read_total_ticks,
        &tr->read_max_ticks,
        timer_elapsedTicks(t1, t2)
    );

    trace_add(
        &tr->color_total_ticks,
        &tr->color_max_ticks,
        timer_elapsedTicks(t0, t1)
    );

    trace_add(
        &tr->write_total_ticks,
        &tr->write_max_ticks,
        timer_elapsedTicks(t2, t3)
    );
#endif

    trace_add(
        &tr->isr_total_ticks,
        &tr->isr_max_ticks,
        timer_elapsedTicks(t0, t4)
    );

    tr->isr_count++;
}

int fractal_irq_init(
    const UINTPTR *bases,
    const uint16_t *irq_ids,
    uint32_t count,
    UINTPTR vram_base,
    timer_t *timer
) {
#if USE_CPU
    g_fractal_irq.max_slots = 1u;
    g_fractal_irq.num_slots = 1u;
#else
    if ((bases == NULL) || (irq_ids == NULL) || (timer == NULL)) {
        return XST_FAILURE;
    }

    if ((count == 0u) || (count > FRACTAL_IRQ_MAX_COPROC)) {
        return XST_FAILURE;
    }

    g_fractal_irq.max_slots = count;
    g_fractal_irq.num_slots = count;
#endif

    g_fractal_irq.vram_base = vram_base;
    g_fractal_irq.timer = timer;

    fractal_irq_reset();

#if !USE_CPU
    for (uint32_t i = 0; i < count; ++i) {
        fractal_slot_t *slot = &g_fractal_irq.slots[i];

        fractal_init(&slot->hw, bases[i]);

        slot->irq_id = irq_ids[i];
        slot->busy = 0u;

        fractal_ack(&slot->hw);

        if (
            interrupt_register(
                slot->irq_id,
                (XInterruptHandler)fractal_done_isr,
                slot
            ) != XST_SUCCESS
        ) {
            return XST_FAILURE;
        }

        interrupt_enable(slot->irq_id);
    }
#endif

    return XST_SUCCESS;
}

int fractal_irq_set_active_count(uint32_t count) {
#if USE_CPU
    if (count != 1u) {
        return XST_FAILURE;
    }

    return XST_SUCCESS;
#else
    if ((count == 0u) || (count > g_fractal_irq.max_slots)) {
        return XST_FAILURE;
    }

    irq_lock();

    /*
     * On ne change pas le nombre de coprocesseurs actifs
     * pendant qu'un rendu est en cours.
     */
    if (
        (g_fractal_irq.active_jobs != 0u) ||
        (g_fractal_irq.queue_count != 0u)
    ) {
        irq_unlock();
        return XST_FAILURE;
    }

    g_fractal_irq.num_slots = count;

    g_fractal_irq.queue_head = 0u;
    g_fractal_irq.queue_tail = 0u;
    g_fractal_irq.queue_count = 0u;
    g_fractal_irq.active_jobs = 0u;
    g_fractal_irq.completed_jobs = 0u;

    /*
     * On remet tous les slots à l'état libre, y compris ceux qui
     * deviennent inactifs. Les IRQ restent enregistrées, mais aucun job
     * ne sera soumis aux slots >= num_slots.
     */
    for (uint32_t i = 0; i < g_fractal_irq.max_slots; ++i) {
        g_fractal_irq.slots[i].busy = 0u;
        g_fractal_irq.slots[i].job.x = 0;
        g_fractal_irq.slots[i].job.y = 0;
        g_fractal_irq.slots[i].job.iter = 0u;
        g_fractal_irq.slots[i].job.pixel_index = 0u;
    }

    irq_unlock();

    return XST_SUCCESS;
#endif
}

void fractal_irq_reset(void) {
    g_fractal_irq.queue_head = 0u;
    g_fractal_irq.queue_tail = 0u;
    g_fractal_irq.queue_count = 0u;
    g_fractal_irq.active_jobs = 0u;
    g_fractal_irq.completed_jobs = 0u;

    for (uint32_t i = 0; i < g_fractal_irq.max_slots; ++i) {
        g_fractal_irq.slots[i].busy = 0u;
        g_fractal_irq.slots[i].job.x = 0;
        g_fractal_irq.slots[i].job.y = 0;
        g_fractal_irq.slots[i].job.iter = 0u;
        g_fractal_irq.slots[i].job.pixel_index = 0u;
    }
}

int fractal_irq_submit(
    int32_t x,
    int32_t y,
    uint32_t iter,
    uint32_t pixel_index
) {
    fractal_job_t job = {
        x,
        y,
        iter,
        pixel_index
    };

    uint32_t t0 = timer_getTicks(g_fractal_irq.timer);
    uint32_t spins = 0u;

    while (1) {
        irq_lock();

        int slot_index = find_free_slot();

        if (slot_index >= 0) {
            start_job(&g_fractal_irq.slots[slot_index], &job);

            irq_unlock();

            uint32_t dt = timer_elapsedTicks(
                t0,
                timer_getTicks(g_fractal_irq.timer)
            );

            trace_add(
                &g_fractal_trace.sched_total_ticks,
                &g_fractal_trace.sched_max_ticks,
                dt
            );

            g_fractal_trace.sched_count++;
            g_fractal_trace.sched_spin_count += spins;

            return XST_SUCCESS;
        }

        if (queue_push(&job) == XST_SUCCESS) {
            irq_unlock();

            uint32_t dt = timer_elapsedTicks(
                t0,
                timer_getTicks(g_fractal_irq.timer)
            );

            trace_add(
                &g_fractal_trace.sched_total_ticks,
                &g_fractal_trace.sched_max_ticks,
                dt
            );

            g_fractal_trace.sched_count++;
            g_fractal_trace.sched_spin_count += spins;

            return XST_SUCCESS;
        }

        irq_unlock();

        spins++;
    }
}

void fractal_irq_wait_all(void) {
    while (
        (g_fractal_irq.active_jobs != 0u) ||
        (g_fractal_irq.queue_count != 0u)
    ) {
        ;
    }
}

uint32_t fractal_irq_completed(void) {
    return g_fractal_irq.completed_jobs;
}

fractal_slot_t *fractal_irq_get_slot0(void) {
    return &g_fractal_irq.slots[0];
}

UINTPTR fractal_irq_get_vram_base(void) {
    return g_fractal_irq.vram_base;
}