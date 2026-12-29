# Défenses du village, ferme, animaux et camion

Pour les idées d'Alex du 29 décembre : rebâtir les villages, les défendre, et monter une ferme au Camp 54. Tout regarde vers **+z**. Les collisions et les repères de chaque fichier sont dans `village.json` (repère de Godot).

## `defenses_village.glb` (3 700 triangles)
| Noeud | Quoi |
|---|---|
| `palissade_4m` | une travée de pieux taillés en pointe, 4 m de long, 3 m de haut. À répéter bout à bout. |
| `palissade_porte` | deux poteaux, un linteau, `battant_gauche` et `battant_droit`. Animation `ouvrir_porte` (1,2 s), vers l'intérieur. Ouverture de 3,6 m : le camion passe. |
| `barricade` | un rondin couché hérissé de pieux croisés, 3,2 m |
| `sacs_de_sable` | un muret en arc de quatre rangs, 3,8 m, 1,1 m de haut |
| `tour_de_guet` | plate-forme à 5 m, garde-corps, toit, échelle. Repère `poste_du_tireur` pour le tireur d'élite du village. |

Les noeuds sont étalés dans le fichier pour les voir : remettre `position` à zéro quand on en sort un.

## `tour_sniper.glb` (1 300 triangles) : les tours des tireurs d'élite, autour du village
Demande d'Alex : « des tours pour les snipers autour, pour défendre le village ». Une cabane de planches sur quatre pattes de rondins croisillonnées, avec un balcon et une échelle.
- Plancher à 4,6 m, 7,55 m de haut en tout. Origine au sol, au centre des pattes. **Le balcon regarde vers +z** : c'est le côté à tourner vers dehors.
- Noeuds : `pattes`, `cabane`, `echelle`. La cabane a de vraies fentes de tir sur ses quatre côtés et une porte sur le balcon : on voit et on tire au travers.
- `tour_sniper.json` : collisions, et les repères `tireur_dans_la_cabane`, `tireur_au_balcon`, `pied_de_l_echelle`, `haut_de_l_echelle`, `lumiere_cabane`.
- **Autour d'un village** (six tours, rayon proposé 60 m, à ajuster à la grosseur du village) :
```gdscript
for k in range(6):
	var angle := TAU * k / 6.0
	tour.position = centre + Vector3(sin(angle), 0, cos(angle)) * rayon
	tour.rotation.y = angle      # le balcon regarde vers dehors
```
- C'est le code de mon essai (`test_village_vues.gd`, avec `TOURS=1`). Photos : `apercu_tours_sniper.jpg`.
- La `tour_de_guet` de `defenses_village.glb` reste là : c'est la version ouverte, sans cabane.

## `ferme.glb` (1 900 triangles)
| Noeud | Quoi |
|---|---|
| `grange` | grange rouge de 8 × 10 m, toit de tôle. `porte_grange_gauche` et `_droite`, animation `ouvrir_grange` (1,5 s). On peut entrer. |
| `piquet_champ` | un piquet de 1,22 m, pour là où il n'y a pas de souche de 4 pieds |
| `fil_cloture_1m`, `traverse_cloture_1m` | une travée d'un mètre (trois fils de fer, ou deux planches). À étirer en x entre deux piquets : `scale.x = distance`. |
| `enclos_cochons` | clôture basse de 5 × 5 m, boue, auge, petit abri |
| `poulailler` | cabane sur pattes, rampe, cour grillagée |
| `abreuvoir`, `balle_de_foin` | |

**Les champs clôturés d'Alex** : chaque souche de 4 pieds laissée par l'abattage (`travail_bois_mine/sapins_abattage.glb`, `sapin_X_haut_souche`) est un piquet. Relier deux piquets voisins avec `fil_cloture_1m` étiré, et le champ se dessine à mesure qu'on bûche.

## Les animaux
Chacun dans son fichier, avec ses animations en boucle. Pas de squelette : la tête, les pattes et la queue sont des noeuds qui bougent.
| Fichier | Taille | Animations |
|---|---|---|
| `vache.glb` | 1,45 m au garrot | `brouter` (5,0 s), `marcher` (1,2 s) |
| `cochon.glb` | 0,75 m | `fouiller` (3,0 s), `marcher` (0,8 s) |
| `poule.glb` | 0,40 m | `picorer` (2,0 s), `marcher` (0,53 s) |

Rappel d'Alex : les vaches donnent le lait et la viande, les poules les œufs, les cochons la viande. Tout passe par le magasin du village.

## `camion_village.glb` (1 900 triangles)
Un vieux camion vert à ridelles, 6,3 m de long. Les quatre roues sont des noeuds à part (`roue_avant_droite`…) : les faire tourner autour de x. Trois chargements, un seul visible à la fois : `chargement_billots`, `chargement_2x4`, `chargement_nourriture`. C'est lui qui vient chercher le bois abattu et qui livre aux villages plus petits.

## Vérifié, et pas vérifié
- Vérifié : import dans Godot 4.8, noms et durées ci-dessus, boucles ; le tout posé dans un champ d'une copie de `mon-fps` (e7f25ec) et photographié (`apercu_village.jpg`, `test_village_vues.gd`).
- Pas vérifié : les collisions de `village.json` en marchant ; les animations vues en mouvement (photos fixes seulement) ; rien sur la RTX 5060.
- Pas faits : les villageois (homme, femme, enfant), le tireur d'élite, le pigeon, le soldat de reconnaissance avec sa radio, la maison en trois états, les marques de la carte.
