# Le chalet caché des montagnes

Alex veut un chalet qu'on trouve dans les montagnes et qui cache des outils spéciaux pour les armes.

## Fichiers
| Fichier | Quoi |
|---|---|
| `chalet_montagne.glb` (2,5 Mo, 9 200 triangles) | le chalet au complet : dehors, dedans, cachette |
| `chalet_montagne.json` | les boîtes de collision et les repères (lumières, outils, entrée), déjà dans le repère de Godot |
| `outils_speciaux.glb` | les cinq outils seuls, côte à côte (établi, atelier du soir, icônes) |
| `apercu_chalet.jpg` | quatre photos prises dans une copie du jeu |

## Le modèle
- Origine : le seuil de la porte, au sol. La façade regarde vers **+z**. Emprise : 10,5 m de large, 10 m de profond, 6 m de haut. Dégager les arbres dans un rayon de 13 m autour du point (0, 0, -3,2).
- Noeuds sous `chalet_montagne` : `murs`, `toit`, `neige_toit`, `neige_sol` (un rond de neige autour, à cacher si tu n'en veux pas), `pierre`, `planchers`, `charpente`, `cadres`, `vitres` (lumineuses), `cloison`, `meubles`, `lampes`, `feu` (bûches et braise du foyer), `manteau_foyer`, `bibliotheque_fixe` (2), **`bibliotheque_secrete`**, **`porte`**, `etabli_special`, `caisses_cachette`, et les cinq outils : `outil_etau`, `outil_presse`, `outil_limes`, `outil_burin`, `outil_nettoyage`.
- Animations : `ouvrir_porte` (1,0 s) et `ouvrir_cachette` (1,5 s, la bibliothèque de gauche pivote). `play_backwards` pour refermer.
- Dedans : une pièce avec foyer de pierre, table, bancs, fauteuil, trois bibliothèques. Derrière la bibliothèque de gauche, une pièce étroite sans fenêtre : l'établi spécial et les outils.
- Le plancher est 2 cm au-dessus du sol : pas besoin de collision pour lui.
- Les outils sont montrés une fois et demie plus gros que nature, pour bien les voir. Chacun est un noeud à part : on peut le cacher quand le joueur l'a pris.

## Le poser dans le monde
Les montagnes sont du décor, on n'y marche pas. Le chalet se pose donc **au pied des montagnes**, dans la bande de forêt au bord du pays. Mon essai : `Vector3(-470, 0, -1055)`, tout au nord-ouest. À toi de choisir l'endroit.

`test_chalet_vues.gd` montre tout le branchement : poser le fichier, effacer les sapins et les touffes autour (boucle sur les `MultiMeshInstance3D`), trois `OmniLight3D` aux repères `lumiere_feu`, `lumiere_salon`, `lumiere_cachette`.

Collisions : `chalet_montagne.json` → `collisions` donne `centre` et `taille` de chaque boîte. Les deux marquées `"mobile": true` (porte, bibliothèque secrète) sont à désactiver quand l'animation d'ouverture est jouée.

## Les cinq outils : ce qu'ils pourraient faire (à décider par Alex)
Ce sont des idées, rien n'est décidé. Elles s'appuient sur ce qui existe déjà (niveaux des pièces, ferraille, peintures).
| Outil | Idée |
|---|---|
| Étau d'armurier | permet de poser les pièces de niveau 4 (or) à l'atelier du soir |
| Presse à cartouches | fabrique des munitions avec la ferraille |
| Jeu de limes | une fois par nuit, monte une pièce d'un niveau |
| Burin à graver | débloque la peinture « Or gravé » sur toutes les armes |
| Trousse de nettoyage | enlève le désavantage d'une pièce (ex. le ressort raide qui ralentit) |

## Vérifié, et pas vérifié
- Vérifié : import dans Godot 4.8, noms des noeuds et durées ci-dessus ; photos dehors, dedans, cachette ouverte, dans une copie de `mon-fps` (e7f25ec) en rendu logiciel ; `tests/smoke.gd` passe avec les fichiers ajoutés.
- Pas vérifié : les boîtes de collision n'ont pas été essayées en marchant dedans (elles sortent des mêmes mesures que le modèle). Pas vu sur la RTX 5060.
- Refaire le modèle : `python3 chalet.py` (avec `outils_batir/batir.py` et ses textures).
