# Le journal du soir et l'atelier des armes (pour Claude Code)

Demandé par Alex le 29 décembre 2026. Ça remplace le résumé affiché sous la lune.

## La séquence de la nuit
1. Le soir, au camp de survie : bouclier d'invisibilité et sauvegarde (déjà fait).
2. **Le journal** : le rapport de la journée s'écrit à la main dans un journal, lettre par lettre.
3. **L'atelier des armes** : on tombe ensuite dans l'atelier. C'est là qu'on modifie ses armes comme on veut, avec les pièces trouvées pendant la journée, dans les coffres et dans l'inventaire des soldats. Chaque arme se démonte en morceaux.
4. **La carte** : après l'atelier, on déplie la carte du pays pour voir dans quelle direction on va le lendemain.
5. On part : le matin se lève.

## Fichiers
| Fichier | Sert à |
|---|---|
| `journal_fond.png` | Fond du journal, 1344 × 768 (journal ouvert, pages vides, lanterne). |
| `Caveat-700.ttf`, `Caveat-400.ttf` | Écriture à la main, avec les accents français. Licence libre OFL (`Caveat-LICENCE-OFL.txt`, à garder avec la police). |
| `atelier_fond.png` | Fond de l'atelier, 1344 × 768 (établi vu de haut, tapis vert vide au centre). |
| `carte_fond.png` | Fond de la carte, 1344 × 768 (parchemin déroulé, boussole dans le coin). |
| `pieces_noms.json` | Nom à afficher pour chaque noeud d'arme. |
| `journal_exemple.jpg`, `atelier_exemple.jpg`, `carte_exemple.jpg` | Maquettes : à quoi ça doit ressembler. |

## Le journal
- Image en plein écran (TextureRect, mode « couvrir »). Mesures sur l'image de 1344 × 768 :
  - page de gauche : texte de x = 262 à 640 ; page de droite : de x = 712 à 1110 ;
  - lignes du papier : y = 118 + 25,05 × k (k de 0 à 21). Poser le bas des lettres sur ces lignes.
- Police Caveat-700, taille 29 pour le texte (une ligne du papier par ligne de texte), taille 46 pour les titres. Encre : Color(0.15, 0.16, 0.31).
- Page de gauche : « Jour N », puis le résumé actuel de `_day_summary()`.
- Page de droite : « Trouvé aujourd'hui », avec deux listes : dans les coffres, sur les soldats. Il faut donc noter pendant la journée d'où vient chaque pièce.
- Écriture lettre par lettre : `label.visible_ratio = 0`, puis un tween vers 1 (environ 25 lettres par seconde). Une touche montre tout d'un coup, une deuxième tourne la page vers l'atelier.

```gdscript
var encre := load("res://assets/journal/Caveat-700.ttf") as FontFile
label.add_theme_font_override("font", encre)
label.add_theme_font_size_override("font_size", 29)
label.add_theme_constant_override("line_spacing", 0)   # régler pour tomber sur 25 px par ligne
label.visible_ratio = 0.0
create_tween().tween_property(label, "visible_ratio", 1.0, label.text.length() / 25.0)
```

## L'atelier
- Fond `atelier_fond.png`. Le tapis vert va de (308, 212) à (1060, 653) sur l'image de 1344 × 768 : c'est là qu'on pose l'arme.
- **Démonter** : chaque arme sans `_fps` a déjà l'animation `assemblage`. La jouer à l'envers démonte l'arme en morceaux : `anim.play_backwards("assemblage")`. Au temps 0, les pièces sont écartées : c'est la vue « démontée », où on choisit une pièce.
- **Remonter** : `anim.play("assemblage")`.
- Armes démontables : les deux mitraillettes 1940, la pliante, la perforée, le pistolet 9 mm et le revolver.
- Pour choisir une pièce : surligner son noeud (`material_overlay` orange, par exemple) et afficher son nom avec `pieces_noms.json`.
- On peut monter seulement ce qu'on a trouvé. Les pièces de la journée sont montrées à part, en bas de l'écran.
- C'est le même travail que `etabli.gd` (niveaux gris, bleu, rouge, or, avantages en vert, désavantages en rouge) : l'atelier du soir peut réutiliser cet écran avec le nouveau fond. S'y ajoutent les chargeurs, les accessoires, les pièces d'élite, les peintures et les plaques d'armure.

## La carte du soir
- Fond `carte_fond.png`. Le pays se dessine sur le papier avec la même formule que `map_view.gd`, à l'échelle de 0,555 pixel par mètre, coin nord-ouest du pays à (262, 66) sur l'image de 1344 × 768 :
  `Vector2(262, 66) + Vector2(p.x + 560, p.z + 1100) * 0.555`
- Marge de droite pour les notes : à partir de x = 910, jusqu'à y = 520 (la boussole est dessous).
- Dessin à l'encre, à la main : routes en tirets bruns, rivière bleue, police Caveat pour les noms.
  - village repris : drapeau bleu ; village ennemi : drapeau rouge ; lieu pas encore découvert : « ? » pâle ;
  - « toi » : point noir à l'endroit du camp du soir.
- **La direction de demain** : une flèche orange part de « toi » vers la destination, qui est encerclée. Dans la marge : son nom, la distance et le point cardinal (« 310 m vers le nord »).
- Proposition par défaut : le village ennemi découvert le plus proche. Gauche et droite changent de destination, Entrée fait partir.
- Le lendemain, la boussole en haut de l'écran montre la direction et la distance de cette destination, en plus du Camp 54.
- La même image peut servir de fond à la carte de la touche M, pour que les deux se ressemblent.

## À décider par Alex
- Est-ce que l'établi des chalets reste, ou est-ce que tout se fait à l'atelier du soir ?
- Est-ce qu'on peut démonter une arme ramassée sur un ennemi pour garder ses pièces ?
