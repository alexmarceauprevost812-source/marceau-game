# Le hameau de maisons-buttes

Alex veut un coin de la carte où les maisons sont bâties dans des buttes de gazon. Il a montré des photos des maisons du film ; je ne les ai pas copiées. C'est notre version : une butte de gazon, une façade de pierre des champs, une porte en arche orange, dans l'esprit des vieux caveaux à patates du Québec.

## Fichiers
| Fichier | Quoi |
|---|---|
| `maison_butte.glb` (2,0 Mo, 2 400 triangles) | une maison-butte, vue de dehors seulement (on n'entre pas) |
| `puits_hameau.glb` | le puits du milieu |
| `hameau_buttes.json` | le plan : 7 maisons en croissant autour du puits, positions, rotations, grosseurs, collisions, repères |
| `apercu_hameau.jpg` | quatre photos prises dans une copie du jeu |

## La maison
- Origine : devant la porte, au sol. La façade regarde vers **+z**. Emprise 12 m × 13 m, 4,7 m de haut avec la cheminée.
- Noeuds : `butte` (gazon), `pierres` (façade, murets, dalles, cheminée), `porte`, `boiseries` (cadre, volets, banc, corde de bois, clôture, poteau), `vitres` (lumineuses), `lanternes`.
- Le gazon de la butte est une texture à moi, un peu plus pâle que ton sol. Pour qu'il soit pareil : mettre le matériau du sol sur le noeud `butte`.
- Pas d'animation. La porte est un noeud à part si un jour on veut l'ouvrir.

## Le plan
`hameau_buttes.json` → `maisons` : pour chacune, `position` (à partir du centre du hameau), `rotation_y_degres`, `grosseur`. Le côté sud reste ouvert pour arriver. Dégager les arbres sur 42 m de rayon. `test_hameau_vues.gd` lit le plan et pose tout : c'est le code à reprendre.

Nom proposé : « Les Buttes-Vertes ». Emplacement : à toi de choisir un coin de forêt libre. Mon essai était à `Vector3(-250, 0, -650)`, sans vérifier ce qu'il y a déjà là.

## Vérifié, et pas vérifié
- Vérifié : import dans Godot 4.8 ; hameau posé d'après le plan et photographié dans une copie de `mon-fps` (e7f25ec).
- Pas vérifié : les boîtes de collision en marchant ; l'emplacement par rapport aux lieux déjà sur la carte.
