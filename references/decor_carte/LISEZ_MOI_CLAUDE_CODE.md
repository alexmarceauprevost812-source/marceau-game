# Maquillage de la carte (pour Claude Code)

Alex a demandé de garder la même carte et de lui mettre un plus beau décor. Rien n'est déplacé, aucune collision ne change : `decor.gd` pose des textures sur les couleurs unies de `world.gd`.
Essayé sur une copie de `mon-fps` (commit 0886c7b) : 59 matériaux habillés et vrais sapins, `tests/smoke.gd` passe. Voir `avant_apres.jpg`.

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

## Vrais sapins (étape 2)
Dans `world.gd`, fonction `_forest()` : garder la boucle qui calcule `spots` et les collisions, et remplacer les trois cônes et le tronc par une ligne.

```gdscript
const Decor := preload("res://scripts/decor.gd")
# ... à la place de « var needles := ... » jusqu'à « _multi(trunk, spots, 1.2) » :
Decor.sapins(self, spots)
```

- `foret.glb` contient `sapin_a`, `sapin_b`, `sapin_c`, `sapin_d` (278 à 438 triangles, 5,6 à 10,8 m), `touffe_herbe`, `touffe_haute` (6 triangles), `roche_a`, `roche_b`, `roche_c`.
- Les sapins et l'herbe partagent un seul matériau (`vegetation.png`, découpe alpha, deux faces). Même base au sol que les anciens cônes : les collisions des troncs ne changent pas.
- `Decor.touffes(parent, centre, rayon, nombre, graine, libre)` sème de l'herbe haute autour d'un point. `libre` est un Callable facultatif, par exemple `_is_clear`, pour éviter routes et maisons. Dans mes images : 1100 touffes dans 26 m autour du chalet.
- `Decor.forme("roche_a")` donne un Mesh à poser où tu veux (pas de collision fournie).
- Pas encore de niveaux de détail : 13 000 sapins × environ 340 triangles = environ 4,4 millions de triangles si tout est à l'écran. Si la fluidité baisse, mettre `visibility_range_end` sur les MultiMeshInstance3D ou découper la forêt par zones.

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
- `test_decor_vues.gd` : à mettre dans `tests/`, enregistre 4 images (lancer avec `--fixed-fps 60`).

Textures faites avec 3-2-1 Action, puis rendues répétables sans couture, 512 × 512, avec leur relief (`_n.png`).
