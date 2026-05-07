#include "xstatus.h"
#include <stdint.h>
#include "mandelbrot.h"
#include "uart.h"
#include "interruption.h"
#include "timer.h"
#include "fractal.h"
#include "fractal_irq.h"
#include "view_presets.h"
#include "config.h"

#if USE_10_COPRO
    #define NUM_FRACTAL 10
#elif USE_1_COPRO
    #define NUM_FRACTAL 1
#else
    #define NUM_FRACTAL 0
#endif

#if NUM_FRACTAL == 0
    #error "Le profiling automatique nécessite au moins un coprocesseur."
#endif

#define PROFILE_PRESET_INDEX 8u   /* preset 9, indexé à partir de 0 */

/*
 * Nouvelle fonction ajoutée dans fractal_irq.c.
 * Idéalement, tu peux aussi ajouter ce prototype dans fractal_irq.h.
 */
int fractal_irq_set_active_count(uint32_t count);

static UINTPTR fractal_bases[NUM_FRACTAL] = {
    XPAR_FRACTAL_COPROCESSOR_0_BASEADDR,
#if NUM_FRACTAL >= 2
    XPAR_FRACTAL_COPROCESSOR_1_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_2_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_3_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_4_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_5_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_6_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_7_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_8_BASEADDR,
    XPAR_FRACTAL_COPROCESSOR_9_BASEADDR
#endif
};

static uint16_t fractal_irqs[NUM_FRACTAL] = {
    FRACTAL_0_INTERRUPT_ID,
#if NUM_FRACTAL >= 2
    FRACTAL_1_INTERRUPT_ID,
    FRACTAL_2_INTERRUPT_ID,
    FRACTAL_3_INTERRUPT_ID,
    FRACTAL_4_INTERRUPT_ID,
    FRACTAL_5_INTERRUPT_ID,
    FRACTAL_6_INTERRUPT_ID,
    FRACTAL_7_INTERRUPT_ID,
    FRACTAL_8_INTERRUPT_ID,
    FRACTAL_9_INTERRUPT_ID
#endif
};

static timer_t timer;

