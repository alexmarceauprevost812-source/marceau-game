# Les villageois

Alex : « pour les villageois, même style de personnage que le héros, mais avec d'autres vêtements ». Deux pour commencer, faits comme le héros (planche dessinée avec 3-2-1 Action à partir de la sienne, puis sculptée et animée).

| Fichier | Qui | Taille |
|---|---|---|
| `villageois.glb` | un homme dans la cinquantaine : chemise à carreaux rouge et noire, bretelles, pantalon de toile, bottes de caoutchouc | 1,80 m, 1,3 Mo |
| `villageoise.glb` | une femme : chandail de laine jaune, tablier vert, bottes de cuir, un outil à la hanche | 1,68 m, 1,3 Mo |

- Ils regardent vers **+z**. Animations sur place.
- Même squelette que le héros, avec deux os pour accrocher des objets : **`arme`** (main droite, pour le marteau de `travail_bois_mine/outils_travail.glb`) et **`epaule_droite`** (sur l'épaule, pointe vers l'arrière, pour porter un billot).

| Animation | Durée | |
|---|---|---|
| `repos` | 3,0 s, boucle | |
| `marche` | 1,0 s, boucle | |
| `course` | 0,67 s, boucle | pour se sauver ou courir se mettre à l'abri |
| `porter` | 1,0 s, boucle | marche avec un billot sur l'épaule droite : c'est eux qui viennent chercher le bois abattu |
| `marteler` | 1,08 s, boucle | deux coups de marteau : pour réparer une maison. Les coups tombent à 0,21 s et 0,75 s. |
| `saluer` | 1,58 s | la main droite levée |

Le billot sur l'épaule, dans mon essai (`test_villageois_vues.gd`) : `billot_8_pieds` de `bois_coupe.glb` sur l'os `epaule_droite`, avec `scale = 0.62`, `rotation.z = 90°`, `position = Vector3(0.10, 0.4, 0)`.

## À savoir
- Pour faire une foule sans autres modèles : changer la teinte du matériau (`albedo_color`) et la grosseur (0,92 à 1,06) d'un villageois à l'autre.
- Le tablier de la villageoise est collé aux jambes : il s'étire un peu quand elle court.
- Pas encore faits : l'enfant, le tireur d'élite, le pigeon, les soldats du village.

## Vérifié, et pas vérifié
- Vérifié : import dans Godot 4.8, 19 os, les 6 animations ; les deux posés devant la grange dans une copie de `mon-fps` (6943c9e), au repos, de dos, avec le billot, avec le marteau, en train de saluer et de marcher (`apercu_villageois.jpg`).
- Pas vérifié : vus en mouvement, seulement en photos fixes. Pas vus sur la RTX 5060.
