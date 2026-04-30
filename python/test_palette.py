import numpy as np
import matplotlib.pyplot as plt
from matplotlib.colors import ListedColormap
import math

# ==========================================
# 1. CALCUL DE LA FRACTALE (Moteur Numpy corrigé)
# ==========================================
def calc_mandelbrot_grid(width=800, height=600, max_iter=100):
    # Coordonnées pour un plan global de Mandelbrot
    x_min, x_max = -2.5, 1.0
    y_min, y_max = -1.2, 1.2
    
    x = np.linspace(x_min, x_max, width)
    y = np.linspace(y_min, y_max, height)
    X, Y = np.meshgrid(x, y)
    C = X + 1j * Y
    Z = np.zeros_like(C)
    
    # Matrice qui stockera le nombre d'itérations
    div_time = np.full(C.shape, max_iter, dtype=int)
    
    # Masque des points qui ne se sont pas encore échappés
    mask = np.full(C.shape, True, dtype=bool)
    
    for i in range(max_iter):
        Z[mask] = Z[mask]**2 + C[mask]
        
        # Trouver les points qui viennent juste de diverger
        diverged = np.abs(Z[mask]) > 2
        
        # Créer un masque global pour mettre à jour l'image finale
        diverged_global = np.zeros(C.shape, dtype=bool)
        diverged_global[mask] = diverged
        
        div_time[diverged_global] = i
        
        # On désactive les points qui ont divergé pour accélérer le calcul
        mask[diverged_global] = False
        
    return div_time

# ==========================================
# 2. GÉNÉRATEURS DE PALETTES (RGB 0-255)
# ==========================================
def palette_smooth(i, max_iter):
    if i == max_iter: return (0, 0, 0)
    freq = 0.1
    r = int(math.sin(freq * i + 0) * 127 + 128)
    g = int(math.sin(freq * i + 2) * 127 + 128)
    b = int(math.sin(freq * i + 4) * 127 + 128)
    return (r, g, b)

def palette_fire(i, max_iter):
    if i == max_iter: return (0, 0, 0)
    t = (i % 64) / 63.0 
    if t < 0.33:
        return (int(t*3*255), 0, 0)
    elif t < 0.66:
        return (255, int((t-0.33)*3*255), 0)
    else:
        return (255, 255, int((t-0.66)*3*255))

def palette_electric_blue(i, max_iter):
    if i == max_iter: return (0, 0, 0)
    t = (i % 128) / 127.0
    r = int(t * t * 255) 
    g = int(t * 255)     
    b = int((1.0 - (1.0-t)**3) * 255) 
    return (r, g, b)

def palette_neon_pink(i, max_iter):
    if i == max_iter: return (0, 0, 0)
    freq = 0.05
    r = int(math.sin(freq * i + 0) * 127 + 128)
    g = int(math.sin(freq * i + 3.14) * 127 + 128) 
    b = 255 
    return (r, g, b)

def palette_zebra(i, max_iter):
    if i == max_iter: return (0, 0, 0)
    val = 255 if (i % 10) < 5 else 0
    return (val, val, val)

# ==========================================
# 3. AFFICHAGE DES 5 PALETTES SIMULTANÉMENT
# ==========================================
def create_cmap(generator, max_iter):
    # Transformation des couleurs 0-255 vers un format matplotlib (0.0-1.0)
    colors = [generator(i, max_iter) for i in range(max_iter + 1)]
    colors_float = [(r/255.0, g/255.0, b/255.0) for r, g, b in colors]
    return ListedColormap(colors_float)

print("Calcul de Mandelbrot en cours... (Patientez quelques secondes)")
max_iter = 100 
iters = calc_mandelbrot_grid(width=800, height=600, max_iter=max_iter)

palettes = {
    "Smooth (Sinusoidal)": palette_smooth,
    "Fire Heatmap": palette_fire,
    "Electric Blue": palette_electric_blue,
    "Neon Pink / Purple": palette_neon_pink,
    "Zebra (B&W bands)": palette_zebra
}

fig, axes = plt.subplots(2, 3, figsize=(15, 10))
fig.canvas.manager.set_window_title("Choix de la Palette FPGA")
fig.suptitle("Comparaison des Palettes Mandelbrot", fontsize=18, fontweight='bold')

axes = axes.flatten()

for idx, (name, generator) in enumerate(palettes.items()):
    ax = axes[idx]
    cmap = create_cmap(generator, max_iter)
    ax.imshow(iters, cmap=cmap, origin='lower')
    ax.set_title(name, fontsize=14)
    ax.axis('off')

# Cacher le dernier graphique vide
axes[-1].axis('off')

plt.tight_layout()
print("Affichage de la fenêtre !")
plt.show()