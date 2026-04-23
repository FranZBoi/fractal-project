#include "mandelbrot.h"
#include "fractal.h"
#include "fractal_irq.h"
#include "xil_io.h"
#include "xstatus.h"

static timer_t *timer;

int mandelbrot_fractal(int32_t cx, int32_t cy, int iter) {
    int32_t zx = 0;
    int32_t zy = 0;

    for (int n = 0; n < iter; n++) {
        int64_t xx = (int64_t)zx * zx;
        int64_t yy = (int64_t)zy * zy;

        if (xx + yy > ESCAPE2_RAW) {
            return n;
        }

        int64_t xy = (int64_t)zx * zy;
        int64_t nx = (((xx - yy + ROUND) >> Q_FRAC) + (int64_t)cx);
        int64_t ny = ((((xy << 1) + ROUND) >> Q_FRAC) + (int64_t)cy);

        if (nx >  2 * SCALE || nx < -2 * SCALE ||
            ny >  2 * SCALE || ny < -2 * SCALE) {
            return n + 1;
        }

        zx = (int32_t)nx;
        zy = (int32_t)ny;
    }

    return iter;
}

uint32_t mandelbrot_color(int value, int iter) {
    if (value == iter) {
        return 0x00000000u;
    }

    uint32_t t = (uint32_t)((value * 255) / iter);
    uint8_t r = (uint8_t)t;
    uint8_t g = (uint8_t)(t >> 1);
    uint8_t b = (uint8_t)(255 - (t >> 1));

    return ((uint32_t)r << 16) | ((uint32_t)g << 8) | (uint32_t)b;
}

void mandelbrot_init(timer_t *c_timer) {
    timer = c_timer;
}

void mandelbrot_render(int32_t re_min, int32_t re_max, int32_t im_min, int32_t im_max) {
    int32_t xstep = (int32_t)(((int64_t)re_max - re_min) / (W - 1));
    int32_t ystep = (int32_t)(((int64_t)im_max - im_min) / (H - 1));

    uint32_t t_frame_0;
    uint32_t t_frame_1;
    uint32_t t_submit_0;
    uint32_t t_submit_1;
    uint32_t t_wait_0;
    uint32_t t_wait_1;

    fractal_irq_reset();
    fractal_trace_reset(&g_fractal_trace);

    t_frame_0 = timer_getTicks(timer);

    t_submit_0 = timer_getTicks(timer);
    for (int row = 0; row < H; ++row) {

        int32_t cy = im_min + row * ystep;

        for (int col = 0; col < W; ++col) {
            int32_t cx = re_min + col * xstep;
            uint32_t pixel_index = (uint32_t)row * W + (uint32_t)col;
            fractal_irq_submit(cx, cy, ITER_MAX, pixel_index);
        }
    }
    t_submit_1 = timer_getTicks(timer);

    t_wait_0 = timer_getTicks(timer);
    fractal_irq_wait_all();
    t_wait_1 = timer_getTicks(timer);

    t_frame_1 = timer_getTicks(timer);

    g_fractal_trace.submit_ticks = timer_elapsedTicks(t_submit_0, t_submit_1);
    g_fractal_trace.wait_ticks   = timer_elapsedTicks(t_wait_0, t_wait_1);
    g_fractal_trace.frame_ticks  = timer_elapsedTicks(t_frame_0, t_frame_1);
}
