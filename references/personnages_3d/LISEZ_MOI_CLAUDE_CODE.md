# Personnages 3D (pour Claude Code)

Importés sans erreur dans Godot 4.8. Échelle en mètres, pieds à y = 0. Environ 14 000 triangles chacun.

| Fichier | Taille | Animations |
|---|---|---|
| `zombie_lunettes_vertes.glb` | 1,67 m | `marche`, `repos`, `attaque`, `mort` |
| `soldat_lunettes_rouges.glb` | 1,83 m | `repos`, `marche`, `course`, `vise`, `vise_et_tire`, `mort` |

## À savoir pour le branchement
- **Direction :** le personnage regarde vers **+Z**. Tourner le noeud de 180° si le code avance vers -Z.
- **Sur place :** les animations ne déplacent pas le personnage, c'est le code qui le fait bouger.
- **Boucles :** mettre `marche`, `course` et `repos` en boucle (loop_mode). `attaque`, `vise_et_tire` et `mort` se jouent une fois.
- **Lunettes et circuits lumineux :** ils sont dans la texture d'émission (vert lime pour le zombie, rouge pour le soldat). Activer le glow du WorldEnvironment pour qu'ils brillent.
- **Squelette :** 18 os, mêmes noms pour les deux : `hanches`, `colonne`, `poitrine`, `cou`, `tete`, puis `bras_`, `avant_bras_`, `main_`, `cuisse_`, `tibia_`, `pied_` avec `_d` (droite) et `_g` (gauche).
- **Dégâts à la tête :** mettre une zone de collision sur l'os `tete` avec un BoneAttachment3D.
- **Arme du soldat :** os `arme`. Son origine suit la main droite et son axe Y pointe vers la main gauche. Mettre un BoneAttachment3D sur `arme`, y placer l'arme (version sans `_fps`) avec la poignée à l'origine et le canon le long de Y. Décalage utilisé dans mon aperçu pour la mitraillette perforée : (0, -0.08, 0.092) dans le repère de l'os.
- **Attaque du zombie :** le coup porte vers 0,42 s.
- **Mort :** après `mort`, laisser le corps au sol puis le retirer. Le soldat peut lâcher son arme (détacher du BoneAttachment3D) : c'est là qu'on ramasse les pièces.

## Limites connues
- Fabriqués à partir d'une seule image de face : les côtés sont flous et le dos est inventé.
- Les mains sont des moufles, sans doigts séparés. Les visages ne bougent pas.
- Un seul modèle de zombie pour l'instant.
