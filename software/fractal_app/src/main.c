#include "xstatus.h"
#include <stdint.h>
#include "mandelbrot.c"
#include "mandelbrot.h"
#include "uart.c"
#include "uart.h"

static void apply_zoom(int32_t *min, int32_t *max, int num, int den) {
    int64_t center = ((int64_t)*min + *max) / 2;
    int64_t half   = ((int64_t)*max - *min) / 2;
    half = half * num / den;
    *min = (int32_t)(center - half);
    *max = (int32_t)(center + half);
}

int main(void) {
    if (uart_init() != XST_SUCCESS)
        return XST_FAILURE;

    int32_t re_min = RE_MIN_DEFAULT;
    int32_t re_max = RE_MAX_DEFAULT;
    int32_t im_min = IM_MIN_DEFAULT;
    int32_t im_max = IM_MAX_DEFAULT;

    uart_puts("\r\nMandelbrot - fleches + / - pour naviguer\r\n");

    while (1) {
        mandelbrot_render(re_min, re_max, im_min, im_max);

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
                uart_puts("< Gauche\r\n");   break;
            case KEY_RIGHT:
                re_min += MOVE_STEP; re_max += MOVE_STEP;
                uart_puts("> Droite\r\n");   break;
            case KEY_UP:
                im_min += MOVE_STEP; im_max += MOVE_STEP;
                uart_puts("^ Haut\r\n");     break;
            case KEY_DOWN:
                im_min -= MOVE_STEP; im_max -= MOVE_STEP;
                uart_puts("v Bas\r\n");      break;

            case KEY_ZOOM_IN: // ×0.8 sur chaque demi-plage
                apply_zoom(&re_min, &re_max, 4, 5);
                apply_zoom(&im_min, &im_max, 4, 5);
                uart_puts("+ Zoom in\r\n");  break;
            case KEY_ZOOM_OUT: // ×1.25 sur chaque demi-plage
                apply_zoom(&re_min, &re_max, 5, 4);
                apply_zoom(&im_min, &im_max, 5, 4);
                uart_puts("- Zoom out\r\n"); break;
            case KEY_RESET:
                re_min = RE_MIN_DEFAULT;
                re_max = RE_MAX_DEFAULT;
                im_min = IM_MIN_DEFAULT;
                im_max = IM_MAX_DEFAULT;
                uart_puts("R Reset\r\n"); break;
        }
    }
    return XST_SUCCESS;
}
