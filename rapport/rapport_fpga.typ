// Rapport FPGA - Moteur Fractal Mandelbrot
// Tom Andrivet / Francesco Corvaglia - HEPIA HES-SO 2025-2026

#set document(
  title: "Moteur Fractal Mandelbrot sur FPGA",
  author: ("Tom Andrivet", "Francesco Corvaglia"),
)

#set page(
  paper: "a4",
  margin: (top: 2.5cm, bottom: 2.5cm, left: 2.5cm, right: 2.5cm),
)

#set text(size: 11pt, lang: "fr")
#set par(justify: true, leading: 0.65em)
#set heading(numbering: "1.1")

#show heading.where(level: 1): it => {
  v(1.4em)
  text(weight: "bold", size: 13pt, it)
  v(0.1em)
  line(length: 100%, stroke: 0.5pt)
  v(0.3em)
}

#show heading.where(level: 2): it => {
  v(0.9em)
  text(weight: "bold", size: 11.5pt, it)
  v(0.2em)
}

#show heading.where(level: 3): it => {
  v(0.6em)
  text(weight: "bold", size: 11pt, it)
  v(0.1em)
}

#show raw.where(block: true): it => block(
  fill: rgb("#F8F8F8"),
  inset: 9pt,
  radius: 2pt,
  width: 100%,
  stroke: 0.4pt + rgb("#CCCCCC"),
  text(font: "Courier New", size: 8.5pt, it),
)

#let tbl(cols, hdr, rows) = figure(
  table(
    columns: cols,
    fill: (c, r) => if r == 0 { rgb("#E0E0E0") } else { white },
    stroke: 0.4pt + rgb("#AAAAAA"),
    inset: 7pt,
    table.header(..hdr.map(h => text(weight: "bold", h))),
    ..rows.flatten()
  )
)

// ─── PAGE DE TITRE ────────────────────────────────────────────────────────────

#set page(header: none, footer: none)

#v(4cm)
#text(size: 12pt)[HEPIA \ Projet sur FPGA]
#v(1.5cm)
#text(size: 20pt, weight: "bold")[Moteur Fractal Mandelbrot sur FPGA]
#v(0.5cm)
#v(3cm)
#line(length: 40%, stroke: 0.5pt)
#v(0.8cm)
#text(size: 11pt)[
  Tom Andrivet, Francesco Corvaglia \
  07.05.2026
]

#pagebreak()

// ─── CORPS DU RAPPORT ─────────────────────────────────────────────────────────

#set page(
  header: [
    #set text(size: 8pt)
    #grid(columns: (1fr, 1fr),
      align(left)[Moteur Fractal Mandelbrot sur FPGA],
      align(right)[HEPIA 2026])
    #line(length: 100%, stroke: 0.4pt)
  ],
  footer: [
    #line(length: 100%, stroke: 0.4pt)
    #set text(size: 8pt)
    #grid(columns: (1fr, 1fr),
      align(left)[Tom Andrivet / Francesco Corvaglia],
      align(right)[Page #context counter(page).display()])
  ]
)
#counter(page).update(1)

// ─────────────────────────────────────────────────────────────────────────────
= Description du problème
// ─────────────────────────────────────────────────────────────────────────────

Le projet consiste à calculer et afficher l'ensemble de Mandelbrot sur un écran VGA (640x480) connecté à une FPGA Nexys Video (Artix-7 XC7A200T). La navigation (zoom, déplacement, presets de vues) est commandée depuis un PC avec une liaison UART.

L'ensemble de Mandelbrot est défini par l'itération $z_(n+1) = z_n^2 + c$, $c in CC$. Pour chaque pixel, on compte le nombre d'itérations avant que $|z|^2 > 4$. Ce calcul est indépendant d'un pixel à l'autre, ce qui permet de le paralléliser sur plusieurs CPUs matériels.

