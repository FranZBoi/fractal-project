# Moteur fractal Mandelbrot sur FPGA

Calcul et affichage en temps réel de l'ensemble de Mandelbrot sur une carte **Nexys Video (Artix-7)**,
avec un MicroBlaze qui répartit le travail entre **10 coprocesseurs VHDL faits maison**,
une sortie **VGA 640×480** et une navigation interactive par UART.

<p align="center">
  <img src="media/zoom.gif" alt="Zoom dans l'ensemble de Mandelbrot sur l'écran VGA" width="380">
  <br><em>Zoom filmé sur l'écran VGA, du set complet jusqu'au zoom maximal (vidéo accélérée)</em>
</p>

📄 **[Rapport complet (PDF)](rapport/rapport_fpga.pdf)**

## Points clés

- **Coprocesseur Mandelbrot en VHDL**, piloté par une FSM à 11 états, avec 6 cycles par itération et des multiplications 48×48 → 96 bits.
- **Virgule fixe** : coordonnées en entrée en Q2.29 (32 bits), calcul interne en Q2.40 (48 bits). L'erreur cumulée sur 10 000 itérations reste sous le LSB d'entrée, donc aucun artefact visible jusqu'au zoom maximal.
- **10 coprocesseurs en parallèle** sur bus AXI4-Lite, avec interruptions et un scheduler côté MicroBlaze.
- **Palette de couleurs en ROM BRAM** : la couleur peut être calculée en matériel (RGB 4:4:4) ou par le CPU, au choix à la compilation.
- **Contrôleur VGA** maison avec framebuffer.
- **Mesures de performance** au Timer AXI, et validation par testbenches VHDL contre des vecteurs de référence générés en Python.

## Architecture

![Schéma bloc](rapport/schema_bloc.png)

Le MicroBlaze reçoit les commandes UART, calcule la fenêtre courante et envoie chaque pixel `(cx, cy)` à un
coprocesseur libre. Chaque coprocesseur signale la fin du calcul par une interruption. Le MicroBlaze lit alors le
nombre d'itérations ou la couleur, puis l'écrit dans le framebuffer, que le contrôleur VGA lit en continu.

Le détail du coprocesseur (registres, FSM, ROM de palette) est dans le [rapport](rapport/rapport_fpga.pdf).

## Résultats

<p align="center">
  <img src="mesures/graphs/06_amdhal.png" alt="Speedup en fonction du nombre de coprocesseurs" width="600">
</p>

- Passer de 1 à 10 coprocesseurs réduit le temps de frame d'un **facteur 4 environ**. Selon le preset, une frame
  prend entre 5,6 et 8,3 s avec 10 coprocesseurs, contre 6,0 à 38,5 s avec un seul.
- Le speedup plafonne au-delà de 7 à 8 coprocesseurs, comme le prévoit la **loi d'Amdahl** : l'envoi des
  307 200 pixels sur le bus AXI, une partie non parallélisable, devient le goulot d'étranglement.
- Calculer la couleur en matériel libère entre 2 et 17 % du temps de frame par rapport au calcul par le CPU.

Toutes les mesures et les graphes sont dans [`mesures/`](mesures/).

## Galerie

Quelques-uns des presets accessibles avec les touches `1` à `9` :

![Presets](media/presets.jpg)

## Utilisation

Le firmware se commande depuis un terminal série :

| Touche | Action |
|---|---|
| Flèches | Déplacer la vue |
| `,` / `.` | Zoom avant / arrière |
| `1` à `9` | Presets de vues |
| `r` | Revenir à la vue initiale |
| `p` | Afficher les coordonnées courantes |

Les modes de calcul (CPU seul, 1 ou 10 coprocesseurs, couleur calculée par le CPU ou en matériel) se choisissent
dans [`software/fractal_app/src/config.h`](software/fractal_app/src/config.h).

## Structure

| Dossier | Contenu |
|---|---|
| `hardware/ip_repo/` | IP maison : `fractal_coprocessor` et `vga_controller` (VHDL, interface AXI4-Lite) |
| `hardware/designs/` | Block design Vivado (MicroBlaze, interconnect AXI, 10 coprocesseurs) |
| `hardware/tests/` | Testbenches VHDL (coprocesseur, AXI4-Lite, VGA) |
| `hardware/nexys-video.xdc` | Contraintes de la carte |
| `software/fractal_app/` | Application C du MicroBlaze (navigation, scheduler, interruptions, mesures) |
| `python/` | Génération des vecteurs de test, de la palette et de l'image de référence |
| `code_C/` | Prototype du calcul en virgule fixe, en C sur PC |
| `mesures/` | Relevés de performance et graphes |
| `rapport/` | Rapport (sources Typst et PDF) |

## Reconstruire le projet

Outils : **Vivado / Vitis 2024.2**, carte **Digilent Nexys Video** (`xc7a200tsbg484-1`).

1. Dans Vivado, créer un projet pour la Nexys Video et ajouter `hardware/ip_repo` au catalogue d'IP.
2. Importer le block design `hardware/designs/bd/microblaze_design/microblaze_design.bd` et les contraintes `hardware/nexys-video.xdc`.
3. Générer le bitstream, puis exporter le matériel (`.xsa`).
4. Dans Vitis, créer une plateforme à partir du `.xsa`, puis une application avec les sources de `software/fractal_app/src`.

## Auteurs

Tom Andrivet et Francesco Corvaglia. Projet FPGA, HEPIA (HES-SO Genève), 2026.
