# Mon FPS

Jeu de tir à la première personne en 3D, fait avec Godot 4.8 et GDScript. Prototype original (aucun jeu existant n'est copié).

## Idée du jeu

- L'action se passe en 2027, dans un décor aussi réaliste que possible.
- Le jeu mélange les époques, de 1940 à 2040 : armes et zones du passé, du présent et du futur.
- Il y a aussi de la magie (sorts) en plus des armes.
- Les armes ont des peintures (couleurs) que le joueur peut changer.
- C'est un gros projet à long terme : on avance par petites étapes jouables.

## Histoire

- Texte de référence, raconté par Alex : `references/HISTOIRE_ET_BUT_DU_JEU.md` (branche `supabase`).
- Des soldats ennemis ont posé une bombe sur le Québec (version fictive) pour vider les villages et prendre le pays. Elle n'a pas détruit le pays, mais elle a répandu le virus **Time-Off**, qui transforme les gens en infectés (zombies).
- Mission du joueur : sauver les survivants, rebâtir une armée et reprendre le pays, village par village. « Pour notre pays, pour nos frères. »
- Chaque partie commence toujours pareil : une sirène d'alerte des années 1940 qui monte et devient de plus en plus forte. Le joueur se réveille dans une tente du Camp 54. Il sort : dehors, juste devant, il y a une cage d'armes ouverte, et 10 autres tentes autour (`_build_cage`, `_camp_tent` dans `main.gd`). Il prend dans la cage la mitraillette de 1940 (touche E), et la partie commence : la sirène s'éteint, les infectés arrivent.
- Les autres armes se trouvent sur la carte, une par zone.
- Ennemis : infectés (au contact) et soldats hostiles (tirent de loin). Les survivants attaqués deviennent des alliés une fois sauvés.

## Règles du jeu décidées par Alex

- **Quatre magies** : **E lance la magie choisie, X en choisit une autre** (décidé par Alex ; `cast_magic`, `next_magic` dans `player.gd`). E sert d'abord à prendre ou à répondre quand il y a quelque chose tout près (`_something_near`). Feu = attaquer ; eau = énergie, redonne l'endurance pour courir (raccourci Q) ; cœur = santé (raccourci F) ; camp de base (voir plus bas). Le cœur ne marche que dans un lieu sûr (aucun ennemi à moins de 20 m, aucun coup reçu depuis 5 s), dure 30 secondes et remet la santé et la magie au plein. Il s'interrompt si le danger revient.
- **Armure** (demandée par Alex, `player.gd`) : un gilet à 3 couches. V glisse une plaque (1,5 s, 50 points chacune, ajoutés à 1,25 s quand la plaque est dans la veste) ; V gardé enfoncé les met à la suite. L'armure prend les coups avant la santé. 5 plaques de rechange au maximum (`references/armure/`) ; 3 au départ, puis sur les soldats (35 %, toujours sur l'élite), dans les coffres et au magasin (rayon PROTECTION). Modèles de l'autre Claude dans `assets/objets/` : `armure_fps.glb` (mains, animation `poser_plaque`), `plaque_armure.glb` (au sol), `icone_plaque_armure.png` (écran). Test : `tests/armure.gd`.
- **Camp de base** (`scripts/camp_base.gd`, demandé par Alex) : la 4e magie bâtit une tente et un feu, seulement à l'abri (même règle que le cœur), pour 50 de magie. Un seul à la fois, gardé dans la sauvegarde. À l'intérieur (6 m) les ennemis ne nous voient pas et on reprend santé et magie ; tirer trahit la place pendant 6 secondes. Test : `tests/magie.gd`.
- **Viser** (décidé par Alex) : clic droit tenu, avec toutes les armes. Sans lunette, la mire se place devant l'œil (`aim`, hauteur `sight` de chaque arme dans `_define_weapons`) : tir plus groupé, marche plus lente. Images : `tests/viser.gd`.
- **Endurance** : courir la vide ; à zéro on est à bout de souffle. **Caps Lock est un interrupteur** (décidé par Alex, `pace` dans `player.gd`) : un appui pour courir, deux appuis rapides pour sprinter (plus vite, plus fatigant), un autre appui pour marcher. S'arrêter plus de 0,6 s ou s'essouffler coupe la course ; viser fait une pause. L'arme suit les pas avec `mouvement_fps.glb` (`_move_clip` dans `player.gd`), glissé entre la caméra et `holder` ; tirer ou recharger relève l'arme. Test : `tests/lieux.gd`.
- **Pièces d'arme à trouver** sur la carte, montées sur l'arme en main (E) : viseur (précision), poignée (moins de recul), chargeur long (plus de munitions), silencieux (tir étouffé, sans flamme). Une seule pièce de chaque sorte par arme.
- **À venir** : fabriquer ou recréer une arme à partir de morceaux ; d'autres sortes de viseurs, poignées et chargeurs.
- **Campagne par journées** (pas des parties séparées) : on avance tranquillement et l'action monte de jour en jour (plus d'infectés, plus de soldats, plus rapides ; encore plus la nuit).
- **Survivants et tâches** (décidé par Alex, `scripts/taches.gd` et `scripts/menu_taches.gd`, voix : `references/voix/villageois/`) : E pour parler à la personne sauvée, puis on clique sa première tâche à la souris (la partie s'arrête pendant ce temps). Un enfant va toujours à l'abri. Tâches : à l'abri, équipe, bâtir, garder, bûcher, piocher, ferme, tireur d'élite, pigeon, camion. **Tout se change le soir** : page « Qui fait quoi ? » du journal, après le rapport (- et + par tâche, < et > par personne) ; `sync_people` dans `main.gd` applique les changements. Chaque personne a un nom et reste dans la sauvegarde (clé « gens »). **Les effets chiffrés (`JOBS`, `work_day`) et le droit des femmes à toutes les tâches sont proposés par Claude, à confirmer par Alex.** Test : `tests/taches.gd`.
- **Camp de survie** : à la nuit tombée, le joueur ouvre le livre (L). Un bouclier entoure le groupe et le rend invisible aux ennemis, la partie est sauvegardée, puis on regarde la lune et le résumé de la journée s'affiche. Le jour suivant commence, tout au plein. **À 20 h** (demandé par Alex), il se fait tout seul dès que le combat est fini (`_check_late`) ; après 20 h, plus aucun rôdeur n'arrive.
- **Livre et bouclier du camp** (`open_book` dans `main.gd`, fichiers `assets/magie/`, guide : `references/magie_camp/`) : livre en main, incantation avec voix, puis le bouclier doré s'ouvre à 2,9 s, 2 m devant le joueur (rayon 9 m). Au lever du soleil il se referme et le livre est rangé. Test et images : `tests/camp_nuit.gd`.
- **Chalet caché des montagnes** (`scripts/chalet.gd`, guide : `references/chalet_montagne/`) : au nord-ouest (`HIDDEN_CABIN` dans `world.gd`). E ouvre la porte, puis la bibliothèque de gauche, qui cache la pièce des cinq outils spéciaux. La carte au laser ne le montre pas avant qu'on l'ait trouvé (`secret`). **Ce que fait chaque outil reste à décider par Alex.**
- **Les Buttes-Vertes** (`_hamlet` dans `world.gd`, guide : `references/hameau_buttes/`) : sept maisons bâties dans des buttes de gazon, à l'ouest, au sud de Mont-Corbeau. On n'entre pas dans les maisons.
- Un nouveau lieu s'ajoute à la fin de `places` et dans `LATE_CLEAR`, pour que le reste du monde (et les sauvegardes) ne change pas.
- **Le travail** (`scripts/travail.gd`, modèles dans `assets/travail/`, guides : `references/heros/`, `references/travail_bois_mine/`) : autour du Camp 54 et des villages repris, sans ennemi à moins de 20 m. La vue recule et on voit le héros. Hache (E marque un sapin ; ensuite E coupe au ras du sol, B coupe à 4 pieds) : 3 ou 4 planches par arbre. Pioche : 6 de fer par grosse roche, qui se remplit après 3 jours. Le camion (`scripts/camion.gd`) vient chercher le bois ; le soir tout est rentré. Un coup reçu arrête le travail.
- **Clôtures** : une souche de 4 pieds est un piquet. Deux piquets à moins de 13 m se relient tout seuls (deux fils au plus par piquet). B plante un piquet de plus (1 planche) dans un trou. Quand la clôture fait le tour (60 m² au moins), c'est un champ pour les vaches. Dessiné en vert sur la carte.
- **Bâtir** (`scripts/batir.gd`, guide : `references/village_defenses_ferme/`) : le chantier à l'entrée du Camp 54 vend outils, ferme et défenses ; les magasins des villages vendent outils et défenses. Maison d'un village repris : 18 planches (cinq arbres), 4 habitants. Ferme : ferraille chaque soir, moitié plus avec la grange. La nuit, un village peut être attaqué (une chance sur quatre) : sa force (défenses et maisons) décide, le journal le raconte ; un village repris n'est jamais perdu. **Prix, gains et attaques proposés par Claude, à confirmer par Alex.**
- **Secteur repris** (`secured` dans `main.gd`) : alentours d'un village repris ; ceux du Camp 54 une fois Sainte-Aurore reprise. Presque plus d'ennemis. Test : `tests/travail.gd` (`PARTIE=arbres` ou `PARTIE=batir` pour une moitié).
- **Villageois** (`scripts/villageois.gd`, guide : `references/villageois/`) : ils se promènent devant les maisons réparées et au Camp 54 (8 visibles au plus), saluent le joueur, rentrent se cacher si un ennemi approche. Deux viennent chercher le bois avec le camion ; quelqu'un cloue pendant qu'on répare une maison.
- **Tours de tireurs** (`_raise_tower`, `_keep_watch` dans `batir.gd`) : 6 au plus par village, à 60 m, 10 planches et 3 de fer chacune, force +2. Une tour ne tire que si quelqu'un a la tâche « tireur d'élite » (vide, elle vaut 1 de force de moins). Le tireur vise à 75 m (60 points par balle). E monte et descend l'échelle.
- **Sons** (`scripts/sons.gd`, fichiers dans `assets/sons/`, guide : `references/sons/`) : pas, hache, pioche, arbre, canne, bouclier, camion, animaux.
- **Sauvegarder quand on veut** (demandé par Alex) : Échap ouvre le menu (`scripts/pause.gd`, la partie s'arrête), F5 sauvegarde sans menu. `save_now` et `_today_state` dans `main.gd` : la clé « now » garde l'heure, le regard, la santé, les balles et le journal du jour. Les ennemis déjà apparus ne sont pas gardés. Test : `tests/partie.gd`.
- **Patrouilles de reconnaissance** (`scripts/patrouilles.gd`, demandées par Alex) : 3 à 5 soldats marchent sur les routes, surtout au centre du pays, jamais à moins de 150 m du Camp 54 (1 patrouille au jour 1, puis jusqu'à 4). S'ils nous voient (38 m, devant eux) ou entendent un tir sans silencieux (70 m), le soldat à la radio appelle : 12 secondes pour l'abattre, sinon un camion d'élite arrive par la route. Une patrouille qui traverse un village repris le signale : attaque certaine la nuit. Le pigeon annonce un endroit le matin, juste 8 fois sur 10, marqué sur la carte M. **Chiffres proposés par Claude, à confirmer par Alex.** Éteintes dans les autres tests (`patrouilles` en méta pour les allumer). Test : `tests/patrouilles.gd`.
- **À venir, notes d'Alex du 29 décembre** (fin de `references/HISTOIRE_ET_BUT_DU_JEU.md`) : livraisons entre villages, ville au centre, plan de la ferme sur la carte ; modèles à faire par l'autre Claude : enfant, tireur d'élite, soldats du village, maison en trois états.
- **Menu du soir** (`scripts/soir.gd`, ordre décidé par Alex) : 1 journal ; 2 atelier des armes ; 3 remplir les chargeurs, un par un ; 4 carte au laser. Espace : suite ; Retour arrière : étape d'avant. La page des tâches fait partie du journal.
- **Journal** (`scripts/journal.gd`, images et police dans `assets/journal/`, guide : `references/journal_atelier/`) : le rapport s'écrit à la main, lettre par lettre. Page de gauche : `_day_report` dans `main.gd`. Page de droite : ce qu'on a trouvé, noté pendant la journée par `note_found` (coffres, soldats, ailleurs ; remis à zéro chaque matin).
- **Atelier des armes** (`scripts/atelier.gd`, hérite de `etabli.gd`) : l'arme est posée sur le tapis, démontée, avec le nom de chaque morceau. Les places viennent du début de l'animation `assemblage`. **Où modifier ses armes (décidé par Alex)** : le soir à l'atelier, le jour seulement au magasin d'un village repris (T). Il n'y a plus d'établi dans les chalets.
- **Carte du soir** (`scripts/carte_papier.gd`) : un parchemin dessiné à l'encre. Une flèche orange montre la destination de demain (par défaut le village ennemi découvert le plus proche). A/D ou souris : changer ; E : ajouter ou enlever une étape (6 au maximum, `plan` dans `main.gd`, sauvegardé) ; Espace : partir. Le lendemain, la boussole guide d'une étape à l'autre. La carte M (`map_view.gd`) en hérite.
- **Carte au laser** (`scripts/carte_laser.gd`, demandée par Alex) : même plan, touche L pendant la carte du soir. Des lasers dessinent tout le pays, même les lieux pas encore découverts. Test : `tests/soir.gd` ; dans les autres tests, le menu passe tout seul (`evening_auto`).
- **Sauvegarde** : `user://sauvegarde.json` (jour, camp, équipe, armes et pièces). Mourir fait reprendre à la dernière sauvegarde. Touche N dans la tente : nouvelle partie.
- **Niveau personnel** : il monte avec l'expérience (infecté éliminé 10, survivant sauvé 50, pièce ou objet trouvé 25, journée survécue 100) ; affiché en haut et dans le résumé du soir.
- **Look des armes** : les peintures se trouvent (cannes de peinture : désert, or, néon ; branche de sapin : camouflage avec de vraies branches sur l'arme). Touche C : changer parmi les peintures trouvées.
- **Vrais chargeurs** : chaque arme a des chargeurs de rechange qui gardent leurs balles. Recharger échange le chargeur ; celui qu'on retire reste en stock. Les chargeurs vides trouvés s'ajoutent au stock. Le soir, au camp de survie, tous les chargeurs sont remplis pour le lendemain.
- **Monde ouvert** (`scripts/world.gd`) : un pays libre d'environ 1,1 km sur 1,1 km, on va où on veut. Huit villages (Sainte-Aurore, Pont-des-Sapins, Val-Lunaire, Saint-Éloi-du-Nord, Baie-des-Brumes, Mont-Corbeau, Anse-Dorée, Fort-Boréal) reliés par des routes en boucle, la rivière aux Loups et ses 3 ponts. La forêt est remplie par un quadrillage : chaque case reçoit un lieu différent (chalet de chasse, campement abandonné avec coffre, camp ennemi, lac, repère unique visible de loin : tour radio, tour à feu, rocher, hélicoptère écrasé, scierie, croix). Le hasard a une graine fixe : le monde est toujours le même.
- **But du jeu** : reprendre les 8 villages (« Le pays est libre »). En plus, à trouver : 49 survivants (3 par village, 1 par chalet, 8 de plus près du départ) et 12 camps ennemis, qui rapportent de la ferraille. Un survivant apparaît, attaqué par des infectés, quand on s'approche de sa cachette. Un camp ennemi se réveille quand on s'approche ; tous ses soldats éliminés, son drapeau rouge devient bleu.
- **S'orienter** : boussole en haut de l'écran (direction regardée, distance et direction du Camp 54) ; touche M : carte du pays, où les lieux s'ajoutent quand on les découvre. Les coffres (E) donnent des pièces, peintures ou chargeurs vides.
- **Reprendre un village** (`_check_villages` dans `main.gd`) : éliminer sa garnison (des soldats : 4 au jour 1, puis 3 + numéro du jour, maximum 10) et sauver ses 3 survivants. Si on fuit, les ennemis restants attendent. Drapeau rouge puis bleu, village en bleu sur la carte. Règle proposée par Claude, à confirmer par Alex.
- **Base** : un village repris n'a plus d'alarme ni d'ennemis qui apparaissent dedans. Une armurerie s'installe au coin de la rue, près du drapeau : magasin (E) et établi (T). Son décor suit deux photos données par Alex : mur de planches de pin avec des armes debout (`_shop_stand`, `_gun_wall` dans `world.gd`) et vitrine en verre avec des armes couchées (`_gun_case`). Aucune marque réelle.
- **Magasin** (`scripts/magasin.gd`, prix dans `RAYONS`) : armes, munitions, modifications, peintures. Les pièces or restent réservées aux coffres. On paye en **ferraille** (gains dans `GAIN`, `main.gd` : infecté 2, soldat 5, élite 15, survivant 20, camp 60, village 120). Monnaie confirmée par Alex. Tests : `tests/village.gd`, et `tests/depart.gd` pour le début de partie.
- **Mode démo** : `DEMO := true` en haut de `main.gd` donne des journées de 10 minutes. Mettre `false` pour revenir à 2 heures.
- **Histoire de la bombe** (`scripts/histoire.gd`, demandée par Alex) : au début d'une nouvelle partie, 36 secondes dessinées par code et écrites à la main (soldats, bombe, nuage vert du virus, infectés, Camp 54), puis la sirène réveille le joueur. Espace : passer. Pas après une mort (`story_seen`), ni dans les tests (`show_story` pour la voir). Test : `tests/depart.gd`.
- **Reste à faire de l'histoire** : ramasser l'arme d'un ennemi.
- **Horloge du jeu** : 2 heures réelles = 12 heures du jeu (10 minutes en démo). Le jour va de 6 h à 18 h, l'heure est affichée en haut. À 18 h la nuit tombe.
- **Début plus calme** : le jour 1, peu de rôdeurs le matin (2, puis jusqu'à 7 le soir), un seul infecté attaque chaque survivant, 3 soldats par camp ennemi. Il y a des soldats dès le jour 1 (demandé par Alex) ; l'alarme commence au jour 2. Les infectés ont 110 points de vie au jour 1, puis 12 de plus par jour (maximum 230). 8 survivants de plus autour du Camp 54 et de Sainte-Aurore (49 en tout).
- **Caisses** : ravitaillement (blanche à croix rouge : santé, énergie, magie au plein) et munitions (verte à bande jaune : remplit tous les chargeurs). Dans chaque village, à chaque chalet, dans chaque camp ennemi et le long des routes. Chaque caisse sert une fois ; elle reste fermée si on n'en a pas besoin.
- **Ennemis malins** (`scripts/enemy.gd`) : tous contournent maisons, murs et arbres. Leur intelligence monte avec les jours (jours 1-2 : 0 ; 3-4 : ils encerclent, les soldats bougent en tirant ; 5-6 : zigzags, les soldats gardent leurs distances ; 7 et plus : tirent plus vite et plus juste). Dans un village il y a plus d'ennemis (2 + numéro du jour en plus).
- **Zombies contre soldats** (décidé par Alex : les zombies ne sont les alliés de personne) : chacun s'en prend au plus proche, le joueur ou l'autre camp, à 20 m ou moins (`_look_for_rival` dans `enemy.gd`). Un ennemi tué par l'autre camp ne donne ni point, ni expérience, ni ferraille, mais il compte pour reprendre un village. Test : `tests/rivaux.gd`.
- **Alarme des villages** (demandé par Alex : téléphone dans une maison, renforts par blindé) : dans chaque village, une maison où on peut entrer (`_phone_room` dans `world.gd`) contient le téléphone rouge ; un fil la relie à la sirène. Dès le jour 2, quand le joueur entre dans un village, un soldat « guetteur » court dans la maison pour appeler. Éliminé à temps : pas d'alarme ce jour-là. Sinon des soldats d'élite arrivent (bandes dorées, sac radio ; plus solides, tirent mieux). Une fois par village et par jour. Le 1er appel envoie le blindé, le 2e le camion, et ainsi de suite (`_send_help`).
- **Blindé** (`scripts/blinde.gd`, groupe `vehicles`, construit par code en attendant un modèle) : il roule jusqu'au village, ouvre ses portes arrière, et sa tourelle tire (45 m, lente à tourner). 420 points : les balles comptent pour un quart, le double dans le moteur (grilles rouges à l'arrière), la boule de feu au complet. Détruit : 60 ferraille ; l'épave disparaît le matin. Test : `tests/alarme.gd`.
- **Améliorations d'élite** (les meilleures, laissées par les soldats d'élite, gérées dans `main.gd`) : canon lourd (+30 % dégâts), détente rapide (tire 20 % plus vite), lunette de précision, crosse renforcée (moitié moins de recul). Une de chaque sorte par arme, gardées dans la sauvegarde. Leurs modèles 3D se montent sur la mitraillette (`attach_elite`).
- **Reprise d'une sauvegarde** : on se réveille là où on a monté le camp de survie, arme en main (la tente ne sert qu'aux nouvelles parties).
- **Sirène du matin** (décidé par Alex) : la sirène sonne à chaque début de journée, environ 12 secondes, puis s'éteint doucement (`_sound_siren`, `_stop_siren`). La toute première dure jusqu'à ce qu'on prenne l'arme. Test : `tests/sirene.gd`.
- **Apparence des ennemis** : infectés avec lunettes et circuits VERT LIME ; soldats hostiles en armure noire avec visière et circuits ROUGES.
- **Images de référence** (faites par l'autre Claude avec 3-2-1 Action, à lire seulement, ne pas modifier) : `C:\Users\Alexm\Videos\3-2-1-action\references` (armes, mains, magie, decors, personnages).

## Partage du travail (décidé par Alex)

- L'autre Claude (chat) fait les modèles : armes, mains, pièces, animations, images. Il pousse sur la branche `supabase`, dossier `references/` (guide : `references/pieces_3d/LISEZ_MOI_CLAUDE_CODE.md`).
- Ce Claude-ci (Claude Code) fait la carte, tout le code, les scènes et Git, sur la branche `mon-fps`. C'est lui qui branche les modèles dans le jeu.
- Toujours relancer `tests/smoke.gd` après un changement.

## Modèles 3D branchés

- Copiés de la branche `supabase` vers `assets/armes/` et `assets/voix/` (avec `git ls-tree` + `git cat-file blob`, car `git show` échoue sur les chemins trop longs).
- **Mitraillette Résistance** = `arme_1940_mitraillette_metal_fps.glb` (arme + mains à squelette). Animations : `tir` à chaque coup, `recharge_speciale` au calme, `recharge_combat` avec cri de guerre (`assets/voix/`) si un ennemi est à moins de 30 m. Sans le fichier, le jeu retombe sur le modèle construit par code.
- Accessoires (`accessoires_armes.glb`) posés sur `attache_viseur`, `attache_poignee`, `attache_silencieux`. Pièces d'élite (`ameliorations_elite.glb`) : voir `attach_elite` dans `player.gd`.
- **Armes de poing** (touches 5 et 6) : Pistolet Boréal 9 mm (2027, 15 balles, au poste de contrôle de Sainte-Aurore) et Revolver Vieux-Nord (1960, 6 coups, au magasin général d'Anse-Dorée). Un tir par clic. `missing` = pièces absentes (pas de crosse sur le pistolet, chargeurs court et tambour impossibles sur les deux) ; le revolver refuse le chargeur long.
- **Camouflages** : `camo_<foret|neige|orange_lexos>_<metal|pistolet|revolver>.jpg` (copies allégées des .png), posés par `_apply_skin`. Neige et orange se trouvent dans les villages.
- **Armes longues** (touches 7 et 8) : Fusil à pompe Bûcheron (1970, 8 plombs, caserne de Val-Lunaire) et Fusil de précision Harfang (2027, caserne de Mont-Corbeau). Tous deux aussi au magasin. Le fusil à pompe se recharge cartouche par cartouche (`shell_step`, `_next_shell`) ; un clic coupe la recharge pour tirer. Son animation `tir` contient déjà la manœuvre et la douille (`shell` = false).
- **Lunette** (`_update_aim` dans `player.gd`, image `assets/lunette/`) : clic droit tenu, seulement si l'arme a `scope` (angle de vue : 12 pour le fusil de précision, 30 pour le fusil d'assaut, 25 pour la lunette d'élite sur n'importe quelle arme). Un appui sur Caps Lock : retenir son souffle 3 s. Test : `tests/longues.gd`.
- La carabine, le fusil d'assaut et le fusil à impulsion sont encore construits par code. Pas encore branchés pour le joueur : mitraillette bois, pliante 1940, perforée 1950, `mains_magie_fps.glb`.
- `tests/poing.gd` : images et règles des armes de poing.
- `tests/arme3d.gd` enregistre des images de l'arme 3D ; `tests/inspecte.gd` affiche les noeuds et animations d'un .glb.

- **Ennemis** (`assets/personnages/`, guide : `references/personnages_3d/LISEZ_MOI_CLAUDE_CODE.md`) : `zombie_lunettes_vertes.glb` et `soldat_lunettes_rouges.glb`, branchés dans `scripts/enemy.gd`. Ils regardent vers +Z (tournés de 180°). `_process` choisit l'animation d'après la vitesse. Le coup du zombie porte à 0,42 s : on peut l'éviter en reculant. Le soldat tient la perforée 1950 (os `arme`) ; en visant, son corps se met de profil (`AIM_TURN`) et `scripts/visee_modifier.gd` garde sa tête vers la cible. `marche_vise` est fabriquée par code (jambes de `marche`, haut de `vise`). Le corps reste 8 s au sol.
- **Hôpital de campagne** (`scripts/hopital.gd`, au Camp 54, à l'est des tentes) : d'après deux photos données par Alex. Couloir, salle de soins et salle des lits où on peut entrer ; les quatre autres salles sont fermées. Dans la salle des lits, E pour se coucher : la santé remonte au plein en 4 secondes (`lie_down` dans `main.gd`). Refusé si un ennemi est tout près ; un coup reçu réveille. Test : `tests/hopital.gd`.
- **Décor de la carte** (`scripts/decor.gd` et `assets/decor/`, guide : `references/decor_carte/LISEZ_MOI_CLAUDE_CODE.md`) : `maquiller(world)` pose des textures sur les matériaux de `world.cache`, `sapins` dessine la forêt, `_undergrowth` dans `world.gd` met l'herbe haute et les roches des chalets. Un matériau avec la marque `uni` garde sa couleur. `montagnes(world)` entoure le pays de vraies montagnes (décor seulement, sans collision ; le terrain de jeu reste plat). `maquiller` ne règle pas les lumières éteintes : la lune l'est dans `main.gd`, sinon le soleil perdrait son rond. Images du ciel, jour, soir et nuit : `tests/ciel_vues.gd`. Images : `tests/decor_vues.gd`. Fluidité : `tests/fps.gd` (à lancer seul).
- **Coffre et caisses** (`assets/objets/`, guide : `references/objets_3d/LISEZ_MOI_CLAUDE_CODE.md`) : `_container`, `open_container` et `refuse_container` dans `world.gd`. L'objet trouvé (`_loot_node` dans `main.gd`) sort au point « contenu ». Déjà vidé dans la sauvegarde : ouvert tout de suite. Pas besoin : le couvercle s'entrouvre et se referme. Test : `tests/caisses.gd`.
- Les armes sans `_fps` commencent démontées (début de `assemblage`) : prendre la fin de cette animation.
- `tests/perso.gd` : images de chaque pose. `tests/combat.gd` : vrai combat et fluidité avec 24 ennemis (à lancer seul pour mesurer la fluidité).

## Établi, pièces à niveaux et chargeurs

- `scripts/etabli.gd` : écran de l'établi (touche T au magasin d'un village repris). W/S choisit la pièce, A/D change le niveau. L'arme se monte avec l'animation `assemblage` ; avantages en vert, désavantages en rouge.
- Chiffres dans `assets/armes/ameliorations_pieces.json` (fait par l'autre Claude, à ajuster en jouant). Pièces : ressort, culasse, canon, détente, crosse ; niveaux 1 gris, 2 bleu, 3 rouge, 4 or. Il faut trouver une pièce avant de la monter ; une pièce trouvée sert à toutes les armes.
- Où les trouver : bleu sur les soldats ordinaires (15 %), rouge sur les soldats d'élite (40 %), or dans un coffre sur quatre.
- Chargeurs : court (20), normal (30), tambour (50, donné par la pièce « chargeur »). Les autres armes gardent les mêmes proportions selon leur chargeur d'origine.
- **Démonter les armes** (demandé par Alex) : R à l'établi met l'arme en morceaux ou la remonte (`take_apart`, places dans `APART`). Un morceau changé se détache puis se remet. Viseur, poignée et silencieux s'enlèvent (A), vont en réserve (`acc_stock` dans `player.gd`, sauvegardé) et se montent sur une autre arme (D). Les améliorations d'élite restent fixées. Test : `tests/demonte.gd`.
- « Vitesse de visée » et « marche en visant » changent la vitesse de marche.
- Lancer plusieurs tests en même temps : donner à chacun son propre dossier `APPDATA`, sinon ils partagent `sauvegarde_test.json`.

## Organisation

- `scripts/bras_modifier.gd` : bras gauche en vue du joueur (manche amincie, coude accroché sous l'écran ; la main suit les animations). Hors recharge, la main gauche tient le chargeur (décidé par Alex) et le bras ne doit pas le traverser ; pendant la recharge, l'animation mène la main. Réglages : `elbow`, `thickness`, `grip_pitch`, `grip_shift`, `open_fingers`, `open_drum` (doigts ouverts selon le chargeur). Images : `tests/main_chargeur.gd`.

- `scripts/world.gd` : le monde ouvert et les endroits utiles au jeu. `scripts/map_view.gd` : la carte à l'écran (touche M). `tests/carte.gd` enregistre des images, `tests/fps.gd` mesure la fluidité, `tests/saccades.gd` cherche les images figées (à lancer seuls). Un nouveau genre de matériau ou de texte 3D se prépare dans `_warm_up` (`main.gd`), sinon l'image se fige la première fois qu'on le voit. Un son long calculé par `sfx.gd` se prépare dans `prepare`, pour la même raison.

- `project.godot` : configuration du projet. `main.tscn` : scène principale (un seul nœud avec `scripts/main.gd`).
- `scripts/main.gd` : touches, ciel, lumière, carte (trois zones : 1940 à l'ouest, 2027 au centre, 2040 à l'est), apparition des robots.
- `scripts/player.gd` : déplacement, caméra, armes (recul, dispersion, douilles, rechargement), sort de boule de feu avec les mains, peintures, vie et mana.
- `scripts/weapon_models.gd` : modèles 3D détaillés des armes, pièce par pièce, à l'échelle réelle.
- `scripts/sfx.gd` : sons fabriqués par calcul (tirs, culasse, chargeur).
- `scripts/enemy.gd` : ennemis, soit infecté (frappe au contact), soit soldat (tire de loin).
- `scripts/ally.gd` : allié en danger ; on gagne sa confiance en détruisant ses attaquants, puis on l'engage (touche E) et il combat avec le joueur.
- `scripts/fireball.gd` : sort boule de feu.
- `scripts/hud.gd` : viseur, vie, mana, munitions, score. Les messages jaunes s'affichent en bas au centre, comme des sous-titres (demandé par Alex : ils cachaient la liste de gauche). Test : `tests/ecran.gd`.
- `tests/campagne.gd` : images du Camp 54, de la nuit, du bouclier et du résumé. `tests/perso.gd` : images des ennemis.
- `tests/smoke.gd` : test automatique. `tests/preview.gd` : enregistre des images de chaque arme et du sort.
- `jouer.bat` : double-clic pour lancer le jeu.

Tout est construit par code (pas de scènes faites à la main dans l'éditeur). Les touches sont créées dans `main.gd` avec des touches physiques, pour marcher sur tous les claviers.

## Règles de travail

1. Faire un seul petit changement à la fois.
2. Après chaque changement, lancer le jeu et lire les erreurs, puis les corriger avant de continuer :
   - `godot_console --headless --path . --quit-after 240` (démarrage sans fenêtre)
   - `godot_console --headless --path . --script res://tests/smoke.gd` (test du tir, de la magie, des peintures)
   - `godot_console --path . --script res://tests/preview.gd` enregistre des images dans `tests/` (armes en main, de profil, sort) : les regarder après tout changement visuel.
3. GDScript typé : écrire `var x: Type = ...` quand la valeur vient d'un dictionnaire ou d'un tableau (sinon `:=` donne une erreur).
4. Expliquer simplement, en français, ce qui a été fait.
5. Ne pas copier un jeu existant : noms, armes, cartes et personnages sont originaux.

Si `godot_console` n'est pas trouvé, l'exécutable est dans
`%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\`.

## Dépôt

GitHub : https://github.com/alexmarceauprevost812-source/marceau-game