Le principal problème est la représentation des coordonnées en virgule fixe avec une précision suffisante pour les zooms profonds, tout en maintenant un débit de calcul suffisant (jusqu'à 10'000 itérations pour 307'200 pixels par frame).

#tbl(
  (2fr, 3fr),
  ("Paramètre", "Valeur"),
  (
    [Résolution], [640 x 480 px - 307'200 pixels/frame],
    [Itérations max (ITER_MAX)], [10'000, configurable à la compilation],
    [Représentation], [Q2.29 en entrée (32 bits), Q2.40 en interne (48 bits)],
    [VGA], [60 Hz, framebuffer],
    [Interface], [UART : flèches, +/-, presets 1-9, reset, affichage coordonnées],
  )
)

#pagebreak()

// ─────────────────────────────────────────────────────────────────────────────
= Architecture globale
// ─────────────────────────────────────────────────────────────────────────────

Le système est construit autour du soft-core MicroBlaze, connecté via un AXI4 Interconnect à plusieurs IPs.

#figure(
  image("/rapport/schema_bloc.png", width: 88%),
  caption: [Schéma bloc de l'architecture implémentée],
)

== MicroBlaze

Exécute la boucle principale en C : réception des commandes UART, calcul des bornes de la fenêtre courante en Q2.29, envoi des pixels aux coprocesseurs via AXI4-Lite, et écriture des couleurs résultantes dans le framebuffer. Il reçoit une interruption par le/les coprocesseur/s à la fin de chaque calcul.

La logique de navigation est entièrement logicielle. Le zoom s'applique par facteur 4/5 (zoom avant) ou 5/4 (zoom arrière) centré sur la vue courante. La fonction `apply_zoom()` vérifie que les bornes restent représentables en `int32` avant d'appliquer le changement.

== Fractal Coprocessor (IP custom)

Le MicroBlaze écrit les coordonnées $(c_x, c_y)$ et le nombre d'itérations dans les registres, puis déclenche le calcul. À la fin, une interruption est envoyée au MicroBlaze qui lit le résultat (nombre d'itérations ou la couleur directement). 

== VGA Controller (IP custom)

Génère les signaux Hsync et Vsync et lit séquentiellement le framebuffer pour produire le flux RGB vers l'écran. Le MicroBlaze écrit les couleurs calculées directement dans le framebuffer à l'adresse `pixel_index x 4` via l'AXI4-Lite.

== Timer

IP AXI Timer Xilinx, 32 bits, 100 MHz. Utilisé pour mesurer les durées des différentes phases de calcul et d'affichage.

// ─────────────────────────────────────────────────────────────────────────────
= Architecture détaillée du Fractal Coprocessor
// ─────────────────────────────────────────────────────────────────────────────

Le coprocesseur est composé de trois blocs hiérarchiques : `fractal_coprocessor` (top-level AXI), `fractal_regs` (banque de registres et instanciation du coeur), et `fractal_calc` (coeur de calcul). Le schéma ci-dessous détaille leur organisation interne.

#figure(
  image("schema_coproc.png", width: 96%),
  caption: [Architecture détaillée du Fractal Coprocessor],
)

== `fractal_coprocessor` - top-level

`axi4lite_if` gère le bus AXI, et donne a `fractal_regs` une interface simplifié d'écriture et de lecture.

== `fractal_regs` - banc de registres

Décode les adresses internes et gère 7 registres mappés en mémoire. Instancie `fractal_calc` et connecte ses entrées/sorties aux registres.

