#include "mandelbrot.h"
#include "xparameters.h"
#include "xil_io.h"

int mandelbrot_fractal(int32_t cx, int32_t cy, int iter) {
    int32_t zx = 0, zy = 0;

    for (int n = 0; n < iter; n++) {
        int64_t xx = (int64_t)zx * zx;
        int64_t yy = (int64_t)zy * zy;

        if (xx + yy > ESCAPE2_RAW)
            return n;

        int64_t xy = (int64_t)zx * zy;
        int64_t nx = (((int64_t)xx - yy + ROUND) >> Q_FRAC) + (int64_t)cx;
        int64_t ny = (((xy << 1)      + ROUND) >> Q_FRAC) + (int64_t)cy;

        if (nx >  2 * SCALE || nx < -2 * SCALE ||
            ny >  2 * SCALE || ny < -2 * SCALE)
            return n + 1;

        zx = (int32_t)nx;
        zy = (int32_t)ny;
    }
    return iter;
}

uint32_t mandelbrot_color(int value, int iter) {
    if (value == iter)
        return 0x00000000;

    uint32_t t = (uint32_t)((value * 255) / iter);
    uint8_t r = (uint8_t)(t);
    uint8_t g = (uint8_t)(t / 2);
    uint8_t b = (uint8_t)(255 - t / 2);

    return ((uint32_t)r << 16) | ((uint32_t)g << 8) | (uint32_t)b;
}

void mandelbrot_render(int32_t re_min, int32_t re_max, int32_t im_min, int32_t im_max, fractal_function function) {
    int32_t xstep = (int32_t)(((int64_t)re_max - re_min) / (W - 1));
    int32_t ystep = (int32_t)(((int64_t)im_max - im_min) / (H - 1));

    for (int row = 0; row < H; row++) {

        if (render_abort)
            return;

        int32_t cy = im_min + row * ystep;
        for (int col = 0; col < W; col++) {
            int32_t cx = re_min + col * xstep;

            int value = function(cx, cy, ITER_MAX);
            uint32_t color = mandelbrot_color(value, ITER_MAX);

            uint32_t offset = ((uint32_t)row * W + (uint32_t)col) * 4;
            Xil_Out32(XPAR_VGA_CONTROLLER_0_BASEADDR + offset, color);
        }
    }
}
