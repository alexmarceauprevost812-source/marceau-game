# Armure à plaques (pour Claude Code)

Demandé par Alex : un blindage en **3 couches**. On ramasse des plaques d'armure et on les ajoute au fur et à mesure, quand on en a besoin. **5 plaques au maximum** dans l'équipement.

## Règles
- 3 couches au maximum sur le joueur. Chaque plaque posée remplit une couche.
- Les dégâts vont d'abord sur l'armure. La santé baisse seulement quand l'armure est à zéro.
- Une plaque abîmée ne se répare pas : on en pose une neuve, qui remplit la couche la plus vide.
- Réserve : 5 plaques au maximum. À 5, on ne peut plus en ramasser.
- Poser une plaque prend environ 1,5 seconde et empêche de tirer. On peut enchaîner jusqu'à 3.
- Chiffres dans `armure.json` (50 points par plaque : à ajuster en jouant).

## Fichiers
| Fichier | Sert à |
|---|---|
| `plaque_armure.glb` | La plaque à ramasser (0,25 × 0,30 m, debout, l'avant vers +Z dans Godot). Un seul noeud `plaque_armure`. |
| `armure_fps.glb` | Mains + plaque en vue du joueur. Animations `poser_plaque` (1,5 s) et `repos`. Origine = caméra, comme `mains_magie_fps.glb`. |
| `icone_plaque_armure.png` | Icône 256 × 256, fond transparent, pour l'affichage. |
| `armure.json` | Les règles en chiffres. |

## Branchement
- Touche à choisir (ex. `4` ou `V`) : si réserve > 0 et couches < 3 pleines, ranger l'arme, jouer `poser_plaque`, puis ajouter la couche à la fin et ressortir l'arme.
- Dans `poser_plaque`, la plaque disparaît dans la veste vers 1,25 s : c'est le bon moment pour le son et pour ajouter les points.
- Affichage : 3 petites barres d'armure au-dessus de la santé, et l'icône avec le nombre en réserve (0 à 5).
- Les soldats laissent parfois tomber une plaque. On en trouve aussi dans les coffres et au magasin.

## Limites
- Dans l'animation, les deux mains tiennent la plaque : l'arme doit être cachée pendant ce temps.
- Modèle simple, couleurs unies, pas de texture.
