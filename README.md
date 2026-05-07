# fractal-project

![alt text](mandelbrot_scatter.png)

Rapport: [rapport_fpga.pdf](rapport_fpga.pdf)

## Structure du projet

- `code_C/` : essais en C liés au projet.
- `data/` : données utilisées ou générées pendant le développement.
- `docs/` : documentation utile au projet.
- `hardware/` : partie matérielle du projet Vivado, avec le design MicroBlaze et les IP personnalisées.
  - `hardware/ip_repo/` : dépôt des IP, notamment `fractal_coprocessor` et `vga_controller`.
- `mesures/` : résultats de mesures et graphiques de performance.
- `python/` : scripts Python utilisés pour les tests, mesures ou génération de graphes.
- `rapport/` : sources du rapport final.
- `software/` : application embarquée et plateforme MicroBlaze
