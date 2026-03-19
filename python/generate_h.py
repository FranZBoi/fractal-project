import numpy as np

W = 100
H = 100
Q_FRAC = 29
ITER_MAX = 1000

HEADER_FILE = "fractal_pixels.h"
ARRAY_NAME = "fractal_pixels"

SCALE = 1 << Q_FRAC
ESCAPE2_RAW = 4 << (2 * Q_FRAC)
ROUND = 1 << (Q_FRAC - 1)

def mandelbrot(cx: int, cy: int) -> int:
    zx = 0
    zy = 0

    for n in range(ITER_MAX):
        xx = zx * zx
        yy = zy * zy

        if xx + yy > ESCAPE2_RAW:
            return n

        xy = zx * zy

        nx = ((xx - yy + ROUND) >> Q_FRAC) + cx
        ny = (((xy << 1) + ROUND) >> Q_FRAC) + cy

        if (
            nx > 2 * SCALE or nx < -2 * SCALE or
            ny > 2 * SCALE or ny < -2 * SCALE
        ):
            return n + 1

        zx = nx
        zy = ny

    return ITER_MAX

def apply_hot(v: np.ndarray) -> np.ndarray:
    v = v.astype(np.int32)
    r = np.clip(v * 3,       0, 255).astype(np.uint8)
    g = np.clip(v * 3 - 255, 0, 255).astype(np.uint8)
    b = np.clip(v * 3 - 510, 0, 255).astype(np.uint8)
    return np.stack([r, g, b], axis=-1)

def rgb888_to_rgb444(rgb: np.ndarray) -> np.ndarray:
    r4 = (rgb[:, :, 0] >> 4).astype(np.uint16)
    g4 = (rgb[:, :, 1] >> 4).astype(np.uint16)
    b4 = (rgb[:, :, 2] >> 4).astype(np.uint16)
    return (r4 << 8) | (g4 << 4) | b4

def generate_fractal_rgb444() -> np.ndarray:
    grid = np.zeros((H, W), dtype=np.int32)

    xmin = -2 * SCALE
    ymin = -2 * SCALE
    xstep = (4 * SCALE) // (W - 1)
    ystep = (4 * SCALE) // (H - 1)

    for row in range(H):
        y = ymin + row * ystep
        for col in range(W):
            x = xmin + col * xstep
            grid[row, col] = mandelbrot(x, y)

    interior = (grid == ITER_MAX)

    log_iter = np.log1p(grid.astype(np.float32))
    log_iter[interior] = 0.0

    max_val = log_iter.max()
    if max_val > 0:
        normalized = (log_iter / max_val * 255).astype(np.uint8)
    else:
        normalized = np.zeros((H, W), dtype=np.uint8)

    rgb = apply_hot(normalized)
    rgb[interior] = [0, 0, 0]

    rgb = np.flipud(rgb)

    rgb444 = rgb888_to_rgb444(rgb)
    return rgb444

def write_header(pixel_data: np.ndarray) -> None:
    with open(HEADER_FILE, "w", encoding="utf-8") as f:
        f.write("#ifndef FRACTAL_PIXELS_H\n")
        f.write("#define FRACTAL_PIXELS_H\n\n")
        f.write("#include <stdint.h>\n\n")
        f.write(f"#define FRACTAL_W {W}\n")
        f.write(f"#define FRACTAL_H {H}\n\n")
        f.write(f"static const uint16_t {ARRAY_NAME}[FRACTAL_H][FRACTAL_W] = {{\n")

        for row in range(H):
            f.write("    {")
            for col in range(W):
                value = int(pixel_data[row, col])
                if col < W - 1:
                    f.write(f"0x{value:03X}, ")
                else:
                    f.write(f"0x{value:03X}")
            if row < H - 1:
                f.write("},\n")
            else:
                f.write("}\n")

        f.write("};\n\n")
        f.write("#endif\n")

pixels = generate_fractal_rgb444()
write_header(pixels)

print(f"Header généré : {HEADER_FILE}")
print(f"Résolution : {W}x{H}")
print(f"ITER_MAX : {ITER_MAX}")
