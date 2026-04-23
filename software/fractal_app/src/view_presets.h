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
    { -1072648212, 24, 686 },           // 1 Flower
    { -949567038, -826219, 1340 },      // 2 Julia Island
    { -400411369, -58651138, 6490368 }, // 3 Seahorse Valley
    { -183342171, 330451130, 871120 },  // 4 Spirals
    { -200816251, 354182788, 4153808 }, // 5 Starfish
    { -413074564, -61866804, 3288 },    // 6 Sun
    { -111665000, 595463574, 93532 },   // 7 Tendrils
    { -934006683, -101473, 182684 },    // 8 Tree
    { 0, 0, 230584298 }                 // 9 Black (debug)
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