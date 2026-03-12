import numpy as np

# Paramètres Q format
Q_INT  = 3 # 4 ? bit de signe
Q_FRAC = 28   # Q3.28 → total 31 bits + 1 signe = 32 bits

iter_max = 10000
n_samples = 23400  # nombre de points aléatoires

# Calcul Mandelbrot
def mandelbrot(c, max_iter):
    z = 0
    n = 0
    while abs(z) <= 2 and n < max_iter:
        z = z*z + c
        n += 1
    return n

# Conversion virgule fixe Q3.28
scale = 2 ** Q_FRAC          # = 2^28
max_val = (2**31 - 1)        # valeur max d'un entier signé 32 bits

# Génération aléatoire dans [-2.0, 2.0]
rng = np.random.default_rng(42)
xs = rng.uniform(-2.0, 2.0, n_samples)
ys = rng.uniform(-2.0, 2.0, n_samples)

with open("fractal_vectors.txt", "w") as f:
    for x, y in zip(xs, ys):
        # Conversion en Q3.28 (entier signé 32 bits)
        x_vf = int(x * scale)
        y_vf = int(y * scale)

        # Vérification que ça ne dépasse pas 32 bits signé
        x_vf = max(-2**31, min(2**31 - 1, x_vf))
        y_vf = max(-2**31, min(2**31 - 1, y_vf))

        # Reconversion exacte depuis l'entier (pour avoir la vraie valeur Q3.28)
        x_exact = x_vf / scale
        y_exact = y_vf / scale

        result = mandelbrot(x_exact + 1j*y_exact, iter_max)
        f.write(f"{x_vf}, {y_vf}, {iter_max}, {result}\n")

print("Fichier généré !")