static int apply_zoom(
    int32_t *re_min,
    int32_t *re_max,
    int32_t *im_min,
    int32_t *im_max,
    int num,
    int den
) {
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

static void run_profile_for_count(uint32_t coproc_count) {
    int32_t re_min = RE_MIN_DEFAULT;
    int32_t re_max = RE_MAX_DEFAULT;
    int32_t im_min = IM_MIN_DEFAULT;
    int32_t im_max = IM_MAX_DEFAULT;

    /*
     * Important :
     * On applique le preset 9 avant chaque profiling.
     */
    apply_view_preset(
        PROFILE_PRESET_INDEX,
        &re_min,
        &re_max,
        &im_min,
        &im_max
    );

    uart_printf("\r\n========================================\r\n");
    uart_printf("Profiling Mandelbrot avec %d coprocesseur(s)\r\n", coproc_count);
    uart_printf("Preset 9 applique\r\n");
    uart_printf("========================================\r\n");

    if (fractal_irq_set_active_count(coproc_count) != XST_SUCCESS) {
        uart_printf("Erreur: impossible d'activer %d coprocesseur(s)\r\n", coproc_count);
        return;
    }

    uart_reset_abort();
    uart_flush();

    fractal_irq_reset();
    fractal_trace_reset(&g_fractal_trace);

    timer_reset(&timer);

    uart_printf("Render started\r\n");

    mandelbrot_render(
        re_min,
        re_max,
        im_min,
        im_max,
        &render_abort
    );

    fractal_trace_print(&g_fractal_trace, &timer);

    if (render_abort) {
        uart_puts("Profiling interrompu par l'utilisateur\r\n");
    } else {
        uart_puts("Profiling OK\r\n");
    }
}

static void run_full_profile(void) {
    for (uint32_t count = NUM_FRACTAL; count >= 1u; --count) {
        run_profile_for_count(count);

        /*
         * Evite l'underflow de uint32_t quand count == 1.
         */
        if (count == 1u) {
            break;
        }
    }

    uart_puts("\r\nProfiling complet termine\r\n");
}

static void run_interactive_mode(void) {
    int32_t re_min = RE_MIN_DEFAULT;
    int32_t re_max = RE_MAX_DEFAULT;
    int32_t im_min = IM_MIN_DEFAULT;
    int32_t im_max = IM_MAX_DEFAULT;

    uart_puts("\r\nMode interactif Mandelbrot\r\n");

    /*
     * Après le profiling, on remet tous les coprocesseurs actifs
     * pour le mode interactif.
     */
    fractal_irq_set_active_count(NUM_FRACTAL);
    fractal_irq_reset();

    while (1) {
        uart_printf("Render started\r\n");

        mandelbrot_render(re_min, re_max, im_min, im_max, &render_abort);
        fractal_trace_print(&g_fractal_trace, &timer);

        if (!render_abort) {
            uart_puts("OK - en attente d'une touche\r\n");
            while (!render_abort) {
                ;
            }
            timer_reset(&timer);
        }

        u8 key = uart_wait_key();
        uart_flush();
        uart_reset_abort();

        int32_t re_step = (int32_t)(((int64_t)(re_max - re_min)) / MOVE_RATIO_DEN);
        int32_t im_step = (int32_t)(((int64_t)(im_max - im_min)) / MOVE_RATIO_DEN);

        switch (key) {
            case KEY_LEFT:
                re_min -= re_step;
                re_max -= re_step;
                uart_puts("< Gauche\r\n");
                break;

            case KEY_RIGHT:
                re_min += re_step;
                re_max += re_step;
                uart_puts("> Droite\r\n");
                break;

            case KEY_UP:
                im_min -= im_step;
                im_max -= im_step;
                uart_puts("^ Haut\r\n");
                break;

            case KEY_DOWN:
                im_min += im_step;
                im_max += im_step;
                uart_puts("v Bas\r\n");
                break;

            case KEY_ZOOM_IN:
                if (apply_zoom(&re_min, &re_max, &im_min, &im_max, 4, 5)) {
                    uart_puts("+ Zoom in\r\n");
                }
                break;

            case KEY_ZOOM_OUT:
                if (apply_zoom(&re_min, &re_max, &im_min, &im_max, 5, 4)) {
                    uart_puts("- Zoom out\r\n");
                }
                break;

            case KEY_RESET:
                re_min = RE_MIN_DEFAULT;
                re_max = RE_MAX_DEFAULT;
                im_min = IM_MIN_DEFAULT;
                im_max = IM_MAX_DEFAULT;
                uart_puts("R Reset\r\n");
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
                xil_printf(
                    "case preset: { %ld, %ld, %ld }\r\n",
                    (long)center_re,
                    (long)center_im,
                    (long)re_span
                );
                break;
            }

            default:
                break;
        }
    }
}

int main(void) {
    int status = interrupt_init();
    if (status != XST_SUCCESS) {
        return status;
    }

    if (uart_init() != XST_SUCCESS) {
        return XST_FAILURE;
    }

    status = timer_init(
        &timer,
        XPAR_XTMRCTR_0_BASEADDR,
        XPAR_XTMRCTR_0_CLOCK_FREQUENCY,
        0
    );

    if (status != XST_SUCCESS) {
        uart_printf("Timer setup failed: %d\r\n", status);
        return -1;
    }

    mandelbrot_init(&timer);

    status = fractal_irq_init(
        fractal_bases,
        fractal_irqs,
        NUM_FRACTAL,
        XPAR_VGA_CONTROLLER_0_BASEADDR,
        &timer
    );

    if (status != XST_SUCCESS) {
        return status;
    }

    uart_puts("\r\nMandelbrot\r\n");

    run_full_profile();

    /*
     * Si tu veux uniquement faire le profiling puis arrêter,
     * remplace la ligne suivante par :
     *
     * return XST_SUCCESS;
     */
    run_interactive_mode();

    return XST_SUCCESS;
}