#tbl(
  (auto, 1.5fr, auto, 3fr),
  ("Offset", "Nom", "Accès", "Description"),
  (
    [0x00], [`REG_X`],       [R/W], [Coordonnée $c_x$ - Q2.29, 32 bits signés],
    [0x04], [`REG_Y`],       [R/W], [Coordonnée $c_y$ - Q2.29, 32 bits signés],
    [0x08], [`REG_ITER`],    [R/W], [Nombre d'itérations maximum],
    [0x0C], [`REG_RESULT`],  [RO],  [Nombre d'itérations avant divergence],
    [0x10], [`REG_STATUS`],  [RO],  [bit0 = busy, bit1 = done, bit2 = irq_pending, bit3 = irq_enable],
    [0x14], [`REG_COMMAND`], [W],   [bit0 = start, bit1 = irq_enable, bit2 = clear_done],
    [0x18], [`REG_COLOR`],   [RO],  [Couleur RGB 4:4:4 (12 bits) issue de la ROM palette],
  )
)

Séquence d'utilisation côté MicroBlaze :
+ Écrire `REG_X`, `REG_Y`, `REG_ITER`
+ Écrire `REG_COMMAND` avec bit0=1 (start) et bit1=1 (irq_enable)
+ Attendre l'interruption
+ Lire `REG_RESULT` et `REG_COLOR`
+ Écrire `REG_COMMAND` avec bit2=1 (clear_done)

`irq_o` est le ET logique de `irq_pending` (bit2) et `irq_enable` (bit3) de `REG_STATUS`.

== `fractal_calc` - calculateur

Implémente l'algorithme de Mandelbrot en virgule fixe avec une FSM à 11 états. Les trois multiplications nécessaires par itération ($z_x^2$, $z_y^2$, $z_x z_y$) sont séquencées dans des états distincts pour diminuer la complexité combinatoire par cycle d'horloge.

=== Représentation numérique

Les entrées `x_i` et `y_i` sont en Q2.29 (32 bits signés, plage ±2). En interne, `cx`, `cy`, `zx`, `zy` sont sur 48 bits en Q2.40. Au chargement dans l'état IDLE, les entrées sont décalées de 11 bits vers la gauche (`PRECISION_DIFF = INTERNAL_Q_FRAC - Q_FRAC = 40 - 29`). Les produits intermédiaires sont calculés sur 96 bits avant retronquage.

```vhdl
cx <= shift_left(resize(signed(x_i), INTERNAL_WIDTH), PRECISION_DIFF);
cy <= shift_left(resize(signed(y_i), INTERNAL_WIDTH), PRECISION_DIFF);
```

=== FSM

Chaque itération Mandelbrot occupe 6 cycles (ITER_MUL_XX -> ITER_MUL_YY -> ITER_MUL_XY -> ITER_ESCAPE -> ITER_NEXT -> ITER_LIMIT). Les états WAIT_ROM absorbent la latence de 3 cycles de la BRAM pour la palette de couleur.

#tbl(
  (1.6fr, 3.4fr),
  ("État", "Description"),
  (
    [`IDLE`],         [Attente de `start_i = '1'`. Chargement de cx, cy avec décalage de 11 bits. Mise à zéro de zx, zy, iter_count, xx_reg, yy_reg, xy_reg, nx_reg, ny_reg.],
    [`ITER_MUL_XX`],  [Si `iter_count >= iter_max` : `result_reg <= iter_max`, aller à `WAIT_ROM_1`. Sinon : `xx_reg <= zx x zx` (96 bits).],
    [`ITER_MUL_YY`],  [`yy_reg <= zy x zy` (96 bits).],
    [`ITER_MUL_XY`],  [`xy_reg <= zx x zy` (96 bits).],
    [`ITER_ESCAPE`],  [Si `xx_reg + yy_reg > ESCAPE_C` (i.e. $|z|^2 > 4$) : `result_reg <= iter_count`, aller à `WAIT_ROM_1`. Sinon : aller à `ITER_NEXT`.],
    [`ITER_NEXT`],    [`nx_reg <= (xx_reg - yy_reg + ROUND) >> 40 + cx`. `ny_reg <= (2 x xy_reg + ROUND) >> 40 + cy`.],
    [`ITER_LIMIT`],   [Si `|nx_reg| > LIMIT_C` ou `|ny_reg| > LIMIT_C` (clamp $|z| > 2$) : `result_reg <= iter_count + 1`, aller à `WAIT_ROM_1`. Sinon : `zx <= nx_reg`, `zy <= ny_reg`, `iter_count++`, retour à `ITER_MUL_XX`.],
    [`WAIT_ROM_1`],   [Présentation de l'adresse ROM : `result_reg[13:0]`.],
    [`WAIT_ROM_2`],   [Attente pipeline BRAM (cycle 2/3).],
    [`WAIT_ROM_3`],   [Capture de `rom_dout[11:0]` dans `color_reg`.],
    [`DONE`],         [`done_o <= '1'` pendant 1 cycle. Retour à `IDLE`.],
  )
)

=== Palette ROM BRAM

`result_reg[13:0]` est utilisé comme adresse dans une ROM BRAM (IP Xilinx Block Memory Generator, 14 bits d'adresse, 12 bits de données). La ROM est initialisée via un fichier `.coe` (généré à partir d'une représentation Python du set) à la synthèse. La latence de 3 cycles de la BRAM est absorbée par les états WAIT_ROM_1/2/3. La couleur produite est en RGB 4:4:4 (12 bits), stockée dans `REG_COLOR`.

// ─────────────────────────────────────────────────────────────────────────────
= Performances
// ─────────────────────────────────────────────────────────────────────────────
Toutes les mesures sont effectuées sur la Nexys Video (100 MHz), frame 640x480. Le profiler C mesure les durées via le Timer AXI et affiche les résultats sur l'UART après chaque frame via `fractal_trace_print()`.

Phases mesurées :

*Niveau frame*

- `frame_ticks` : durée totale (submit + wait)
- `submit_ticks` : durée de soumission de tous les pixels au(x) coprocesseur(s), incluant l'appel au scheduler pour chaque pixel
- `submit_row_worst` : pire durée de soumission d'une ligne entière de pixels
- `wait_ticks` : durée d'attente des derniers résultats après soumission complète

*Scheduler (agrégé sur tous les appels de la frame)*

- `sched_total_ticks` / `sched_max_ticks` : temps total et pire cas passé dans le scheduler par appel à `fractal_irq_submit()` (recherche de slot libre ou mise en queue)
- `sched_count` : nombre total d'appels au scheduler (= nombre de pixels)
- `sched_spin_count` : nombre total de tours de spin-wait subis lorsque ni slot libre ni place en queue n'était disponible

*Par coprocesseur - intérieur de l'ISR (agrégé sur tous les jobs traités)*

- `isr_total_ticks` / `isr_max_ticks` : durée totale et pire cas de l'ISR
- `read_total_ticks` / `read_max_ticks` : lecture du résultat (`fractal_result()`) et acquittement (`fractal_ack()`) - ou uniquement l'acquittement en mode `USE_COLOR_COPRO`
- `color_total_ticks` / `color_max_ticks` : calcul de la couleur finale par CPU (`mandelbrot_color()`) en mode `USE_COLOR_CPU`, ou lecture du registre couleur hardware en mode `USE_COLOR_COPRO`
- `write_total_ticks` / `write_max_ticks` : écriture du pixel dans le framebuffer via `Xil_Out32()`
- `isr_count` : nombre de jobs traités par ce coprocesseur pendant la frame

== Résultats de mesure

=== Temps de frame complet

#figure(image("/mesures/graphs/01_temps_frame_complete.png"), caption: [Temps d'affichage d'une frame complète])

Le passage de 1 à 10 coprocesseurs réduit le temps de frame d'un facteur 4 environ, quelle que soit le preset. Avec 10 coprocesseurs, les quatre preset se situent entre 5.6s et 8.3s, contre 6.0s à 38.5s avec un seul coprocesseur. Le Preset 3 est le plus pénalisant avec 1 coprocesseur (37.66s en couleur copro, 38.53s en couleur CPU), car il concentre un grand nombre d'itérations par pixel ; le gain apporté par les 10 coprocesseurs y est donc le plus important.

=== Répartition des coûts instrumentés

#figure(image("/mesures/graphs/02_parties_sur_frame_complete_pct.png"), caption: [Coûts instrumentés par rapport à une frame complète])

Le scheduler prend le plus de temps de frame dans toutes les configurations. Il représente entre 30% (Preset 1, 10 copro) et 95% (Mandelbrot, 1 copro) du temps total. Ce coût correspond à pousser le job dans la queue, multiplié par les 307'200 pixels. Avec 10 coprocesseurs, la part du scheduler baisse sensiblement car les slots se libèrent plus vite, ce qui réduit le spin-wait. Les coûts ISR (Read+Ack, Color, FB write) deviennent alors proportionnellement plus visibles, notamment pour les presets avec un faible nombre d'itérations.

=== Proportions internes du temps ISR

#figure(image("/mesures/graphs/03_proportions_isr_100pct.png"), caption: [Proportions internes du temps ISR coprocesseur])

En mode couleur CPU, la partie couleur est d'environ 35-50% du temps ISR (calcul `mandelbrot_color()` sur le MicroBlaze), tandis qu'en mode couleur coprocesseur elle se réduit à une simple lecture de registre ($approx$20-25%). La phase Read+Ack est stable autour de 20-25% dans tous les cas. La phase framebuffer write reste petite ($approx$5-15%). La fraction Other (overhead d'entrée/sortie d'ISR, mise à jour des compteurs, démarrage du job suivant) représente entre 15% et 50% selon le preset. Elle est proportionnellement plus grande pour les presets à forte charge itérative (Preset 3) où le temps absolu de l'ISR est plus court relativement au reste.

=== Répartition des jobs entre les 10 coprocesseurs

#figure(image("/mesures/graphs/04_distribution_pixels_10_copro.png"), caption: [Répartition des pixels/jobs entre les 10 coprocesseurs])

La distribution est très déséquilibrée. Le coprocesseur 0 traite à lui seul entre 45% et 87% des pixels selon le preset. Ce déséquilibre montre la loi d'Amdahl. Le temps que le prochain pixel soit envoyé au prochain coprocesseur, le premier coprocesseur a déjà terminé. Pour les presets plus lourds (Preset 2, Preset 3), les temps de calcul sont plus longs, les autres coprocesseurs reçoivent davantage de jobs.

=== Surcoût de la coloration CPU

#figure(image("/mesures/graphs/05_surcout_couleur_cpu_pct.png"), caption: [Surcoût de la coloration CPU vs coprocesseur])

Le calcul de la couleur par le CPU coûte entre 2.3% et 17.4% du temps de la frame selon le preset et le nombre de coprocesseurs. Le surcoût est plus élevé avec 10 coprocesseurs qu'avec 1 coprocesseur pour les preset légers (Preset 1, Preset 2).

=== Speedup et loi d'Amdahl

#figure(image("/mesures/graphs/06_amdhal.png"), caption: [Speedup en fonction du nombre de coprocesseurs])

Le speedup mesuré sur le preset Mandelbrot plafonne autour de 4x pour 10 coprocesseurs. Ce plafonnement s'explique par la loi d'Amdahl : la partie non parallélisable (le scheduler principalement) borne le gain maximal. La courbe couleur coprocesseur est légèrement supérieure à la courbe couleur CPU, ce qui confirme que déplacer le calcul de la couleur en materiel libère du temps CPU dans chaque ISR et améliore le débit. Au-delà de 7-8 coprocesseurs, la pente s'aplatit, indiquant que le scheduler devient le goulot d'étranglement du système.


#figure(image("/mesures/graphs/07_amdhal-tout-noir.png"), caption: [Speedup en fonction du nombre de coprocesseurs, avec que des pixels a 10'000 itérations])

Sur le preset "tout noir" (Preset 9), les courbes de couleur coprocesseur et couleur CPU sont quasiment pareil, ce qui montre que le calcul de la couleur n'a presque aucun impact lorsque tous les pixels atteignent 10'000 itérations. Le speedup reste proche de 1 jusqu'à 4 coprocesseurs, puis augmente seulement jusqu'à environ 2.3x avec 10 coprocesseurs.

== Précision Q2.29 vs Q2.40

En calcul interne Q2.29 pur, chaque multiplication tronque à 29 bits. L'erreur d'arrondi par itération est de l'ordre de $2^(-29) approx 1.9 times 10^(-9)$, et elle s'accumule. Pour ITER_MAX = 10'000, l'erreur cumulée peut atteindre $10^4 times 2^(-29) approx 2 times 10^(-5)$. À des niveaux de zoom où un pixel représente moins de $2 times 10^(-5)$ en coordonnée complexe, des pixels incorrects apparaissent.

Avec Q2.40 interne (48 bits), l'erreur par itération est $2^(-40) approx 9 times 10^(-13)$. L'erreur cumulée pour 10'000 itérations est $approx 10^(-8)$, en dessous du LSB Q2.29 en entrée ($2^(-29) approx 1.9 times 10^(-9)$). Aucun artefact n'est visible aux niveaux de zoom atteignables avec des coordonnées Q2.29.

Le surcoût est l'utilisation de registres 48 bits et de multiplicateurs 48x48->96 bits au lieu de 32x32->64 bits.

Le comparatif des erreurs avant/après est disponible:
- `mesures/tb_fractal_coproc_result_old.txt`
- `mesures/tb_fractal_coproc_result_new.txt`

// ─────────────────────────────────────────────────────────────────────────────
= Testbenches
// ─────────────────────────────────────────────────────────────────────────────

== `tb_fractal_coproc`

Teste `fractal_calc` tout seul. Lit un fichier CSV de vecteurs de référence (`fractal_vectors_colors.txt`) généré par le script Python (points exacts en Q2.29, généré à partir de float64), et compare pour chaque point $(c_x, c_y, "iter_max")$ le nombre d'itérations calculé et la couleur stockée dans la ROM BRAM.

Format du fichier de vecteurs :
```
# cx_q29, cy_q29, iter_max, result_attendu, #RRGGBB
-536870912, 0, 256, 256, #000000
 268435456, 0, 256,   3, #1A2B3C
```

Résultat affiché en console : `=== FINISHED === PASS=N  FAIL=M`.

== `tb_axi4lite_coproc`

Teste l'ensemble `fractal_coprocessor`. Simule un maître AXI4-Lite qui effectue la séquence complète : écriture REG_X/Y/ITER, CMD_START, attente IRQ, lecture REG_RESULT et REG_COLOR, CMD_CLEAR_DONE. Vérifie le respect du protocole AXI4-Lite (signaux valid/ready) et la cohérence entre IRQ et REG_STATUS.

== `tb_axi4lite_vga`

Teste le VGA Controller : écriture du framebuffer, vérification des signaux Hsync/Vsync, lecture séquentielle des pixels au rythme du balayage VGA.

== Génération du set en Python

Le dossier `python/` contient un script qui calcule l'ensemble de Mandelbrot en émulant la virgule fixe Q2.29 et génère les fichiers CSV de vecteurs de test. Un second script produit l'image PNG de référence (`mandelbrot_scatter.png`) pour une validation visuelle.

// ─────────────────────────────────────────────────────────────────────────────
= Problèmes rencontrés
// ─────────────────────────────────────────────────────────────────────────────

== Latence de la ROM BRAM

*Problème :* La couleur retournée par le coprocesseur était toujours `0x000`. La ROM BRAM Xilinx a une latence de 2 cycles d'horloge : l'adresse présentée au cycle N est disponible en sortie au cycle N+2. La FSM initiale passait directement de l'état de calcul à DONE sans attendre.

*Correction :* Ajout des états WAIT_ROM_1, WAIT_ROM_2, WAIT_ROM_3, absorbant les 3 cycles nécessaires (présentation adresse + 2 cycles pipeline BRAM).

== Limites de représentation Q2.29 au zoom/dézoom

*Problème :* Un dézoom excessif produisait un débordement `int32` sur les coordonnées. Un zoom trop profond produisait un pas `xstep` inférieur à 1 LSB, rendant tous les pixels noirs.

*Correction :* La fonction `apply_zoom()` vérifie les deux cas avant d'appliquer le zoom. Si les nouvelles bornes sortent de la plage `int32`, ou si le pas par pixel est inférieur à la résolution de l'écran, le zoom est refusé et un message est affiché sur UART.

// ─────────────────────────────────────────────────────────────────────────────
= Améliorations possibles
// ─────────────────────────────────────────────────────────────────────────────

== DMA pour l'écriture du framebuffer

Le MicroBlaze écrit chaque pixel dans le framebuffer via une transaction AXI4-Lite. Un AXI DMA permettrait des transferts en burst, réduisant le nombre de transactions d'un facteur égal à la longueur du burst. Prévu en bonus dans le cahier des charges initial, mais non implémenté par manque de temps.

== Précision 64 bits pour des zooms plus profonds

Le format Q2.29 en entrée limite le zoom utile à environ $2^(29) approx 5 times 10^8$. Une représentation Q2.61 (64 bits) repousserait cette limite à $approx 5 times 10^(18)$.

== Palette dynamique

La ROM BRAM est fixe à la synthèse. Une interface AXI permettant d'écrire le contenu de la ROM depuis le MicroBlaze permettrait de changer la palette sans re-synthétiser.

== Fractales alternatives

Seuls les états ITER_MUL_XX à ITER_LIMIT de `fractal_calc` sont spécifiques à Mandelbrot. L'ensemble de Julia ($c$ fixé, $z$ variable par pixel), le Burning Ship ou les Multibrot ($z^n + c$ pour $n > 2$) seraient implémentables en modifiant uniquement ces états.

// ─────────────────────────────────────────────────────────────────────────────
= Conclusion
// ─────────────────────────────────────────────────────────────────────────────

Le système calcule et affiche l'ensemble de Mandelbrot sur le VGA avec une navigation interactive via l'UART. L'accélération par rapport au calcul logiciel sur le MicroBlaze est mesurée via le Timer AXI et affichée après chaque frame. Le passage à 10 coprocesseurs en parallèle réduit le temps de calcul mais est limité par la phase de soumission AXI, non parallélisable. La représentation interne en Q2.40 élimine les artefacts visuels dus aux erreurs d'arrondi jusqu'aux limites du format d'entrée Q2.29.
