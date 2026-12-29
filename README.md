# marceau-game

Jeu de tir à la première personne en 3D, fait avec Godot 4.8. Un projet original d'Alex Marceau Prevost.

> « Pour notre pays, pour nos frères. »

## L'histoire

Des soldats ennemis ont posé une bombe sur notre pays. Elle n'a pas détruit le pays : elle a répandu le virus **Time-Off**, qui transforme les gens en zombies. C'était leur plan pour vider les villages et prendre le pays.

Nous, on est ceux qui restent. Notre but : **retrouver les habitants qui ne sont pas infectés, rebâtir une armée avec eux, et reprendre le pays au complet, village par village.**

## Le début de la partie

1. On se réveille dans une tente, au camp de base.
2. Une grande sirène d'alerte se met à hurler, comme une alerte nucléaire des années 1940.
3. On sort de la tente. Dehors, il y a une cage d'armes, parmi les 10 autres tentes du camp.
4. Dans la cage : la première arme, la mitraillette de 1940.

## Les ennemis

- **Les zombies** : les habitants infectés par le virus Time-Off. Lunettes et circuits vert lime.
- **Les soldats** : ceux qui ont posé la bombe. Armure noire, visière et circuits rouges.
- **Les soldats sont futés.** Quand on attaque un village, ils appellent des renforts pour envoyer une vague de plus : par un téléphone dans une maison, ou par des blindés.

## Les habitants non infectés

- Les **femmes et les enfants** vont au **Camp de base 54**, à l'abri.
- Les **hommes adultes** choisissent : rejoindre notre armée, ou aller au camp.
- Ceux qui se joignent à nous combattent à nos côtés. Notre armée grossit à mesure qu'on avance.

## Les journées

- Une journée de jeu dure **2 heures réelles**. Pour les démos, au début : **10 minutes**.
- À la fin de chaque journée, on monte un camp et on fait un tour de magie : on devient **invisibles** pour tous les ennemis et les zombies. La partie se sauvegarde.
- Le rapport de la journée s'écrit à la main dans un journal.
- Ensuite, on tombe dans l'atelier des armes : on démonte chaque arme en morceaux et on la modifie avec les pièces trouvées pendant la journée, dans les coffres et sur les soldats.
- Après l'atelier, on déplie la carte pour choisir la direction du lendemain.

## Reprendre le pays

- La carte est grande ouverte.
- **Chaque village repris devient une nouvelle petite base**, avec ses magasins : armes, munitions, modifications d'armes, cannes de peinture.
- Partout sur la carte : des coffres, des armes à trouver et à modifier. On peut ramasser les armes des ennemis.
- Le jeu mélange les époques, de 1940 à 2040, avec de la magie en plus des armes.
- **Le jeu est gagné quand le pays au complet est repris.**

## Les armes et leurs pièces

- Chaque arme se monte pièce par pièce.
- Les pièces ont quatre niveaux : gris, bleu, rouge, or. Chaque pièce apporte un avantage et un désavantage.
- Trois sortes de chargeurs : court (20), normal (30), tambour (50). Les chargeurs vides se gardent et se remplissent le soir.
- On peinture ses armes avec une canne de peinture et une branche de sapin.

## L'armure

- Un blindage en 3 couches : on ramasse des plaques d'armure et on les pose quand on en a besoin.
- 5 plaques au maximum dans l'équipement.

## Le dépôt

| Branche | Contenu |
|---|---|
| `mon-fps` | Le jeu : code, carte, scènes |
| `supabase` | `references/` : modèles 3D, animations, images, sons |

Détails de l'histoire et liste de ce qui reste à faire : [`references/HISTOIRE_ET_BUT_DU_JEU.md`](references/HISTOIRE_ET_BUT_DU_JEU.md).

---

# Notes d'Alex pour ne rien oublier (29 décembre 2026)

Tout ce qui suit vient d'Alex, noté au fur et à mesure. La même liste est dans `references/HISTOIRE_ET_BUT_DU_JEU.md`. Rien n'est encore dans le jeu, sauf les modèles marqués « livré ».

## Courir et sprinter
Deux animations en vue du joueur : la course (déplacement normal) et le sprint (arme baissée). **Livré** : `references/mouvement/`.

## Le chalet caché des montagnes
Un chalet qu'on trouve dans les montagnes. Il cache des outils spéciaux pour les armes, dans une pièce secrète derrière une bibliothèque. **Livré** : `references/chalet_montagne/`. Ce que fait chaque outil reste à décider (des idées sont dans la note du dossier).

## Le camp de nuit
À 20 h on monte le camp pour la nuit. Le héros sort un livre de magie, fait une incantation et ouvre un bouclier au-dessus du camp. Quand le soleil se lève, le bouclier se referme et on repart au combat. **Livré** : `references/magie_camp/`.

