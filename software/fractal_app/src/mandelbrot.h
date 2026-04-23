#ifndef MANDELBROT_H
#define MANDELBROT_H

#include "xil_types.h"
#include <stdint.h>
#include "timer.h"

#define W 640
#define H 480

#define Q_FRAC 29
#define SCALE (1LL << Q_FRAC)
#define ESCAPE2_RAW (4LL << (2 * Q_FRAC))
#define ROUND (1LL << (Q_FRAC - 1))
#define ITER_MAX 10000

#define MOVE_RATIO_DEN 10  // dénominateur 1/10 = 10% de la plage

#define RE_MIN_DEFAULT ((int32_t)(-2 * SCALE))
#define RE_MAX_DEFAULT ((int32_t)( 2 * SCALE))
#define IM_MIN_DEFAULT ((int32_t)(-1.5 * SCALE))
#define IM_MAX_DEFAULT ((int32_t)( 1.5 * SCALE))

void mandelbrot_init(timer_t *c_timer);
int  mandelbrot_fractal(int32_t cx, int32_t cy, int iter);
uint32_t mandelbrot_color(int value, int iter);
void mandelbrot_render(int32_t re_min, int32_t re_max, int32_t im_min, int32_t im_max, volatile int *render_abort);

#endif /* MANDELBROT_H */