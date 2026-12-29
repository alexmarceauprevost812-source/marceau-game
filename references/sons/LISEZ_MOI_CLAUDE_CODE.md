# Les sons du travail, du camp et de la ferme

19 sons en WAV (44 100 Hz, mono, 16 bits, 2 Mo en tout), fabriqués par calcul avec `sons.py`, comme ton `sfx.gd`. Aucun enregistrement.

**À savoir avant tout : je n'ai pas pu les écouter.** Je n'ai pas de son d'où je travaille. J'ai vérifié les durées, le volume, qu'aucun ne sature, que les boucles se referment, et que Godot 4.8 les charge. Comment ils sonnent à l'oreille, c'est Alex qui va le dire. Les trois animaux sont les plus risqués.

| Fichier | Durée | Quand le jouer |
|---|---|---|
| `hache_bois_1` à `_3` | 0,45 s | à 0,63 s de `bucher_haut` et de `bucher_bas` du héros. En prendre un au hasard à chaque coup. |
| `pioche_roche_1` à `_3` | 0,70 s | à 0,71 s de `piocher` |
| `arbre_tombe` | 3,2 s | en même temps que l'animation `tomber` des sapins : ça craque de plus en plus vite, puis le choc au sol arrive à 1,47 s, comme dans l'animation |
| `pas_herbe_1` à `_4` | 0,24 s | à chaque pas. Avec `mouvement_fps.glb` : au quart et aux trois quarts de `course` et de `sprint`. |
| `canne_peinture` | 1,0 s | au début de `marquer` : la bille qui cogne, puis le jet |
| `bouclier_ouvre` | 2,6 s | avec `ouvrir` du bouclier du camp |
| `bouclier_bourdonne_boucle` | 4,0 s, **boucle** | pendant `tenir`. Plus fort près du bord du dôme, si tu veux. |
| `bouclier_ferme` | 2,0 s | avec `fermer`, au lever du soleil |
| `camion_moteur_boucle` | 2,0 s, **boucle** | le camion du village, au ralenti. `pitch_scale` de 1,0 à 1,6 quand il roule. |
| `vache_meugle` | 1,8 s | de temps en temps, au hasard |
| `poule_glousse` | 0,75 s | pendant `picorer` |
| `cochon_grogne` | 0,9 s | pendant `fouiller` |

Les deux fichiers `_boucle` se referment sans clic : régler `loop_mode = Forward` à l'import, ou `stream.loop_mode = AudioStreamWAV.LOOP_FORWARD` avec `loop_end` à la fin.

Les crêtes sont à 0,8 pour les chocs et plus bas pour les pas, la canne et les boucles. Le volume de chacun reste à régler dans le jeu.

Pas faits : les zombies, les soldats, la porte de la palissade, la bibliothèque secrète du chalet, le feu du foyer, le vent.