## Le hameau des maisons-buttes
Un coin de la carte où les maisons sont bâties dans des buttes de gazon. **Livré** : `references/hameau_buttes/`.

## Le travail : bûcheron, mineur, bâtisseur
Le jeu n'est pas juste la guerre. Une fois un secteur repris et sécurisé, on peut y travailler sans se faire envahir tout le temps : les zombies y viennent rarement, les soldats ennemis presque jamais.

### Bûcher
- On achète une hache au magasin du village.
- On marque les arbres à abattre avec une canne de peinture.
- 1 arbre = 3 à 4 planches de 2x4, de 8 pieds de long.
- Les gens du village viennent chercher les arbres abattus et les transportent. Tout le monde du village a du cœur et aide son prochain.
- **Deux façons d'abattre :** au ras du sol (à 6 pouces), ou à 4 pieds de haut. La souche de 4 pieds reste plantée et sert plus tard de piquet de clôture pour un champ.
- Les piquets se créent donc en bûchant : à mesure qu'on abat des arbres à 4 pieds, notre champ se dessine, un piquet à la fois. Pas besoin de fabriquer des piquets à part.
- Correction d'Alex : les cochons servent à la viande pour nourrir le village (et rien d'autre).

### Piocher
- Une pioche pour sortir du minerai des grosses roches.
- Le fer sert à construire les défenses.

### On voit notre héros
La hache et la pioche ne sont pas des armes qu'on choisit. On arrive à un arbre ou à une grosse roche, la vue recule, et on voit notre propre personnage bûcher ou piocher, en 3D.

### Le héros
Une capuche sur la tête, une arme dans le dos, des jeans un peu déchirés.

## Reconstruire les villages
- Aujourd'hui on ne peut pas entrer dans les maisons.
- Dans un village repris, on voit l'état de chaque maison, une par une.
- On répare une maison avec le bois : 5 arbres pour refaire les portes et les fenêtres. Plus de bois pour loger plus de monde.
- Une maison réparée se donne à des habitants : le village se repeuple.
- On ajoute des défenses (avec le fer) pour que l'ennemi ne reprenne pas le village.

