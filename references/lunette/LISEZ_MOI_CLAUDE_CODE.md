# Visée dans la lunette (pour Claude Code)

Pour le fusil de précision (`arme_2027_fusil_precision`). Il n'y a pas encore de visée dans le jeu : voici les images et la marche à suivre.

## Fichiers
| Fichier | Sert à |
|---|---|
| `lunette_1920x1080.png` | Réticule plein écran : noir autour, rond transparent au centre, croix graduée, point noir au milieu. |
| `lunette_point_orange_1920x1080.png` | Le même avec un point orange lumineux au centre. |
| `lunette_carre_2048.png` | Version carrée, pour les écrans qui ne sont pas en 16:9 (la centrer à la hauteur de l'écran, noir sur les côtés). |
| `lunette_exemple.jpg` | À quoi ça ressemble en visant. |

Le rond fait 94 % de la hauteur de l'écran. Les graduations sont espacées de 4,5 % du rayon, avec un trait plus long à la cinquième.

## Branchement
```gdscript
# Clic droit tenu avec le fusil de précision en main
var vise := Input.is_action_pressed("viser") and arme_en_main == "fusil_precision"
cam.fov = lerpf(cam.fov, 12.0 if vise else 70.0, delta * 14.0)      # zoom d'environ 6 fois
modele_arme.visible = cam.fov > 30.0                                 # on cache l'arme et les mains une fois dans la lunette
lunette_overlay.visible = cam.fov <= 30.0                            # TextureRect plein écran, stretch = « couvrir »
sensibilite_souris = sensibilite_de_base * cam.fov / 70.0            # la souris ralentit avec le zoom
```
- Petit balancement quand on vise : ajouter à la caméra `Vector2(sin(t * 0.9), sin(t * 1.3)) * 0.0025` en radians. Touche pour retenir son souffle : balancement à zéro pendant 3 secondes.
- Après le tir, sortir de la lunette pendant la manœuvre de culasse (animation `tir`, 1,17 s), puis y revenir si le clic droit est encore tenu.
- En visant : dispersion à zéro. Sans viser : grosse dispersion, pour que la lunette soit utile.
- Le reflet de la lunette peut trahir le joueur : idée pour plus tard, les soldats d'élite repèrent un tireur qui vise trop longtemps.

## Autres armes
- La même visée peut servir à l'accessoire `viseur_lunette` (zoom plus faible, fov 25) et à la `lunette_precision` d'élite.
- Pour les autres armes, « viser » peut simplement rapprocher l'arme du centre et réduire le champ de vision à 55.
