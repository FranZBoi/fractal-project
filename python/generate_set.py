import pandas as pd
import matplotlib.pyplot as plt
import numpy as np

# Lecture du fichier
df = pd.read_csv("vectors.txt", header=None, names=["x_vf", "y_vf", "iter_max", "result"])

# Reconversion virgule fixe -> réel
scale = 2 ** 28
df["x"] = df["x_vf"] / scale
df["y"] = df["y_vf"] / scale

# Séparation set / hors set
in_set  = df[df["result"] == df["iter_max"]]
out_set = df[df["result"] != df["iter_max"]]

# Normalisation logarithmique des itérations pour mieux étaler les couleurs
log_iter = np.log1p(out_set["result"])
norm = plt.Normalize(vmin=log_iter.min(), vmax=log_iter.max())

# Nuage de points
fig, ax = plt.subplots(figsize=(8, 8), facecolor="black")
ax.set_facecolor("black")

sc = ax.scatter(out_set["x"], out_set["y"], c=log_iter, cmap="hot", s=5, norm=norm)
ax.scatter(in_set["x"],  in_set["y"],  color="black", s=5)

ax.set_title("Ensemble de Mandelbrot", color="white")
ax.set_xlabel("Re(c)", color="white")
ax.set_ylabel("Im(c)", color="white")
ax.tick_params(colors="white")
ax.set_xlim(-2, 2)
ax.set_ylim(-2, 2)
plt.tight_layout()
plt.savefig("mandelbrot_scatter.png", dpi=150)
plt.show()
