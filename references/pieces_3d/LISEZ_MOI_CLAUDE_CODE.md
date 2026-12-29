# marceau-game : armes, mains et magie (pour Claude Code)

Aucun fichier du jeu n'a été modifié, aucun commit. Tous les .glb ont été importés sans erreur dans Godot 4.8.
Échelle en mètres, avant = -Z. Les modèles sont des coques visuelles de jeu, faites de zéro.

## Partage (décidé par Alex)
- Claude Code : la map, le code, les scènes, Git.
- Claude (chat) : armes, mains, pièces, animations, images avec 3-2-1 Action.

## Fichiers
| Fichier | Contenu |
|---|---|
| `arme_1940_mitraillette_bois_fps.glb`, `..._metal_fps.glb` | Arme + mains avec squelette. **À utiliser en vue du joueur.** Animations : `tir`, `recharge_speciale`, `recharge_combat` |
| `arme_1940_mitraillette_pliante_fps.glb`, `arme_1950_mitraillette_perforee_fps.glb` | Deux autres armes, mêmes mains, mêmes noms d'animations. Versions sans `_fps` = arme seule avec `assemblage` |
| `ameliorations_elite.glb` | `canon_lourd`, `detente_rapide`, `lunette_precision`, `crosse_renforcee`. Animations `poser_<nom>` |
| `arme_1940_mitraillette_bois.glb`, `..._metal.glb` | Arme seule, pièces séparées (au sol, sur un ennemi, à l'établi). Même chose + `assemblage` |
| `accessoires_armes.glb` | `silencieux`, `viseur_point_rouge`, `viseur_lunette`, `viseur_holo_2040`, `poignee_verticale`, `poignee_inclinee`. Animations `poser_<nom>` |
| `mains_magie_fps.glb` | Mêmes mains + `boule_feu`. Animations : `repos`, `sort_charge`, `sort_lance`, `sort_complet`. Origine = caméra |
| `camo_<foret,neige,orange_lexos>_<arme>.png` | Camouflages sapin : remplacer `albedo_texture` du matériau de l'arme (`mitraillette_1940`, `mitraillette_pliante_1940`, `mitraillette_perforee_1950`) |
| `feu_*.png` | Étapes de la boule de feu, transparentes |
| `../voix/*.wav` | Cris de guerre |

## Branchement
- Accessoires : placer la pièce en enfant de `attache_silencieux`, `attache_viseur` ou `attache_poignee`, position zéro. Prendre un seul noeud du fichier, pas les six.
- Version bois : cacher `poignee_avant` si on pose une autre poignée. Avec le silencieux, cacher `flash_tir` et déplacer l'effet au bout.
- Position de départ de l'arme sous la caméra : environ (0.135, -0.185, -0.36), à ajuster.
- `tir` dure 0,17 s et se joue en boucle pour l'automatique.
- `flash_tir` et `douille` ont une échelle presque nulle au repos : c'est voulu.
- `recharge_combat` : lancer le cri à 2,95 s. La culasse claque vers 4,7 s.
- Boule de feu : pour le vrai tir, cacher `boule_feu` à 0,33 s de `sort_lance` et créer un projectile. Ajouter une OmniLight3D orange dessus.

## Les trois armes
| Arme | Chargeur | Main gauche |
|---|---|---|
| mitraillette 1940 (bois, metal) | droit, sur le côté gauche | poignée avant (bois) ou manchon (metal) |
| mitraillette pliante 1940 | droit, vers le bas | sur le logement du chargeur |
| mitraillette perforée 1950 | courbe, sur le côté gauche | sous le manchon perforé |
| pistolet 9 mm 2027 (`arme_2027_pistolet_9mm`) | dans la poignée | sous la poignée, en soutien |
| revolver 1960 (`arme_1960_revolver`) | barillet de 6 coups | sous la poignée, en soutien |
| fusil à pompe 1970 (`arme_1970_fusil_pompe`) | tube sous le canon, cartouches une par une | sur la pompe |
| fusil de précision 2027 (`arme_2027_fusil_precision`) | chargeur vers le bas | sous le garde-main |

Les trois ont les mêmes noeuds : `attache_silencieux`, `attache_viseur`, `attache_poignee`, `main_gauche`, `main_droite`, `detente`, `crosse`, `chargeur`, `culasse`, `flash_tir`, `douille`.

### Armes de poing : ce qui change
- Mêmes noms d'animations (`tir`, `recharge_speciale`, `recharge_combat`, `assemblage`) et mêmes points d'attache.
- **Semi-automatique :** jouer `tir` une fois par clic, pas en boucle.
- **Pistolet :** le noeud `culasse` est la glissière. À la recharge elle reste ouverte puis claque en avant. Pas de noeud `crosse`.
- **Revolver :** le noeud `chargeur` est le barillet (il sort sur le côté à la recharge, il tourne à chaque tir) et `culasse` est le chien. Pas de douille éjectée. 6 coups, pas de chargeur court ni de tambour.
- Matériaux : `pistolet_9mm_2027`, `revolver_1960`. Camouflages : `camo_<couleur>_pistolet.png`, `camo_<couleur>_revolver.png`.

### Armes longues : ce qui change
- **Position à l'écran :** ces deux armes sont longues. Dans mes aperçus, l'origine de l'arme est à environ (0.105, -0.150, -0.115) de la caméra (repère Godot), pour que la crosse passe derrière la caméra. À ajuster.
- La main gauche tient l'avant de l'arme : son bras passe près de la caméra et paraît gros. `bras_modifier.gd` devra l'amincir comme pour la mitraillette, surtout pendant les recharges.

**Fusil à pompe** (matériau `fusil_pompe_1970`)
- `tir` dure 0,67 s et contient déjà le coup de pompe et la cartouche vide éjectée : pas de tir plus rapide que ça. Un coup par clic.
- Noeud `pompe` (glisse vers l'arrière, la main gauche le suit). `culasse` s'ouvre avec la pompe.
- Noeud `chargeur` = la cartouche qu'on insère (avec `balle`, son culot). Pas de chargeur court ni de tambour.
- Recharge cartouche par cartouche, comme dans les vrais jeux : `recharge_debut` (0,33 s), puis `recharge_cartouche` (0,71 s) autant de fois qu'il manque de cartouches, puis `recharge_fin` (0,92 s, avec le coup de pompe). On peut couper après une cartouche pour tirer.
- `recharge_speciale` et `recharge_combat` existent aussi (3 cartouches d'un coup, arme vers le ciel, coup de pompe), pour garder le même code que les autres armes.
- `pompe` (0,38 s) : le coup de pompe seul.
- Peinture en plus : `camo_or_grave_pompe.png` (or gravé sur le métal, le bois reste en bois).

**Fusil de précision** (matériau `fusil_precision_2027`)
- Culasse à traction droite : `tir` dure 1,17 s (le coup part, la main droite tire la culasse et la repousse, la douille sort vers 0,6 s). Un coup par clic.
- Noeuds en plus : `lunette`, `bipied` (replié), `garde_main`. Pour poser un autre viseur sur `attache_viseur`, cacher `lunette`.
- Idée pour la visée (clic droit) : cacher l'arme et afficher un réticule plein écran avec un champ de vision réduit. Rien n'est fourni pour ça encore.

### Correction
- Pistolet et revolver (`_fps.glb`) : la main droite ne s'ouvre plus pendant la recharge. Fichiers remplacés.

## Améliorations d'élite
| Pièce | Où la mettre | À cacher |
|---|---|---|
| `canon_lourd` | enfant de `attache_silencieux` (remplace le silencieux) | rien |
| `lunette_precision` | enfant de `attache_viseur` | rien |
| `detente_rapide` | enfant de la racine de l'arme, même position que le noeud `detente` | `detente` |
| `crosse_renforcee` | enfant de la racine de l'arme, position zéro | `crosse` (et `collier` sur la version bois) |

Avec `canon_lourd`, déplacer `flash_tir` de 0,17 m vers l'avant.

## Niveaux des pièces (demandé par Alex)
Chaque pièce interne de l'arme existe en 4 niveaux, reconnus par leur couleur : 1 gris (origine), 2 bleu, 3 rouge, 4 or.
Chaque pièce a des avantages ET des désavantages. Tout est dans `ameliorations_pieces.json` : couleurs, noeud à colorer, pourcentages par niveau.
- Pièces à niveaux : `ressort`, `culasse`, `canon`, `detente`, `crosse`. Ces noeuds existent dans les trois armes.
- **Chargeurs** (pas de niveau, trois types) : court 20 balles, normal 30, tambour rond 50. Modèles dans `chargeurs.glb`. Pour changer : `$chargeur.mesh = <mesh du noeud voulu>`, rien à déplacer, les animations de recharge continuent de marcher. Le chargeur vide gardé en poche garde son type.
- Pour montrer le niveau : mettre un `material_override` (StandardMaterial3D, couleur et réglages du JSON) sur le noeud de la pièce. Niveau 1 = pas d'override.
- Exemple d'Alex, le ressort plus raide : plus de dégâts, plus de portée, moins de recul vers le haut, mais cadence plus lente.
- À l'établi, jouer `assemblage` pour monter l'arme pièce par pièce, et afficher à côté de la pièce ses avantages en vert et ses désavantages en rouge.
- Aperçu : `../videos/pieces_par_niveau.jpg`.

## Règles de jeu demandées par Alex
1. **Pièces sur les ennemis** : silencieux, viseurs et poignées se ramassent et s'ajoutent à notre arme.
2. **Journées** : chaque jour qui passe fait monter le niveau personnel. Plus on avance, plus on construit et modifie d'armes.
3. **Peinture** : une canne de peinture + une branche de sapin servent de pochoir pour changer le look. Peintures et morceaux d'armes ramassés sont des bonus.
4. **Chargeurs** : à la recharge, le chargeur vide va dans la poche et reste en stock. Le soir, on remplit les vides pour la journée suivante.
5. **Recharge** : chargeur vide en poche, chargeur plein, arme vers le ciel, culasse claquée à droite, retour au combat.
6. **Cri de guerre** si on recharge pendant un combat, sans vulgarité : « Pour notre pays ! Pour nos frères ! »
7. Zombies : lunettes et circuits vert lime. Soldats ennemis : rouges.

Chiffres à confirmer avec Alex : nombre de chargeurs au départ, balles par chargeur, expérience par journée, effet de chaque accessoire.
