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
