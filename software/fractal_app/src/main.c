#include "xstatus.h"
#include <stdint.h>
#include <xil_printf.h>
#include "mandelbrot.h"
#include "uart.h"
#include "interruption.h"
#include "timer.h"
#include "fractal.h"
#include "view_presets.h"

static fractal_t fractal;
static timer_t timer;

static volatile int frac_done = 0;
static volatile uint32_t frac_stop = 0;
static volatile uint32_t frac_result = 0;

static uint32_t frame_start = 0;

#define COUNTER_PRINT 10000
static uint32_t counter = 0;
static uint32_t sum_ticks = 0;

static volatile fractal_function current_function;

static void fractalIsr(void *CallbackRef) {
    fractal_t *instance = (fractal_t *)CallbackRef;

    frac_stop = timer_getTicks(&timer);
    frac_result = fractal_getResult(instance);

    fractal_clearDone(instance);

    frac_done = 1;
}

static int apply_zoom(int32_t *re_min, int32_t *re_max, int32_t *im_min, int32_t *im_max, int num, int den) {
    int64_t center_re = ((int64_t)*re_min + *re_max) / 2;
    int64_t center_im = ((int64_t)*im_min + *im_max) / 2;
    int64_t re_span   = (int64_t)*re_max - *re_min;

    int64_t new_re_span = (re_span * num) / den;
    int64_t new_im_span = (new_re_span * H) / W;

    if (new_re_span < W || new_im_span < H) {
        uart_puts("Precision Q29 max atteinte\r\n");
        return 0;
    }

    int64_t re_half = new_re_span / 2;
    int64_t im_half = new_im_span / 2;

    int64_t new_re_min = center_re - re_half;
    int64_t new_re_max = center_re + re_half;
    int64_t new_im_min = center_im - im_half;
    int64_t new_im_max = center_im + im_half;

    if (new_re_min < INT32_MIN || new_re_max > INT32_MAX ||
        new_im_min < INT32_MIN || new_im_max > INT32_MAX) {
        uart_puts("Dézoom Q29 max atteint\r\n");
        return 0;
    }

    *re_min = (int32_t)new_re_min;
    *re_max = (int32_t)new_re_max;
    *im_min = (int32_t)new_im_min;
    *im_max = (int32_t)new_im_max;
    return 1;
}

int32_t frac_c(int32_t cx, int32_t cy, uint32_t iter) {
    
    uint32_t start = timer_getTicks(&timer);

    uint32_t result = mandelbrot_fractal(cx, cy, iter);
    
    uint32_t stop = timer_getTicks(&timer);

    uint32_t elapsed_ticks = timer_elapsedTicks(start, stop);
    sum_ticks += elapsed_ticks;
    counter++;
    if (counter >= COUNTER_PRINT) {
        xil_printf("Fractal C Time average for %d pixels: %dus\n", COUNTER_PRINT, timer_ticksToUs(&timer, sum_ticks) / counter);
        sum_ticks = 0;
        counter = 0;
    }
    
    return result;
}

int32_t frac_coproc(int32_t cx, int32_t cy, uint32_t iter) {
    frac_done = 0;
    frac_result = 0;
    frac_stop = 0;

    fractal_setInput(&fractal, cx, cy, iter);

    uint32_t frac_start = timer_getTicks(&timer);
    fractal_start(&fractal, 1);

    while (!frac_done) {
        ;
    }

    uint32_t result = frac_result;
    uint32_t elapsed_ticks = timer_elapsedTicks(frac_start, frac_stop);
    sum_ticks += elapsed_ticks;
    counter++;
    if (counter >= COUNTER_PRINT) {
        xil_printf("Fractal CoProc Time average for %d pixels: %dus\n", COUNTER_PRINT, timer_ticksToUs(&timer, sum_ticks) / counter);
        sum_ticks = 0;
        counter = 0;
    }
    
    return result;
}

