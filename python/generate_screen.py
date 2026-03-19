W = 480
H = 480
Q_FRAC = 29
ITER_MAX = 1000
OUTPUT_FILE = "fractal_vectors.txt"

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

def generate_vectors() -> None:
    xmin = -2 * SCALE
    ymin = -2 * SCALE
    xstep = (4 * SCALE) // (W - 1)
    ystep = (4 * SCALE) // (H - 1)

    with open(OUTPUT_FILE, "w", encoding="utf-8") as f:
        for row in range(H):
            y = ymin + row * ystep

            for col in range(W):
                x = xmin + col * xstep
                result = mandelbrot(x, y)
                f.write(f"{x}, {y}, {ITER_MAX}, {result}\n")


generate_vectors()
print(f"Fichier généré : {OUTPUT_FILE}")
print(f"Résolution : {W}x{H}")
print(f"ITER_MAX : {ITER_MAX}")
