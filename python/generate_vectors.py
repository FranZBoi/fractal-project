import numpy as np

Q_INT  = 2
Q_FRAC = 29   # Q3.28 -> total 31 bits + 1 signe = 32 bits

iter_max = 10000
n_samples = 10000

def load_palette(filename):
    colors = []
    with open(filename, "r") as f:
        for line in f:
            line = line.strip()
            if line.startswith("memory_") or not line:
                continue
            color_hex = line.rstrip(",;")
            colors.append(color_hex)
    return colors

palette = load_palette("palette_fire_10000.coe")

# Calcul Mandelbrot
def mandelbrot(c, max_iter):
    z = 0
    n = 0
    while abs(z) <= 2 and n < max_iter:
        z = z*z + c
        n += 1
    return n

# Conversion virgule fixe Q3.28
scale = 2 ** Q_FRAC   # = 2^28
max_val = (2**31 - 1) # valeur max d'un entier signé 32 bits

# Coordonnées haut gauche
x_min = -0.734497597  # Re (gauche)
y_max = 0.242721075   # Im (haut)

# Coordonnées bas droite
x_max = -0.731041987  # Re (droite)
y_min = 0.239506045   # Im (bas)

rng = np.random.default_rng(42)
xs = rng.uniform(x_min, x_max, n_samples)
ys = rng.uniform(y_min, y_max, n_samples)

with open("fractal_vectors.txt", "w") as f:
    for x, y in zip(xs, ys):
        x_vf = int(x * scale)
        y_vf = int(y * scale)

        x_vf = max(-2**31, min(2**31 - 1, x_vf))
        y_vf = max(-2**31, min(2**31 - 1, y_vf))

        x_exact = x_vf / scale
        y_exact = y_vf / scale

        result = mandelbrot(x_exact + 1j*y_exact, iter_max)
        
        color_index = min(result, len(palette) - 1)
        color = palette[color_index]

        f.write(f"{x_vf}, {y_vf}, {iter_max}, {result}, {color}\n")

print(f"Fichier généré avec {len(palette)} couleurs chargées")