int main(void) {
    int status = interrupt_init();
    if (status != XST_SUCCESS) {
        return status;
    }

    if (uart_init() != XST_SUCCESS) {
        return XST_FAILURE;
    }
    
    fractal_init(&fractal, XPAR_FRACTAL_COPROCESSOR_0_BASEADDR);
    current_function = frac_coproc;

    status = timer_init(&timer, XPAR_XTMRCTR_0_BASEADDR, XPAR_XTMRCTR_0_CLOCK_FREQUENCY, 0);
    if (status != XST_SUCCESS) {
        xil_printf("Timer setup failed: %d\n", status);
        return -1;
    }

    status = interrupt_register(FRACTAL_INTERRUPT_ID, (XInterruptHandler)fractalIsr, &fractal);
    if (status != XST_SUCCESS) {
        return status;
    }

    interrupt_enable(FRACTAL_INTERRUPT_ID);

    int32_t re_min = RE_MIN_DEFAULT;
    int32_t re_max = RE_MAX_DEFAULT;
    int32_t im_min = IM_MIN_DEFAULT;
    int32_t im_max = IM_MAX_DEFAULT;

    uart_puts("\r\nMandelbrot\r\n");

    while (1) {
        timer_reset(&timer);
        sum_ticks = 0;
        counter = 0;
        frame_start = timer_getTicks(&timer);
        xil_printf("Render started\n");

        mandelbrot_render(re_min, re_max, im_min, im_max, current_function);

        if (!render_abort) {
            uint32_t frame_stop = timer_getTicks(&timer);
            xil_printf("Time for a full frame: %dus\n",  timer_ticksToUs(&timer, timer_elapsedTicks(frame_start, frame_stop)));
            uart_puts("OK - en attente d'une touche\r\n");
            while (!render_abort) { ; }
        }

        u8 key = uart_wait_key();
        uart_flush();
        uart_reset_abort();

        int32_t re_step = (int32_t)(((int64_t)(re_max - re_min) ) / MOVE_RATIO_DEN);
        int32_t im_step = (int32_t)(((int64_t)(im_max - im_min) ) / MOVE_RATIO_DEN);

        switch (key) {
            case KEY_LEFT:
                re_min -= re_step; re_max -= re_step;
                uart_puts("< Gauche\r\n");
                break;
            case KEY_RIGHT:
                re_min += re_step; re_max += re_step;
                uart_puts("> Droite\r\n");
                break;
            case KEY_UP:
                im_min -= im_step; im_max -= im_step;
                uart_puts("^ Haut\r\n");
                break;
            case KEY_DOWN:
                im_min += im_step; im_max += im_step;
                uart_puts("v Bas\r\n");
                break;
            case KEY_ZOOM_IN:
                if (apply_zoom(&re_min, &re_max, &im_min, &im_max, 4, 5))
                    uart_puts("+ Zoom in\r\n");
                break;
            case KEY_ZOOM_OUT:
                if (apply_zoom(&re_min, &re_max, &im_min, &im_max, 5, 4))
                    uart_puts("- Zoom out\r\n");
                break;
            case KEY_RESET:
                re_min = RE_MIN_DEFAULT;
                re_max = RE_MAX_DEFAULT;
                im_min = IM_MIN_DEFAULT;
                im_max = IM_MAX_DEFAULT;
                uart_puts("R Reset\r\n"); break;
            case KEY_FUNCTION:
                if (current_function == frac_c) {
                    current_function = frac_coproc;
                uart_puts("Fractal Coproc function\r\n");
                } else {
                    current_function = frac_c;
                uart_puts("Fractal C function\r\n");
                }
                break;
            case KEY_VIEW_1:
                apply_view_preset(0, &re_min, &re_max, &im_min, &im_max);
                uart_puts("Preset 1\r\n");
                break;
            case KEY_VIEW_2:
                apply_view_preset(1, &re_min, &re_max, &im_min, &im_max);
                uart_puts("Preset 2\r\n");
                break;
            case KEY_VIEW_3:
                apply_view_preset(2, &re_min, &re_max, &im_min, &im_max);
                uart_puts("Preset 3\r\n");
                break;
            case KEY_VIEW_4:
                apply_view_preset(3, &re_min, &re_max, &im_min, &im_max);
                uart_puts("Preset 4\r\n");
                break;
            case KEY_VIEW_5:
                apply_view_preset(4, &re_min, &re_max, &im_min, &im_max);
                uart_puts("Preset 5\r\n");
                break;
            case KEY_VIEW_6:
                apply_view_preset(5, &re_min, &re_max, &im_min, &im_max);
                uart_puts("Preset 6\r\n");
                break;
            case KEY_VIEW_7:
                apply_view_preset(6, &re_min, &re_max, &im_min, &im_max);
                uart_puts("Preset 7\r\n");
                break;
            case KEY_VIEW_8:
                apply_view_preset(7, &re_min, &re_max, &im_min, &im_max);
                uart_puts("Preset 8\r\n");
                break;
            case KEY_VIEW_9:
                apply_view_preset(8, &re_min, &re_max, &im_min, &im_max);
                uart_puts("Preset 9\r\n");
                break;
            case KEY_PRINT: {
                int32_t center_re = (int32_t)(((int64_t)re_min + re_max) / 2);
                int32_t center_im = (int32_t)(((int64_t)im_min + im_max) / 2);
                int32_t re_span   = (int32_t)((int64_t)re_max - re_min);

                xil_printf("\r\npreset brut Q29 :\r\n");
                xil_printf("case preset: { %ld, %ld, %ld }\r\n",
                        (long)center_re, (long)center_im, (long)re_span);
                break;
            }
        }
    }
    return XST_SUCCESS;
}
