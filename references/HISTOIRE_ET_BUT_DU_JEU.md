# Histoire et but du jeu

Racontée par Alex le 28 décembre 2026. Ce texte est la référence pour l'histoire.
Claude Code : la deuxième partie dit ce qui est déjà dans le jeu et ce qui est nouveau.

## L'histoire

Des soldats ennemis ont posé une bombe sur notre pays. Elle n'a pas détruit le pays : elle a répandu le virus **Time-Off**, qui transforme les gens en zombies. C'était leur plan pour vider les villages et prendre le pays.

Nous, on est ceux qui restent. Notre but : **retrouver les habitants qui ne sont pas infectés, rebâtir une armée avec eux, et reprendre le pays au complet, village par village.**

« Pour notre pays, pour nos frères. »

## Le début de la partie

1. On se réveille dans une tente, au camp de base.
2. Une grande sirène d'alerte se met à hurler, comme une alerte nucléaire des années 1940.
3. On sort de la tente. Dehors, il y a une cage d'armes, parmi les 10 autres tentes du camp.
4. Dans la cage : la première arme, la mitraillette de 1940.

## Les ennemis

- **Les zombies** : les habitants infectés par le virus Time-Off. Lunettes et circuits vert lime.
- **Les soldats** : ceux qui ont posé la bombe. Armure noire, visière et circuits rouges.
- **Les soldats sont futés.** Quand on attaque un village, ils appellent des renforts pour envoyer une vague de plus :
  - par un téléphone, dans une maison ;
  - ou par des blindés qui amènent d'autres soldats.

## Les habitants non infectés

- Les **femmes et les enfants** vont au **Camp de base 54**, à l'abri.
- Les **hommes adultes** choisissent : rejoindre notre armée, ou aller au camp.
- Ceux qui se joignent à nous combattent à nos côtés. Notre armée grossit à mesure qu'on avance.

## Les journées

- Une journée de jeu dure **2 heures réelles**.
- À la fin de chaque journée, on monte un camp et on fait un tour de magie : on devient **invisibles** pour tous les ennemis et les zombies. **La partie se sauvegarde.**
- À ce moment-là, on peut **modifier nos armes**.
- **Pour les démos, au début : une journée = 10 minutes.** Quand le jeu sera bâti, on repassera à 2 heures.

## La nuit : le journal, puis l'atelier

- Le rapport de la journée s'écrit dans un **journal**, à la main.
- Ensuite on tombe dans **l'atelier des armes**. C'est là qu'on modifie ses armes comme on veut, avec les pièces trouvées pendant la journée dans les coffres et dans l'inventaire des soldats.
- Chaque arme se démonte en morceaux.
- Après l'atelier, on regarde **la carte** pour voir dans quelle direction on va le lendemain.

## L'armure

- Le blindage a **3 couches**. On ramasse des plaques d'armure et on les ajoute au fur et à mesure, quand on en a besoin.
- On peut garder **5 plaques au maximum** dans l'équipement.

## Reprendre le pays

- La carte est grande ouverte.
- **Chaque village repris devient une nouvelle petite base.**
- Dans chaque base, il y a des **magasins** pour acheter :
  - des armes ;
  - des munitions ;
  - des modifications pour nos armes ;
  - des cannes de peinture, pour peinturer nos armes comme on veut.
- Partout sur la carte : plusieurs coffres, plusieurs armes à trouver et à modifier. On peut ramasser les armes des ennemis.
- Les animations doivent être les plus fluides possible.
- **Le jeu est gagné quand le pays au complet est repris.**

---

# Pour Claude Code : où on en est

Comparé avec ton `CLAUDE.md` (branche `mon-fps`) le 28 décembre.

## Déjà dans le jeu

- Virus Time-Off, sirène des années 1940, tente, mitraillette de 1940 au départ.
- Zombies et soldats, avec leurs couleurs.
- Survivants : femmes et enfants au Camp 54, les hommes choisissent.
- Journées, camp du soir avec bouclier d'invisibilité, sauvegarde.
- Monde ouvert, 8 villages, coffres, caisses.
- Alarme de village avec téléphone, camion de soldats d'élite.
- Établi, pièces à niveaux, chargeurs, peintures.

## Nouveau à ajouter

| # | Quoi | Détail |
|---|---|---|
| 1 | **Mode démo** | Journée de 10 minutes (`day_length` = 600) avec un réglage facile à changer pour revenir à 7200. |
| 2 | **Départ dehors** | On sort de la tente. La cage d'armes est dehors, dans un camp de 10 autres tentes. Aujourd'hui la caisse est dans la tente. |
| 3 | **L'histoire des soldats** | Ce sont eux qui ont posé la bombe. À dire au joueur au début (texte ou voix). |
| 4 | **Renforts par blindé** | En plus du camion : un blindé peut amener la vague de renfort. Le téléphone d'alarme est dans une maison. |
| 5 | **Village repris = base** | Quand un village est libéré, il devient une base avec ses magasins. |
| 6 | **Magasins** | Armes, munitions, modifications, cannes de peinture. |
| 7 | **Modifier ses armes au camp du soir** | En plus de l'établi des chalets. |
| 8 | **Ramasser l'arme d'un ennemi** | Le soldat lâche son arme en mourant. |
| 9 | **Victoire** | Reprendre tous les villages. Aujourd'hui la victoire est « tous les survivants + tous les camps ennemis ». |

## Questions pour Alex (pas encore décidées)

1. **Avec quoi on paye au magasin ?** Rien n'est décidé. Idée : des points gagnés en sauvant des gens et en reprenant des villages, ou de la ferraille ramassée sur les ennemis.
2. **« Une cage d'armes en avant de 10 autres »** : j'ai compris 10 autres tentes. Si c'est 10 autres cages d'armes, le dire.
3. **Comment on reprend un village ?** Idée : éliminer tous ses ennemis et sauver ses survivants, puis le drapeau change de couleur.

## Suggestion de Claude (à décider par Alex)

Les enfants ne sont jamais des ennemis et ne peuvent jamais être blessés : on les trouve cachés, on les escorte, ils arrivent au Camp 54. Ça garde le jeu propre et ça évite des problèmes le jour où le jeu est montré ou vendu.

## Modèles 3D que cette histoire demande (côté Claude chat)

Pas encore faits :
- la tente, la cage d'armes ;
- le téléphone d'urgence ;
- le blindé et le camion ;
- les villageois : homme, femme, enfant ;
- le comptoir de magasin et son marchand ;
- un coffre, une canne de peinture, un drapeau.
