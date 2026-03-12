import numpy as np
from PIL import Image

W, H     = 480, 480
ITER_MAX = 10000

grid = np.zeros((H, W), dtype=np.int32)

with open("fractal_480x480.txt", "r") as f:
    for row in range(H):
        for col in range(W):
            line = f.readline()
            x_vf, y_vf, iter_max, result = map(int, line.strip().split(","))
            grid[row, col] = result

interior = (grid == ITER_MAX)
log_iter = np.log1p(grid.astype(np.float32))
log_iter[interior] = 0.0

max_val    = log_iter.max()
normalized = (log_iter / max_val * 255).astype(np.uint8)

def apply_hot(v):
    v = v.astype(np.int32)
    r = np.clip(v * 3, 0, 255).astype(np.uint8)
    g = np.clip(v * 3 - 255, 0, 255).astype(np.uint8)
    b = np.clip(v * 3 - 510, 0, 255).astype(np.uint8)
    return np.stack([r, g, b], axis=-1)

rgb = apply_hot(normalized)
rgb[interior] = [0, 0, 0]
rgb = np.flipud(rgb)

img = Image.fromarray(rgb, mode="RGB")
img.save("mandelbrot_480x480.png")
