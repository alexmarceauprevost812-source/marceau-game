# Maquillage de la carte (pour Claude Code)

Alex a demandé de garder la même carte et de lui mettre un plus beau décor. Rien n'est déplacé, aucune collision ne change : `decor.gd` pose des textures sur les couleurs unies de `world.gd`.
Essayé sur une copie de `mon-fps` (commit 0886c7b) : 61 matériaux habillés, `tests/smoke.gd` passe. Voir `avant_apres.jpg`.

## Installation
1. Copier `assets_decor/*.png` dans `assets/decor/` et `decor.gd` dans `scripts/`.
2. Dans `scripts/main.gd` :

```gdscript
const Decor := preload("res://scripts/decor.gd")

# dans _build_environment(), après la création de sun :
Decor.ciel(env, sky_mat, sun)

# juste après world.call("build") :
Decor.maquiller(world)

# dans le palier du ciel, après sky_mat.sky_horizon_color = horizon :
Decor.nuit(sky_mat, night)
```

## Comment ça marche
- `maquiller(world)` lit `world.cache` (tous les matériaux de `mat()`) et choisit une texture d'après la couleur et l'usage : sol plat, toit en prisme métallique, grand mur. Les objets de moins de 1,5 m, le verre, l'eau et ce qui brille gardent leur couleur unie.
- Les textures sont répétées dans le monde (triplanaire), donc pas besoin d'UV sur les boîtes.
- Textures grises (planches, béton, asphalte, tôle, bardeaux, bois) : la couleur choisie dans `world.gd` reste, la texture ajoute le grain. Les maisons gardent leurs couleurs.
- Gazon : une deuxième texture à grande échelle (`variation.png`) casse la répétition.
- `ciel()` : nuages ajoutés par-dessus le ciel du jeu (`sky_cover`), brume réduite de 0,0028 à 0,0013, saturation un peu montée, soleil plus chaud. `nuit()` éteint les nuages la nuit.
- `Decor.habiller(materiau, "brique")` sert aussi à la main, pour un matériau créé hors de `mat()`.

## À savoir
- Un matériau créé APRÈS l'appel à `maquiller` n'est pas habillé : rappeler `maquiller(world)` (il saute ceux qui ont déjà une texture).
- La brume plus légère fait voir plus loin : à remonter dans `ciel()` si ça nuit au jeu ou à la fluidité.
- Essayé seulement avec le rendu logiciel d'ici (OpenGL). Pas mesuré sur la RTX 5060 : 13 000 sapins en triplanaire, à vérifier avec `tests/fps.gd`.
- Les sapins restent des cônes : seule leur surface change. De vrais sapins en 3D viendront ensuite.
- `test_decor_vues.gd` : à mettre dans `tests/`, enregistre 4 images (lancer avec `--fixed-fps 60`).

Textures faites avec 3-2-1 Action, puis rendues répétables sans couture, 512 × 512, avec leur relief (`_n.png`).
