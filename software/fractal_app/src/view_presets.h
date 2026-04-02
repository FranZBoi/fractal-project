#ifndef VIEW_PRESETS_H
#define VIEW_PRESETS_H

#include <stdint.h>
#include "mandelbrot.h"

/*
 * Un preset = centre (re, im) + largeur visible sur l'axe réel.
 * La hauteur est déduite automatiquement avec le ratio W/H.
 */
typedef struct {
    int32_t center_re;
    int32_t center_im;
    int32_t re_span;
} view_preset_t;

static const view_preset_t g_view_presets[9] = {
    { (int32_t)(-0.10714993602959 * SCALE), (int32_t)(-0.91210639328364 * SCALE), (int32_t)(0.00000005477340 * SCALE) }, // 1
    { (int32_t)(-0.74732528973769 * SCALE), (int32_t)( 0.08281036681325 * SCALE), (int32_t)(0.00032938203600 * SCALE) }, // 2
    { (int32_t)(-0.10110000000000 * SCALE), (int32_t)( 0.95630000000000 * SCALE), (int32_t)(0.01000000000000 * SCALE) }, // 3
    { (int32_t)(-1.25066000000000 * SCALE), (int32_t)( 0.02012000000000 * SCALE), (int32_t)(0.05000000000000 * SCALE) }, // 4
    { (int32_t)( 0.00164372197115 * SCALE), (int32_t)(-0.82246763329888 * SCALE), (int32_t)(0.00300000000000 * SCALE) }, // 5
    { (int32_t)(-0.77568377000000 * SCALE), (int32_t)( 0.13646737000000 * SCALE), (int32_t)(0.00100000000000 * SCALE) }, // 6
    { (int32_t)(-1.76877883300000 * SCALE), (int32_t)( 0.00173899600000 * SCALE), (int32_t)(0.00050000000000 * SCALE) }, // 7
    { (int32_t)( 0.27400000000000 * SCALE), (int32_t)( 0.48200000000000 * SCALE), (int32_t)(0.02000000000000 * SCALE) }, // 8
    { (int32_t)(-1.94115000000000 * SCALE), (int32_t)( 0.00000000000000 * SCALE), (int32_t)(0.10000000000000 * SCALE) }  // 9
};

static inline void set_view_from_center_span(int32_t *re_min, int32_t *re_max,
                                             int32_t *im_min, int32_t *im_max,
                                             int32_t center_re, int32_t center_im,
                                             int32_t re_span)
{
    int32_t re_half = re_span / 2;
    int32_t im_span = (int32_t)(((int64_t)re_span * H) / W);
    int32_t im_half = im_span / 2;

    *re_min = center_re - re_half;
    *re_max = center_re + re_half;
    *im_min = center_im - im_half;
    *im_max = center_im + im_half;
}

static inline void apply_view_preset(int index, int32_t *re_min, int32_t *re_max, int32_t *im_min, int32_t *im_max)
{
    if (index < 0 || index >= 9)
        return;

    set_view_from_center_span(re_min, re_max, im_min, im_max,g_view_presets[index].center_re,g_view_presets[index].center_im,g_view_presets[index].re_span);
}

#endif // VIEW_PRESETS_H