#include <stdio.h>
#include <stdint.h>

/*
Contrainte : Q_INT + Q_FRAC = 31  (+ 1 bit signe = 32 bits)
Exemples :
    Q3.28
    Q4.27
    Q5.26
    Q6.25
    Q7.24
    Q8.23
*/
#define W 480
#define H 480
#define Q_FRAC 29
#define SCALE (1LL << Q_FRAC)
#define ESCAPE2_RAW (4LL << (2 * Q_FRAC))
#define ROUND (1LL << (Q_FRAC - 1))
#define ITER_MAX 10000

static int mandelbrot(int32_t cx, int32_t cy)
{
    int32_t zx = 0;
    int32_t zy = 0;

    for (int n = 0; n < ITER_MAX; n++) {
        int64_t xx = (int64_t)zx * zx;
        int64_t yy = (int64_t)zy * zy;

        if (xx + yy > ESCAPE2_RAW) {
            return n;
        }

        int64_t xy = (int64_t)zx * zy;

        int64_t nx = ((xx - yy + ROUND) >> Q_FRAC) + (int64_t)cx;
        int64_t ny = (((xy << 1) + ROUND) >> Q_FRAC) + (int64_t)cy;

        if (nx >  2 * SCALE || nx < -2 * SCALE ||
            ny >  2 * SCALE || ny < -2 * SCALE) {
            return n + 1;
        }

        zx = (int32_t)nx;
        zy = (int32_t)ny;
    }

    return ITER_MAX;
}


int main(void) {
    FILE *f = fopen("fractal_480x480.txt", "w");
    if (!f) {
        return 1;
    }

    int32_t xmin = -2 * SCALE;
    int32_t ymin = -2 * SCALE;
    int32_t xstep = (4 * SCALE) / (W - 1);
    int32_t ystep = (4 * SCALE) / (H - 1);

    for (int row = 0; row < H; row++) {
        int32_t y = ymin + row * ystep;

        for (int col = 0; col < W; col++) {
            int32_t x = xmin + col * xstep;
            int result = mandelbrot(x, y);

            fprintf(f, "%d, %d, %d, %d\n", x, y, ITER_MAX, result);
        }
    }

    fclose(f);
    return 0;
}
