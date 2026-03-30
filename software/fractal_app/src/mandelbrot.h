#ifndef MANDELBROT_H
#define MANDELBROT_H

#include <stdint.h>

#define W 640
#define H 480

#define Q_FRAC 29
#define SCALE (1LL << Q_FRAC)
#define ESCAPE2_RAW (4LL << (2 * Q_FRAC))
#define ROUND (1LL << (Q_FRAC - 1))
#define ITER_MAX 20

#define MOVE_STEP ((int32_t)(53687091)) // 0.1 en virgule fixe Q29 */

#define RE_MIN_DEFAULT ((int32_t)(-2 * SCALE))
#define RE_MAX_DEFAULT ((int32_t)( 2 * SCALE))
#define IM_MIN_DEFAULT ((int32_t)(-1.5 * SCALE))
#define IM_MAX_DEFAULT ((int32_t)( 1.5 * SCALE))

typedef int32_t (*fractal_function)(int32_t cx, int32_t cy, uint32_t iter);

extern volatile int render_abort;

int mandelbrot_fractal(int32_t cx, int32_t cy, int iter);
uint32_t mandelbrot_color(int value, int iter);
void mandelbrot_render(int32_t re_min, int32_t re_max, int32_t im_min, int32_t im_max, fractal_function function);

#endif // _MANDELBROT_H_
