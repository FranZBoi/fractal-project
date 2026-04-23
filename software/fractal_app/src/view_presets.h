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
    { -335495602, -10979289, 1361098 }, // 1 Seahorse Valley
    { -123724672, 151125727, 1088900 }, // 2 Spirals
    { -474776939, -397910, 684 },       // 3 Julia Island
    { -150899518, 172543898, 696882 },  // 4 Starfish
    { -338379101, -10940404, 1070 },    // 5 Sun
    { -520644476, -692, 1342 },         // 6 Tree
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