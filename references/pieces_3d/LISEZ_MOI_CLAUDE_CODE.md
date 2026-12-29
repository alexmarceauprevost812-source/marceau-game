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
| `arme_1940_mitraillette_bois.glb`, `..._metal.glb` | Arme seule, pièces séparées (au sol, sur un ennemi, à l'établi). Même chose + `assemblage` |
| `accessoires_armes.glb` | `silencieux`, `viseur_point_rouge`, `viseur_lunette`, `viseur_holo_2040`, `poignee_verticale`, `poignee_inclinee`. Animations `poser_<nom>` |
| `mains_magie_fps.glb` | Mêmes mains + `boule_feu`. Animations : `repos`, `sort_charge`, `sort_lance`, `sort_complet`. Origine = caméra |
| `camo_*_bois.png`, `camo_*_metal.png` | Camouflages sapin : remplacer `albedo_texture` du matériau `mitraillette_1940` |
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

## Règles de jeu demandées par Alex
1. **Pièces sur les ennemis** : silencieux, viseurs et poignées se ramassent et s'ajoutent à notre arme.
2. **Journées** : chaque jour qui passe fait monter le niveau personnel. Plus on avance, plus on construit et modifie d'armes.
3. **Peinture** : une canne de peinture + une branche de sapin servent de pochoir pour changer le look. Peintures et morceaux d'armes ramassés sont des bonus.
4. **Chargeurs** : à la recharge, le chargeur vide va dans la poche et reste en stock. Le soir, on remplit les vides pour la journée suivante.
5. **Recharge** : chargeur vide en poche, chargeur plein, arme vers le ciel, culasse claquée à droite, retour au combat.
6. **Cri de guerre** si on recharge pendant un combat, sans vulgarité : « Pour notre pays ! Pour nos frères ! »
7. Zombies : lunettes et circuits vert lime. Soldats ennemis : rouges.

Chiffres à confirmer avec Alex : nombre de chargeurs au départ, balles par chargeur, expérience par journée, effet de chaque accessoire.
