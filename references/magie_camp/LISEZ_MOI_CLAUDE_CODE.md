# Le camp de nuit : livre de magie et bouclier

Alex : « quand arrive 20 h dans le jeu, on crée notre camp pour la nuit : une animation de magie avec un livre à la main pour ouvrir un bouclier, et quand le soleil se lève on repart au combat ».

## Fichiers
| Fichier | Quoi |
|---|---|
| `livre_magie_fps.glb` (13 Mo) | vue du joueur : les deux mains gantées, le livre ouvert dans la main gauche |
| `bouclier_camp.glb` (1,3 Mo, 1 300 triangles) | le dôme d'alvéoles, le cercle magique au sol, la colonne de lumière |
| `incantation_bouclier.wav` (4,0 s) | « Lumière des anciens, garde notre camp jusqu'au lever du soleil ! » (voix faite avec 3-2-1 Action ; `_brut` = sans écho) |
| `apercu_livre_bouclier.jpg` | neuf photos prises dans une copie du jeu, à la tombée du jour |

## Le livre (`livre_magie_fps.glb`)
- À accrocher sous la caméra, sans décalage : `camera.add_child(livre)`. Il se cache tout seul au repos (mains sous l'écran).
- Noeuds : `bras_gauche` (porte `livre` → `livre_corps`, `page_tournante`, `lueur_livre`, `rune_1` à `rune_3`) et `bras_droit`.

| Animation | Durée | Ce qu'on voit |
|---|---|---|
| `repos` | 0,33 s | mains baissées, hors de l'écran (état du fichier à l'ouverture) |
| `sortir_livre` | 1,2 s | la main gauche monte le livre ouvert, la droite vient au-dessus |
| `incantation` | 3,5 s | la main droite tourne au-dessus des pages, trois pages tournent, le livre s'allume, des runes s'envolent, puis la main se lève et **pousse vers le ciel à 2,9 s** |
| `tenir_livre` | 3,0 s, boucle | le livre ouvert et lumineux, la main droite sur le côté |
| `ranger_livre` | 1,0 s | la lueur s'éteint, les mains redescendent |

- Dans mon essai j'ajoute une petite `OmniLight3D` dorée sur le livre (portée 1,2 m) dont l'énergie suit la lueur. Sans elle le livre éclaire moins les gants.
- La manche droite est large à l'écran, comme pour les armes longues. Ton `BrasModifier` peut l'amincir si tu veux.

## Le bouclier (`bouclier_camp.glb`)
- Rayon 1 m : grossir le noeud au rayon du camp (`scale = Vector3.ONE * 9.0` dans mon essai). Fermé (invisible) à l'ouverture du fichier.
- **Le poser 2 m devant le joueur**, pas sur lui : la colonne de lumière monte au centre.
- Noeuds : `dome`, `anneau_sol`, `colonne`.

| Animation | Durée | Ce qu'on voit |
|---|---|---|
| `ouvrir` | 2,5 s | la colonne monte, le cercle s'étale au sol, le dôme grandit du centre |
| `tenir` | 20 s, boucle | le dôme tourne lentement et respire, le cercle tourne dans l'autre sens |
| `fermer` | 2,0 s | le dôme s'affaisse au sol et s'éteint, le cercle se referme |

- Les matériaux sont transparents et lumineux (doré). Pour une autre couleur : changer la texture d'émission, ou `emission_operator = MULTIPLY` avec ta couleur. Pour un fondu en plus au `fermer`, baisser `albedo_color.a` des trois matériaux.
- Pas de collision dans le fichier. L'idée d'Alex est un abri : à toi de faire que les ennemis n'entrent pas (distance au centre < rayon).

## Déroulement proposé
1. Le soir : le joueur ne peut plus tirer, `sortir_livre`.
2. `incantation` + le son. À 2,9 s : `bouclier.play("ouvrir")`.
3. `tenir_livre` et `tenir`, puis les écrans du soir déjà livrés (journal → atelier → carte).
4. Au lever du soleil : `fermer`, `ranger_livre`, on reprend l'arme.

**À régler avec Alex :** dans `main.gd` la journée va de 6 h à 18 h. Alex parle de 20 h pour le camp. Soit la journée s'allonge jusqu'à 20 h, soit le camp se monte à la fin du jour actuel.

## Vérifié, et pas vérifié
- Vérifié : import dans Godot 4.8, durées et boucles ci-dessus ; photos des neuf moments dans une copie de `mon-fps` (e7f25ec), `test_magie_vues.gd`.
- Pas vérifié : vu en mouvement (seulement en photos fixes), ni sur la RTX 5060. Le son n'a pas été écouté dans le jeu.
- Le cercle magique vient d'une image faite avec 3-2-1 Action (`cercle_bouclier_3-2-1-action.png`), le reste des textures est calculé (`tex_magie.py`).
