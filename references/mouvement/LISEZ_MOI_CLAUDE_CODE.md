# Course et sprint en vue du joueur

Alex veut une animation de course et une animation de sprint. Un seul petit fichier fait le travail pour **toutes** les armes (les miennes en `.glb` comme les tiennes en boîtes), sans toucher aux fichiers d'armes.

## Le fichier
`mouvement_fps.glb` (9 Ko) → à copier dans `assets/armes/`.

Il contient un seul noeud vide, `mouvement`, et un `AnimationPlayer`. Tout ce qu'on accroche sous `mouvement` bouge avec lui. L'idée : le glisser **entre la caméra et `holder`**.

| Animation | Durée d'une boucle | Quand |
|---|---|---|
| `repos` | 3,6 s | immobile : petite respiration |
| `course` | 0,70 s | déplacement normal (`WALK_SPEED` 5,5) |
| `course_visee` | 0,70 s | déplacement en visant : même mouvement, à 30 % |
| `sprint` | 0,567 s | sprint (`SPRINT_SPEED` 8,5), mitraillette et armes longues : arme baissée, canon vers la gauche |
| `sprint_poing` | 0,567 s | sprint avec pistolet ou revolver : arme ramenée vers soi, canon vers le haut |

- Elles sont déjà **en boucle** à l'import (vérifié dans Godot 4.8 : `loop_mode = 1`, noms sans suffixe).
- Une boucle = 2 pas. Un pied touche le sol au quart et aux trois quarts de la boucle (pour un son de pas).
- Elles ne touchent qu'au noeud `mouvement`. `tir`, `recharge_*`, la visée et ton recul continuent de jouer en même temps, sur l'arme, sans conflit.
- Au repos de l'animation, `mouvement` est à zéro : rien ne se déplace dans ta mise en place actuelle.

## Branchement (ce que mon essai fait, dans `test_mouvement_vues.gd`)
```gdscript
# _ready(), après la création de holder
var scene := (load("res://assets/armes/mouvement_fps.glb") as PackedScene).instantiate()
camera.add_child(scene)
move_anim = scene.get_node("AnimationPlayer") as AnimationPlayer
holder.reparent(scene.get_node("mouvement"), false)
move_anim.play("repos")

# à chaque image, là où tu connais input, sprinting et scoped
var clip := "repos"
if input != Vector2.ZERO and is_on_floor():
	if sprinting:
		clip = "sprint_poing" if weapons[current]["hold"] == HANDGUN_HOLD else "sprint"
	else:
		clip = "course_visee" if hold_aim else "course"
if move_anim.current_animation != clip:
	move_anim.play(clip, 0.25)      # 0,25 s de fondu : pas de saut entre deux mouvements
```

## À décider de ton côté
- **Tirer en sprintant.** L'arme est baissée et tournée : une balle partirait de travers à l'écran. Le plus simple : au tir ou à la recharge, repasser à `course` avec un fondu court (0,12 s), ou couper le sprint le temps du tir.
- **Ton balancement actuel** (`cos(bob_time * 1.2) * 0.004…` dans `_animate_weapon`) fait double emploi avec `course` : à enlever, ou à garder si tu préfères le tien.
- **Dans la lunette**, `holder` est caché : rien à faire.
- **Vitesse** : si une arme lourde ralentit le joueur, `move_anim.speed_scale = vitesse / 5.5` (ou `/ 8.5` en sprint) garde les pas en accord avec le sol.
- La pose du plateau d'armure et les mains de magie ne sont pas sous `holder` : elles ne bougent pas avec ça. À voir si tu veux les accrocher aussi sous `mouvement`.

## Vérifié, et pas vérifié
- Vérifié sur une copie de `mon-fps` (e7f25ec, du 29 déc.), en rendu logiciel : armes 0, 2, 4, 5, 6 et 7 photographiées au repos, en course et en sprint ; le bras droit ne se coupe pas à l'écran ; film d'essai avec les fondus dans `references/videos/course_sprint_essai.mp4`.
- Pas vérifié : sur la RTX 5060, manette en main. L'ampleur du mouvement se juge en jouant. Tout se règle dans `mouvement.py` (les 4 lignes `def course`, `def sprint`…), puis `python3 mouvement.py`.
- Pas fait : course des zombies (ils n'ont que `marche`), sprint des soldats (ils ont `course`).
