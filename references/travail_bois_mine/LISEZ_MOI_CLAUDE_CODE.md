# Le travail du bois et de la mine

Les objets pour bûcher, piocher et bâtir. Les règles d'Alex sont dans `references/HISTOIRE_ET_BUT_DU_JEU.md` (1 arbre = 3 à 4 planches de 2x4 de 8 pieds, etc.).

| Fichier | Noeuds |
|---|---|
| `outils_travail.glb` | `hache`, `pioche`, `canne_peinture`, `marteau` (pour les villageois). Origine = la main droite ; le manche suit l'os `arme` du héros. |
| `sapins_abattage.glb` | les 4 sapins du décor, coupés de deux façons. Voir plus bas. |
| `bois_coupe.glb` | `billot_8_pieds`, `pile_billots`, `planche_2x4` (vraie taille : 38 × 89 mm, 2,44 m), `pile_2x4` (16 planches), `marque_peinture` |
| `roche_minerai.glb` | `grosse_roche` (avec ses veines de fer), `roche_videe` (ce qui reste), `minerai_fer_1` à `_3` |

## Abattre un sapin : au ras du sol, ou à 4 pieds
`sapins_abattage.glb` contient, pour chaque sapin du décor (`sapin_a` à `sapin_d`) :
- `sapin_X_bas_souche` + `sapin_X_bas_arbre` : coupé à **15 cm (6 pouces)**. Il reste un tronc au ras du sol.
- `sapin_X_haut_souche` + `sapin_X_haut_arbre` : coupé à **1,22 m (4 pieds)**. La souche qui reste debout est le futur **piquet de clôture**.

Marche à suivre :
1. Quand le joueur choisit un sapin, l'effacer du `MultiMesh` (transformation à zéro, comme dans mes tests) et poser à sa place la souche et l'arbre du même modèle, avec la même transformation.
2. Mettre la texture des sapins : la surface nommée `sapin` reçoit `Decor.vegetation()` (trois lignes dans `heros/test_heros_vues.gd`). La coupe du tronc a déjà sa couleur de bois.
3. Jouer `tomber` (1,73 s) : l'arbre bascule autour de la coupe, **vers -z** du noeud. Tourner le noeud pour choisir de quel côté il tombe (loin du héros). L'animation fait tomber tous les arbres du fichier en même temps : ne garder visible que celui qu'on veut.
4. Ensuite : cacher l'arbre, laisser la souche, poser des `billot_8_pieds`. Les villageois viennent les chercher.

`marque_peinture` est un anneau orange de rayon 1 : le grossir en x et z au rayon du tronc (0,25 à 0,35) et le poser à hauteur de poitrine.

## Vérifié, et pas vérifié
- Vérifié : import dans Godot 4.8 ; hache, pioche et canne accrochées à la main du héros ; `sapin_a` coupé haut et bas, avec la texture du décor ; `tomber` ; `grosse_roche`. Photos dans `heros/apercu_heros.jpg`.
- Pas vérifié : `sapin_b`, `c`, `d` et `bois_coupe.glb` n'ont pas été regardés dans le jeu (seulement importés). Le remplacement d'un sapin du `MultiMesh` par le modèle coupé n'a pas été essayé avec la bonne grosseur de chaque sapin.
