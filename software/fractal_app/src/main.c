#include "xstatus.h"
#include <stdint.h>
#include <xil_printf.h>
#include "mandelbrot.h"
#include "uart.h"
#include "interruption.h"
#include "timer.h"
#include "fractal.h"
#include "fractal_irq.h"

#define NUM_FRACTAL 10

static UINTPTR fractal_bases[NUM_FRACTAL] = {
    XPAR_FRACTAL_COPROCESSOR_0_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_1_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_2_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_3_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_4_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_5_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_6_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_7_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_8_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_9_BASEADDR
};

static uint16_t fractal_irqs[NUM_FRACTAL] = {
    FRACTAL_0_INTERRUPT_ID,
    FRACTAL_1_INTERRUPT_ID,
    FRACTAL_2_INTERRUPT_ID,
    FRACTAL_3_INTERRUPT_ID,
    FRACTAL_4_INTERRUPT_ID,
    FRACTAL_5_INTERRUPT_ID,
    FRACTAL_6_INTERRUPT_ID,
    FRACTAL_7_INTERRUPT_ID,
    FRACTAL_8_INTERRUPT_ID,
    FRACTAL_9_INTERRUPT_ID
};

static timer_t timer;

static void apply_zoom(int32_t *min, int32_t *max, int num, int den) {
    int64_t center = ((int64_t)*min + *max) / 2;
    int64_t half   = ((int64_t)*max - *min) / 2;
    half = half * num / den;
    *min = (int32_t)(center - half);
    *max = (int32_t)(center + half);
}

int main(void) {
    int status = interrupt_init();
    if (status != XST_SUCCESS) {
        return status;
    }

    if (uart_init() != XST_SUCCESS) {
        return XST_FAILURE;
    }

    status = timer_init(&timer, XPAR_XTMRCTR_0_BASEADDR, XPAR_XTMRCTR_0_CLOCK_FREQUENCY, 0);
    if (status != XST_SUCCESS) {
        xil_printf("Timer setup failed: %d\n", status);
        return -1;
    }

    mandelbrot_init(&timer);

    status = fractal_irq_init(fractal_bases, fractal_irqs, NUM_FRACTAL, XPAR_VGA_CONTROLLER_0_BASEADDR, &timer);
    if (status != XST_SUCCESS) {
        return status;
    }

    int32_t re_min = RE_MIN_DEFAULT;
    int32_t re_max = RE_MAX_DEFAULT;
    int32_t im_min = IM_MIN_DEFAULT;
    int32_t im_max = IM_MAX_DEFAULT;

    uart_puts("\r\nMandelbrot\r\n");

    while (1) {
        xil_printf("Render started\n");


        mandelbrot_render(re_min, re_max, im_min, im_max);
        fractal_trace_print(&g_fractal_trace, &timer);

        if (!render_abort) {
            uart_puts("OK - en attente d'une touche\r\n");
            while (!render_abort) { ; }
        }

        u8 key = uart_wait_key();
        uart_flush();
        uart_reset_abort();

        switch (key) {
            case KEY_LEFT:
                re_min -= MOVE_STEP; re_max -= MOVE_STEP;
                uart_puts("< Gauche\r\n");
                break;
            case KEY_RIGHT:
                re_min += MOVE_STEP; re_max += MOVE_STEP;
                uart_puts("> Droite\r\n");
                break;
            case KEY_UP:
                im_min += MOVE_STEP; im_max += MOVE_STEP;
                uart_puts("^ Haut\r\n");
                break;
            case KEY_DOWN:
                im_min -= MOVE_STEP; im_max -= MOVE_STEP;
                uart_puts("v Bas\r\n");
                break;
            case KEY_ZOOM_IN: // x0.8 sur chaque demi-plage
                apply_zoom(&re_min, &re_max, 4, 5);
                apply_zoom(&im_min, &im_max, 4, 5);
                uart_puts("+ Zoom in\r\n");
                break;
            case KEY_ZOOM_OUT: // x1.25 sur chaque demi-plage
                apply_zoom(&re_min, &re_max, 5, 4);
                apply_zoom(&im_min, &im_max, 5, 4);
                uart_puts("- Zoom out\r\n");
                break;
            case KEY_RESET:
                re_min = RE_MIN_DEFAULT;
                re_max = RE_MAX_DEFAULT;
                im_min = IM_MIN_DEFAULT;
                im_max = IM_MAX_DEFAULT;
                uart_puts("R Reset\r\n");
                break;
        }
    }
    return XST_SUCCESS;
}
