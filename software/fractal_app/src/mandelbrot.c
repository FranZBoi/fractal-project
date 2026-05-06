#include "mandelbrot.h"
#include "fractal.h"
#include "fractal_irq.h"
#include "xil_io.h"
#include "xstatus.h"
#include <math.h>
#include "config.h"

/* =========================================================================
 * Internals
 * ========================================================================= */

static timer_t *timer;

/* ---- VGA packing ---- */

static inline uint32_t vga_pack(uint8_t r, uint8_t g, uint8_t b) {
    return (((uint32_t)(r >> 4) & 0xFu) << 8)
         | (((uint32_t)(g >> 4) & 0xFu) << 4)
         |  ((uint32_t)(b >> 4) & 0xFu);
}

static inline uint32_t lerp_pack(const uint8_t a[3], const uint8_t b[3], uint8_t t) {
    uint8_t r  = (uint8_t)(a[0] + (((int16_t)b[0] - a[0]) * t >> 8));
    uint8_t g  = (uint8_t)(a[1] + (((int16_t)b[1] - a[1]) * t >> 8));
    uint8_t bb = (uint8_t)(a[2] + (((int16_t)b[2] - a[2]) * t >> 8));
    return vga_pack(r, g, bb);
}

/* ---- Palette (fire -> gold, facile à changer) ---- */

#define PALETTE_LEN 8
static const uint8_t keys[PALETTE_LEN][3] = {
    {  0,   0,  20},   /* quasi-noir bleuté  */
    { 20,   0,  80},   /* violet profond     */
    {  0,  50, 180},   /* bleu vif           */
    {  0, 200, 200},   /* cyan               */
    {255, 220,   0},   /* jaune              */
    {255, 120,   0},   /* orange             */
    {200,  30,   0},   /* rouge              */
    {255, 255, 255},   /* blanc (max)        */
};

/* ---- LUT couleur 256 entrées : taille FIXE = 1 Ko, indépendante d'ITER_MAX ----
 *
 * Index = (value * 255) / iter  après normalisation log côté coprocesseur.
 * On précalcule les 256 couleurs une fois au démarrage.
 * Dans l'ISR : 1 multiplication + 1 décalage + 1 accès tableau -> O(1).
 */
#define LUT_SIZE 256
static uint32_t color_lut[LUT_SIZE];   /* 256 × 4 = 1 Ko, toujours */

static void build_color_lut(int iter_max) {
    /* idx=0 : pixel dans l'ensemble -> noir */
    color_lut[0] = vga_pack(0, 0, 0);

    const float log_iter = logf((float)(iter_max + 1));

    for (int i = 1; i < LUT_SIZE; i++) {
        /*
         * i/255 représente la fraction normalisée linéaire value/iter_max.
         * On applique ici la correction log pour étaler les basses valeurs.
         * log(i/255 * iter_max + 1) / log(iter_max + 1)
         */
        float v_approx = ((float)i / 255.0f) * (float)iter_max;
        float t        = logf(v_approx + 1.0f) / log_iter;   /* [0..1) */
        float pos      = t * (float)(PALETTE_LEN - 1) * 256.0f;

        uint32_t seg   = (uint32_t)pos / 256u;
        uint32_t local = (uint32_t)pos % 256u;

        if (seg >= (uint32_t)(PALETTE_LEN - 1)) {
            seg   = (uint32_t)(PALETTE_LEN - 2);
            local = 255u;
        }

        color_lut[i] = lerp_pack(keys[seg], keys[seg + 1u], (uint8_t)local);
    }
}

/* =========================================================================
 * Public API
 * ========================================================================= */

/* ---- Calcul SW (non utilisé en mode coprocesseur, gardé pour debug) ---- */
int mandelbrot_fractal(int32_t cx, int32_t cy, int iter) {
    int32_t zx = 0;
    int32_t zy = 0;

    for (int n = 0; n < iter; n++) {
        int64_t xx = (int64_t)zx * zx;
        int64_t yy = (int64_t)zy * zy;

        if (xx + yy > ESCAPE2_RAW)
            return n;

        int64_t xy = (int64_t)zx * zy;
        int64_t nx = ((xx - yy + ROUND) >> Q_FRAC) + (int64_t)cx;
        int64_t ny = (((xy << 1) + ROUND) >> Q_FRAC) + (int64_t)cy;

        /* Clamp de sécurité (évite overflow int32) */
        if (nx >  2 * SCALE || nx < -2 * SCALE ||
            ny >  2 * SCALE || ny < -2 * SCALE)
            return n + 1;

        zx = (int32_t)nx;
        zy = (int32_t)ny;
    }
    return iter;
}

