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

static inline uint32_t vga_pack(uint8_t r, uint8_t g, uint8_t b) {
    uint32_t rr = (r >> 4) & 0xF;
    uint32_t gg = (g >> 4) & 0xF;
    uint32_t bb = (b >> 4) & 0xF;
    return (rr << 8) | (gg << 4) | bb;
}

static uint32_t lerp_pack(const uint8_t a[3], const uint8_t b[3], uint8_t t) {
    uint8_t r = a[0] + (((int16_t)b[0] - a[0]) * t >> 8);
    uint8_t g = a[1] + (((int16_t)b[1] - a[1]) * t >> 8);
    uint8_t bb = a[2] + (((int16_t)b[2] - a[2]) * t >> 8);
    return vga_pack(r, g, bb);
}

#define PALETTE_LEN 6
static const uint8_t keys[][3] = {
    {180,  30,   0},
    {255,  70,   0},
    {255, 120,   0},
    {255, 170,   0},
    {255, 210,  80},
    {255, 245, 180}
};

uint32_t mandelbrot_color(int value, int iter)
{
    if (value == iter)
        return vga_pack(0, 0, 0);

    uint32_t idx = (uint32_t)((value * 255) / iter);
    uint32_t pos = idx * (PALETTE_LEN - 1);
    uint32_t seg = pos / 256;
    uint32_t local = pos % 256;

    return lerp_pack(keys[seg], keys[seg + 1], (uint8_t)local);
}

void mandelbrot_init(timer_t *c_timer) {
    timer = c_timer;
}

void mandelbrot_render(int32_t re_min, int32_t re_max, int32_t im_min, int32_t im_max, volatile int *render_abort) {
    int32_t xstep = (int32_t)(((int64_t)re_max - re_min) / (W - 1));
    int32_t ystep = (int32_t)(((int64_t)im_max - im_min) / (H - 1));

    uint32_t t_frame_0, t_frame_1, t_submit_0, t_submit_1, t_wait_0, t_wait_1, t_row_0, t_row_worst = 0;

    fractal_irq_reset();
    fractal_trace_reset(&g_fractal_trace);

    t_frame_0  = timer_getTicks(timer);
    t_submit_0 = timer_getTicks(timer);

    for (int row = 0; row < H; ++row) {
        t_row_0 = timer_getTicks(timer);

        int32_t cy = im_min + row * ystep;

        for (int col = 0; col < W; ++col) {
            if (*render_abort) break;

            int32_t cx = re_min + col * xstep;
            uint32_t pixel_index = (uint32_t)row * W + (uint32_t)col;
            fractal_irq_submit(cx, cy, ITER_MAX, pixel_index);
        }

        uint32_t row_dt = timer_elapsedTicks(t_row_0, timer_getTicks(timer));
        if (row_dt > t_row_worst) t_row_worst = row_dt;

        if (*render_abort) break;
    }

    t_submit_1 = timer_getTicks(timer);

    t_wait_0 = timer_getTicks(timer);
    fractal_irq_wait_all();
    t_wait_1 = timer_getTicks(timer);

    t_frame_1 = timer_getTicks(timer);

    g_fractal_trace.submit_ticks = timer_elapsedTicks(t_submit_0, t_submit_1);
    g_fractal_trace.wait_ticks = timer_elapsedTicks(t_wait_0,   t_wait_1);
    g_fractal_trace.frame_ticks = timer_elapsedTicks(t_frame_0,  t_frame_1);
    g_fractal_trace.submit_row_worst = t_row_worst;
}
