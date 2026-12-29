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

## Vraies montagnes (étape 3)
```gdscript
Decor.montagnes(world)      # après Decor.maquiller(world)
```
- Cache les 49 cônes de `_mountains()` et construit à la place un anneau de montagnes tout autour du pays : crêtes, forêt en bas, roche sur les pentes, neige au-dessus de 120 m. Sommets vers 150 à 250 m, plus bas au sud derrière le Camp 54.
- Fabriqué par calcul au démarrage (FastNoiseLite, graine fixe : toujours les mêmes montagnes). Aucun fichier en plus. Environ 30 000 triangles, sans ombre portée ni collision.
- **C'est du décor.** Le terrain de jeu reste plat : hauteur 0 de x = -630 à 630 et de z = -1170 à 132, donc rien ne change pour les maisons, les routes, les ennemis ni les murs invisibles.
- Du vrai relief là où on marche est un autre chantier (voir plus bas).

### Ciel et nuages (mis à jour le 29 déc.)
- `decor.gd` ici est maintenant **ta version de `mon-fps`**, mot pour mot : le test `m.has_meta("uni")` est gardé dans `maquiller()`, et la boucle qui réglait les lumières éteintes est enlevée (la lune est réglée dans `main.gd`). Rien à reprendre dans le script.
- Pour garder un matériau en couleur unie : `materiau.set_meta("uni", true)` avant `maquiller()`.
- **Seul fichier à reprendre : `assets_decor/nuages.png`** (même nom, même taille 2048 × 1024, il remplace l'ancien dans `assets/decor/`).
- Ce que c'était : pas une ligne pâle mais une bande sombre au nord. L'ancienne image venait d'une photo, avec une brume grise que j'éteignais sur 64 colonnes à chaque bord pour la refermer. Ça laissait un trou noir entre deux zones de brume.
- La nouvelle image est calculée (`nuages.py`) : des nuages sur un plafond plat vus en perspective, donc plus petits vers l'horizon, et l'image se referme toute seule. Plus de brume, plus de bord recollé. Environ 22 % du ciel couvert, et il y a maintenant des nuages dans toutes les directions, pas juste au nord.
- Vérifié sur une copie de `mon-fps` (cdc6d0b) en rendu logiciel : vues nord, sud, est et zénith sans bande, `tests/smoke.gd` passe. Pas vu sur la RTX 5060.
- Autre ciel : `python3 nuages.py sortie.png 7` (le dernier chiffre est la graine).

### Du relief dans le pays : ce que ça demanderait
Alex y pense. Aujourd'hui tout est posé à y = 0. Pour des côtes et des vallons il faudrait : un terrain à hauteur variable avec sa collision, une fonction `hauteur(x, z)` appelée partout où on pose quelque chose (maisons, sapins, coffres, caisses, survivants, ennemis), des routes qui suivent la pente, et des zones gardées plates sous les villages. Faisable par étapes, en commençant par des vallons doux dans la forêt seulement.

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
