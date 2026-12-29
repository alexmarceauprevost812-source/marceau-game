# Objets 3D (pour Claude Code)

Importés sans erreur dans Godot 4.8. Échelle en mètres, posés au sol (y = 0). L'avant (le loquet) est vers +Z.

| Fichier | Sert à | Taille |
|---|---|---|
| `coffre.glb` | Coffre de pièces, peintures, chargeurs | 0,80 × 0,50 × 0,50 m |
| `caisse_ravitaillement.glb` | Santé, énergie, magie (blanche à croix rouge) | 0,80 × 0,50 × 0,42 m |
| `caisse_munitions.glb` | Munitions (verte à bande jaune) | 0,80 × 0,50 × 0,42 m |

## Animations (les mêmes pour les trois)
- `ouvrir` (1,42 s) : le loquet saute, le couvercle se décolle, lève et rebondit un peu, la lueur sort.
- `fermer` (0,75 s) : le couvercle retombe, le loquet se referme.
- Coffre déjà vidé au chargement d'une sauvegarde : `play("ouvrir")` puis `seek(1.42, true)` pour le montrer ouvert tout de suite.

## Noeuds
- `couvercle` (pivote sur la charnière arrière) avec `loquet` dedans, `base`, `ferrures_base`.
- `lueur` : plan lumineux à l'intérieur, invisible quand c'est fermé. Ajouter une OmniLight3D de la même couleur et activer le glow.
- `contenu` : point vide au milieu de l'intérieur. Y faire apparaître l'objet trouvé vers 0,8 s de `ouvrir`, puis le faire monter.

## Idées de branchement
- Jouer `ouvrir` quand le joueur appuie sur E, donner le contenu à la fin.
- Une caisse qui reste fermée parce qu'on n'en a pas besoin : jouer juste le début (0 à 0,3 s) puis `fermer`, comme un couvercle qui refuse.
