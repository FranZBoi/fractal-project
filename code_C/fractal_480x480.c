#include <stdio.h>
#include <stdint.h>

/*
Contrainte : Q_INT + Q_FRAC = 31  (+ 1 bit signe = 32 bits)
Exemples :
    Q3.28
    Q4.27
    Q5.26
    Q8.23
*/
#define Q_INT 6
#define Q_FRAC 25

#if (Q_INT + Q_FRAC) != 31
#error "Q_INT + Q_FRAC doit etre egal a 31 (32 bits signes)"
#endif

#define SCALE (1 << Q_FRAC)
#define THRESHOLD (4 << Q_FRAC)
#define ITER_MAX 10000
#define W 480
#define H 480

// Valeur absolue max observée sur zx et zy pendant le calcul
static int64_t g_max_abs = 0;

static inline int32_t clamp32(long v) {
    if (v >  2147483647L)  
        return  2147483647;
    if (v < -2147483648L)  
        return (int32_t)-2147483648L;
    return (int32_t)v;
}

// Multiplication Qx.y avec arrondi
static inline int32_t qmul(int32_t a, int32_t b) {
    int64_t tmp = (int64_t)a * b;
    tmp += (1 << (Q_FRAC - 1)); // arrondi ici
    return (int32_t)(tmp >> Q_FRAC);
}

int mandelbrot(int32_t cx, int32_t cy, int max_iter) {
    int32_t zx = 0, zy = 0;
    for (int n = 0; n < max_iter; n++) {
        int32_t zx2  = qmul(zx, zx);
        int32_t zy2  = qmul(zy, zy);
        int32_t zxzy = qmul(zx, zy);

        if (zx2 < 0 || zy2 < 0)
            return n;
        int32_t sum = zx2 + zy2;
        if (sum < 0 || sum > THRESHOLD)
            return n;

        int64_t zx_new = (int64_t)zx2 - zy2 + cx;
        int64_t zy_new = (int64_t)2 * zxzy   + cy;

        // Récupération de la valeur max
        int64_t abs_zx = zx_new < 0 ? -zx_new : zx_new;
        int64_t abs_zy = zy_new < 0 ? -zy_new : zy_new;
        if (abs_zx > g_max_abs) 
            g_max_abs = abs_zx;
        if (abs_zy > g_max_abs) 
            g_max_abs = abs_zy;

        if (zx_new >  2147483647LL || zx_new < -2147483648LL) 
            return n;
        if (zy_new >  2147483647LL || zy_new < -2147483648LL) 
            return n;

        zx = (int32_t)zx_new;
        zy = (int32_t)zy_new;
    }
    return max_iter;
}



int main(void) {
    printf("Format : Q%d.%d | SCALE=%d | THRESHOLD=%d\n", Q_INT, Q_FRAC, SCALE, THRESHOLD);
    printf("Plage : [-%d.0, ~%d.0] | Précision : 2^-%d ≈ %.2e\n", 1 << Q_INT, (1 << Q_INT) - 1, Q_FRAC, 1.0 / (1 << Q_FRAC));

    FILE *f = fopen("fractal_480x480.txt", "w");
    if (!f) { perror("fopen"); return 1; }

    for (int row = 0; row < H; row++) {
        double y = -2.0 + (4.0 / (H - 1)) * row;
        for (int col = 0; col < W; col++) {
            double x = -2.0 + (4.0 / (W - 1)) * col;

            int32_t x_vf = clamp32((long)(x * SCALE));
            int32_t y_vf = clamp32((long)(y * SCALE));

            int result = mandelbrot(x_vf, y_vf, ITER_MAX);
            fprintf(f, "%d, %d, %d, %d\n", x_vf, y_vf, ITER_MAX, result);
        }
    }

    fclose(f);

    double max_real  = (double)g_max_abs / SCALE;
    double int32_max = (double)2147483647LL / SCALE;

    printf("Fichier généré : %d points\n\n", W * H);
    printf("=== Rapport d'utilisation Q%d.%d ===\n", Q_INT, Q_FRAC);
    printf("Valeur absolue max observée : %lld  (%.6f en réel)\n", (long long)g_max_abs, max_real);
    printf("Valeur absolue max possible : %lld  (%.6f en réel)\n", (long long)2147483647LL, int32_max);
    printf("Utilisation de la plage     : %.1f%%\n", 100.0 * g_max_abs / 2147483647LL);
    printf("Marge restante              : %.1f%%\n", 100.0 * (1.0 - (double)g_max_abs / 2147483647LL));

    return 0;
}

// Utiliser le script gen_screen.py pour générer l'image issue de fractal_480x480.txt