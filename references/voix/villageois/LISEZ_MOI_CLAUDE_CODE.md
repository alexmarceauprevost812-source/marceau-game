# Parler aux civils qu'on sauve, et leur donner une tâche

Demande d'Alex (29 décembre) : « quand on parle aux civils dont on sauve la vie, on tape **E** pour leur parler, et après on sélectionne ce qu'ils ont à faire. On choisit leur tâche **avec la souris**. »

## Ce qui existe déjà dans le jeu
Dans `ally.gd`, près d'un homme sauvé : **E** = équipe, **B** = bâtisseur, **G** = garde. Près d'une femme ou d'un enfant : **E** = réfugié. Le signal `role_chosen(role)` part ensuite vers `main.gd`.

## Ce qu'Alex veut à la place
1. On s'approche, on pèse **E** : le civil dit merci (`homme_merci.wav` ou `femme_merci.wav`), et il peut jouer l'animation `saluer` des villageois.
2. Un petit menu s'ouvre, la souris se libère, et on **clique** sur la tâche.
3. Le civil répond avec la phrase de sa tâche, puis il part la faire.

## Les tâches et les voix
Onze phrases, chacune en voix d'homme (`homme_…`) et en voix de femme (`femme_…`). Voix faites avec 3-2-1 Action, silences coupés, volume égalisé (44 100 Hz, mono).

| Fichier (`homme_` ou `femme_` + …) | Ce qu'il dit | Tâche | Dans le jeu aujourd'hui |
|---|---|---|---|
| `merci.wav` | Merci, tu m'as sauvé la vie. Dis-moi quoi faire, je suis prêt. | quand on pèse E | |
| `equipe.wav` | Je te suis. On y va ensemble. | se battre avec nous | rôle `equipe` |
| `refugie.wav` | Je vais me mettre à l'abri au Camp 54. Merci. | à l'abri au camp | rôle `refugie` |
| `batisseur.wav` | Je vais rebâtir les maisons du village. | rebâtir, réparer | rôle `batisseur` |
| `garde.wav` | Je vais défendre le village. Personne ne passera. | défendre le village | rôle `garde` |
| `bucheron.wav` | Parfait. Je m'en vais bûcher. | couper et transporter le bois | nouveau |
| `mineur.wav` | Je prends la pioche et j'y vais. | sortir le minerai de fer | nouveau |
| `fermier.wav` | Je m'occupe de la ferme et des animaux. | vaches, poules, cochons, champs | nouveau |
| `tireur.wav` | Je monte dans la tour. J'ai l'œil. | tireur d'élite dans une tour | nouveau |
| `pigeon.wav` | Je vais faire le guet, et je reviens t'avertir si je vois des soldats. | le pigeon : il avertit qu'une patrouille s'en vient | nouveau |
| `camion.wav` | Je prends le camion pour les livraisons. | chauffeur : livrer aux autres villages | nouveau |

## Réponse d'Alex (29 décembre)
« Tout va se décider à la fin des journées, par exemple dans le rapport à la fin de la journée. »
- Le jour : on pèse E, on clique la première tâche du civil.
- Le soir, dans le rapport du journal : on revoit la liste des villageois, on change les tâches, on règle combien de monde par tâche. L'ordre du soir reste journal, puis armurerie, puis carte.
- Encore ouvert : les femmes peuvent-elles prendre toutes les tâches (je propose oui, les enfants toujours à l'abri).

## Vérifié, et pas vérifié
- Vérifié : les 22 fichiers existent, durent de 1,5 à 4,2 s, sans silence au début.
- Pas vérifié : **je ne les ai pas écoutés**. Ce sont des voix de France (Piper), pas un accent d'ici. À écouter sur le PC d'Alex : `references\\voix\\villageois`.