/* ---- Couleur O(1) via LUT (appelé dans l'ISR -> doit être ultra-rapide) ----
 *
 * value==iter -> noir (idx=0)
 * sinon       -> idx = 1 + (value * 254) / iter  dans [1..255]
 */
uint32_t mandelbrot_color(int value, int iter) {
    if (value >= iter)
        return color_lut[0];
    uint32_t idx = 1u + (uint32_t)((value * 254) / iter);
    return color_lut[idx];
}

/* ---- Init ---- */
void mandelbrot_init(timer_t *c_timer) {
    timer = c_timer;
    build_color_lut(ITER_MAX);   /* logf × 256 fois, une seule fois au boot */
}

void mandelbrot_render(int32_t re_min, int32_t re_max, int32_t im_min, int32_t im_max, volatile int *render_abort) {
    uint32_t t_frame_0, t_frame_1, t_submit_0, t_submit_1, t_wait_0, t_wait_1, t_row_0, t_row_worst = 0;

    /* Pas fixe en Q29 par pixel */
    const int32_t xstep = (int32_t)(((int64_t)re_max - re_min) / (W - 1));
    const int32_t ystep = (int32_t)(((int64_t)im_max - im_min) / (H - 1));

    fractal_irq_reset();
    fractal_trace_reset(&g_fractal_trace);

    t_frame_0  = timer_getTicks(timer);
    t_submit_0 = timer_getTicks(timer);
    /*
     * Soumission ligne par ligne.
     * cy est incrémenté par addition (évite la multiplication row*ystep).
     * La vérification render_abort est faite une fois par ligne seulement
     * pour ne pas surcharger le chemin critique.
     */
    int32_t cy = im_min;
    for (int row = 0; row < H; ++row, cy += ystep) {
        t_row_0 = timer_getTicks(timer);

        if (*render_abort)
            break;

        int32_t cx = re_min;
        uint32_t pixel_index = (uint32_t)row * W;

for (int col = 0; col < W; ++col, cx += xstep, ++pixel_index) {
#if USE_CPU
            fractal_slot_t *slot = fractal_irq_get_slot0();
            slot->job.iter = ITER_MAX;
            slot->job.pixel_index = pixel_index;

            uint32_t t0 = timer_getTicks(timer);
            int value = mandelbrot_fractal(cx, cy, ITER_MAX);
            uint32_t t1 = timer_getTicks(timer);

            uint32_t color = mandelbrot_color(value, ITER_MAX);
            uint32_t t2 = timer_getTicks(timer);

            Xil_Out32(fractal_irq_get_vram_base() + (pixel_index << 2), color);
            uint32_t t3 = timer_getTicks(timer);

            fractal_slot_trace_t *tr = &slot->trace;
            trace_add(&tr->read_total_ticks,   &tr->read_max_ticks,   timer_elapsedTicks(t0, t1));
            trace_add(&tr->color_total_ticks,  &tr->color_max_ticks,  timer_elapsedTicks(t1, t2));
            trace_add(&tr->write_total_ticks,  &tr->write_max_ticks,  timer_elapsedTicks(t2, t3));
            trace_add(&tr->isr_total_ticks, &tr->isr_max_ticks, timer_elapsedTicks(t0, t3));
            tr->isr_count++;
#else
            fractal_irq_submit(cx, cy, ITER_MAX, pixel_index);
#endif
        }

        uint32_t row_dt = timer_elapsedTicks(t_row_0, timer_getTicks(timer));
        if (row_dt > t_row_worst) t_row_worst = row_dt;

        if (*render_abort) break;
    }

    t_submit_1 = timer_getTicks(timer);
    t_submit_1 = timer_getTicks(timer);
    t_wait_0   = t_submit_1;


    fractal_irq_wait_all();

    t_wait_1  = timer_getTicks(timer);
    t_frame_1 = t_wait_1;

    g_fractal_trace.submit_ticks = timer_elapsedTicks(t_submit_0, t_submit_1);
    g_fractal_trace.wait_ticks = timer_elapsedTicks(t_wait_0,   t_wait_1);
    g_fractal_trace.frame_ticks = timer_elapsedTicks(t_frame_0,  t_frame_1);
    g_fractal_trace.submit_row_worst = t_row_worst;
}