## Le village de survie et la ferme
- Des vaches : le lait et la viande. Il leur faut des champs clôturés.
- Un enclos à poules : les œufs.
- Des cochons : la viande, pour nourrir le village.
- **Tout passe par le magasin du village** : ce qu'on produit et ce qu'on achète.
- **Les villages s'entraident.** Une fois qu'on contrôle un village et qu'on l'a bâti assez grand, il peut livrer des matériaux ou de la nourriture aux villages plus petits.
- **La livraison se fait en camion** (réponse d'Alex).

### Le Camp 54 : là où la vie du pays recommence
- On commence petit : le premier village à bâtir, c'est le **Camp 54**. C'est là que tout repart : le bois, la ferme, les maisons, le magasin.
- Plus tard, on bâtit une **ville au centre de la carte**, pour ensuite continuer à découvrir toute la carte. Ça va être plus dur là-bas, mais on sera rodés : on aura déjà notre camp de base bâti.

### Les patrouilles de reconnaissance
- L'ennemi n'envoie pas une armée : il envoie quelques soldats qui font une **routine de reconnaissance**.
- Il faut les abattre avant qu'ils appellent du renfort sur notre village. S'ils appellent, c'est le pire qui arrive.
- Ça arrive surtout autour du village du centre de la carte, moins au Camp 54.

### Les villageois qu'on engage
- Des **tireurs d'élite** (snipers) pour garder le village.
- Des **pigeons** : des villageois qui s'engagent à faire le guet. Le pigeon vient nous porter un message, par exemple « dans une journée, des soldats vont peut-être passer au village ».
- Le village tombe alors en **alerte** : on attend les soldats et on les élimine avant qu'ils appellent du renfort.

### Le village se défend tout seul
- Si on n'est pas là quand l'ennemi arrive, mais que le village a ses soldats et ses défenses de bâties, il se défend tout seul, sans qu'on le sache sur le coup.
- C'est là que tout ce qu'on a bâti, parti d'un 2x4 et d'une grosse roche, prend son rôle au sérieux.
- Le soir, en sécurité au camp, le **journal** raconte ce qui s'est passé : l'attaque, comment le village a tenu, ce qui a été perdu.
- Le pigeon a deux côtés : des fois il a raison, des fois il se trompe.

### La soirée, dans l'ordre
1. Le journal : le rapport de la journée, attaques des villages comprises.
2. L'armurerie : on modifie nos armes.
3. La carte du jeu.

### La carte : voir le pays se développer, et planifier
- La carte montre en temps réel les zones qu'on a gagnées et celles qui restent à découvrir.
- On peut zoomer et **faire un plan** dessus : choisir où bâtir une ferme, où mettre les champs clôturés, par exemple là où on a bûché.

### Très important pour Alex : les deux façons d'abattre
- **À 6 pouces de terre.** Il reste un tronc au ras du sol (Alex dit « un tronc », pour tronc d'arbre).
- **À 4 pieds de terre.** Le bout qui reste debout devient un futur piquet de clôture. Environ 4 pieds, c'est la hauteur des piquets de champ en campagne par chez lui.
- Pourquoi : au lieu de fabriquer des piquets et de les planter, ils sont déjà là où on a bûché. Ça sauve du temps pour tout bâtir.

### Les tours de tireurs autour du village
- Des tours pour les snipers, tout autour du village, pour le défendre. **Livré** : `references/village_defenses_ferme/tour_sniper.glb` (cabane sur pattes, balcon, échelle, fentes de tir).

### Les villageois
- Même style de personnage que le héros, avec d'autres vêtements. **Livrés** : un homme et une femme, `references/villageois/`.

### Parler aux civils et leur donner une tâche
- Quand on sauve la vie d'un civil, on pèse **E** pour lui parler.
- Ensuite on choisit, **avec la souris**, ce qu'il a à faire.
- Les tâches possibles : se battre avec nous, se mettre à l'abri, bâtir, garder le village, bûcher, piocher, s'occuper de la ferme, tireur d'élite dans une tour, pigeon, chauffeur du camion.
- **Livré** : les voix des villageois pour ce menu (merci, puis une phrase par tâche), `references/voix/villageois/`.
- **Tout se décide à la fin de la journée, dans le rapport du soir** (Alex, 29 déc.) : c'est dans le journal, au camp, qu'on revoit qui fait quoi, qu'on change la tâche d'un villageois et qu'on règle combien de monde va sur chaque tâche. Pendant la journée, on donne seulement la première tâche avec E et la souris.

### Touches pour bouger le bonhomme
Demande d'Alex (29 déc.) : **W** avancer, **S** reculer, **A** aller à gauche, **D** aller à droite, **Caps Lock** (Verr. Maj) pour courir.
- Dans le jeu (branche `mon-fps`, `scripts/main.gd`), W, S, A, D sont déjà branchés comme ça.
- La course est aujourd'hui sur **Maj** (`_key("sprint", KEY_SHIFT)`) : c'est la seule touche à changer pour Caps Lock.
- **Caps Lock se pèse une seule fois** (Alex, 29 déc.) : un appui et le bonhomme court, pas besoin de tenir la touche. Proposé, à confirmer par Alex : un autre appui le remet à la marche, et deux appuis rapides font le sprint comme aujourd'hui.

### Sauvegarder la partie
- Alex veut pouvoir sauvegarder sa partie. Aujourd'hui le jeu sauvegarde tout seul à la fin de chaque journée (après le journal, puis après l'atelier) : si on quitte en plein jour, la journée est perdue.
- À faire par Claude Code : une sauvegarde quand on veut (menu ou touche), et qui reprend là où on était.

### Les sons
- **Livrés** : `references/sons/` (hache, pioche, arbre qui tombe, pas, canne de peinture, bouclier, camion, vache, poule, cochon). Pas encore écoutés.

## Modèles et animations que ça demande (côté Claude chat)
- **Faits le 29 décembre** (voir `references/heros/`, `travail_bois_mine/`, `village_defenses_ferme/`) : le héros vu de dehors avec bûcher, piocher, marcher, courir, marquer ; la hache, la pioche, la canne de peinture ; les sapins à abattre (au ras du sol ou à 4 pieds), les billots, la pile de 2x4 ; la grosse roche à minerai et le minerai de fer ; la palissade, la barricade, la tour de guet, les sacs de sable ; la grange, les clôtures, la vache, la poule, le poulailler, le cochon, l'enclos ; le camion du village.
- **Restent à faire** : un enfant du village ; le tireur d'élite et le pigeon (des villageois avec d'autres vêtements) ; le soldat de reconnaissance avec sa radio ; les soldats du village ; une maison en trois états (abandonnée, en réparation, réparée) ; pour la carte, les marques de zone et les pions du plan.

## Questions pour Alex (ajouts du 29 décembre)
- Combien de fer pour une défense, et combien de 2x4 pour une maison complète ?
- Le magasin paie le bois et la viande en quoi : en ferraille, comme le reste ?
- Les villageois viennent chercher le bois à pied, en charrette ou en camion ?
- La journée du jeu finit à 18 h aujourd'hui : on l'allonge jusqu'à 20 h pour le camp ?

