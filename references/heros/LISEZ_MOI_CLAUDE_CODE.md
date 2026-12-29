# Le héros vu de dehors

Alex : « la hache et la pioche ne sont pas des armes qu'on choisit. On arrive à un arbre ou à une grosse roche, et on voit notre propre personnage bûcher ou piocher, en 3D. » Le héros a une capuche, une arme dans le dos et des jeans un peu déchirés.

## Fichier
`heros.glb` (1,2 Mo, environ 16 000 triangles, 1,82 m). Fait comme le soldat et le zombie : une planche de face dessinée avec 3-2-1 Action (`heros_planche_3-2-1-action.png`), sculptée et animée dans Blender (`perso.py heros`).

- Il regarde vers **+z**. Les animations sont sur place : c'est le jeu qui le déplace.
- Squelette : les 17 mêmes os que le soldat, plus deux os pour accrocher des objets :
  - **`arme`** : dans la main droite, son axe y pointe vers la main gauche. Les outils de `travail_bois_mine/outils_travail.glb` s'y accrochent tels quels (`BoneAttachment3D`, `bone_name = "arme"`), sans rotation.
  - **`dos`** : en travers du dos, du bas à droite vers l'épaule gauche. Pour l'arme en bandoulière. Dans mon essai : le fusil à pompe (`arme_1970_fusil_pompe.glb`) avec `rotation.x = 90°` et `position.y = 0.25`.

| Animation | Durée | |
|---|---|---|
| `repos` | 3,0 s, boucle | respiration, bras le long du corps |
| `marche` | 1,0 s, boucle | |
| `course` | 0,67 s, boucle | |
| `bucher_haut` | 1,25 s, boucle | coup de hache à 4 pieds (1,2 m). **La hache touche à 0,63 s.** |
| `bucher_bas` | 1,25 s, boucle | penché, coup de hache à 6 pouces du sol. Touche à 0,63 s. |
| `piocher` | 1,33 s, boucle | la pioche monte au-dessus de la tête et retombe devant. **Touche à 0,71 s.** |
| `marquer` | 1,25 s | le bras droit se lève et fait deux passes de canne de peinture |

## Où se mettre
Repère du héros (x = sa gauche, z = devant lui) :
- **Pour bûcher** : le centre du tronc à `(0.35, 0, 1.05)`. La hache arrive par sa droite et frappe le côté du tronc.
- **Pour piocher** : la face de la roche à environ 1,1 m devant lui (`grosse_roche` posée à `(0.3, 0, 2.25)` dans mon essai).

## À savoir
- Les branches basses des sapins cachent le héros si la caméra est loin ou haute. Mon essai met la caméra à 2 ou 3 m, à hauteur de taille (voir `test_heros_vues.gd`).
- Le visage vient d'une image projetée de face : de près, de profil, il est moins net que de face. C'est fait pour être vu à quelques mètres.
- La manche s'étire un peu quand le bras est tendu (`marquer`).
- Pas encore fait : sauter, mourir, viser, ramasser.

## Vérifié, et pas vérifié
- Vérifié : import dans Godot 4.8, les 7 animations et leurs durées ; photos de face, de dos, en course, en train de bûcher (haut et bas), de piocher et de marquer, dans une copie de `mon-fps` (e7f25ec), avec la hache, la pioche et le fusil accrochés aux os.
- Pas vérifié : vu en mouvement, seulement en photos fixes. Pas vu sur la RTX 5060.
