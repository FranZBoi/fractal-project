# fractal-project

![alt text](mandelbrot_scatter.png)

## Export project to GIT

Execute in tcl console:

```tcl
cd C:/tom-ws/fractal-project/hardware
set proj_file FractalProject.tcl
write_project_tcl -no_copy_sources -use_bd_files -force $proj_file
```

## Restore vivado from project TCL git

```zsh
vivado -mode batch -source FractalProject.tcl
```

## TODO

Timing
- Faire un "save-screen" de ce qu'on voit avec le mauvais timing, comparer avec une clock générale a 50MHz.
- Solution possible: Faire tourner le fractal_calc a ~50MHz, le reste reste à 100MHz

Couleur en materiel
- LUT table entière = nombre iter

Mesures
- Courbe de parallèlisation vs temps gagné (un nom de théorème a retrouver)
- Mesure du temps entre les différentes version
    - fractal en C
    - fractal 1 processeur
    - fractal 1 processeur interruption
    - fractal 10 processeur / avec ou sans interruption

Ne pas recalculer tout quand on bouge
- shift du framebuffer en materiel, avec une commande pour shift à droite/gauche/top/bottom
