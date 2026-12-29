extends CharacterBody3D
# Ennemi. Deux sortes :
#   infecté (ranged = false) : marche vers sa cible et frappe au contact
#   soldat (ranged = true)  : s'arrête à distance et tire quand il voit sa cible
# Les deux camps ne sont pas alliés : ils se battent entre eux quand ils se croisent.

signal died
signal errand_done

# Modèles 3D animés (faits par l'autre Claude). Ils regardent vers +Z, pieds à y = 0.
const ZombieModel := preload("res://assets/personnages/zombie_lunettes_vertes.glb")
const SoldierModel := preload("res://assets/personnages/soldat_lunettes_rouges.glb")
const SoldierGun := preload("res://assets/armes/arme_1950_mitraillette_perforee.glb")
const AimModifier := preload("res://scripts/visee_modifier.gd")
const AIM_TURN := 1.06           # en visant, l'arme pointe 61° à côté du corps : on tourne le corps d'autant
const FEET := -0.9               # hauteur des pieds dans la capsule de collision
const HIT_DELAY := 0.42          # le coup du zombie porte à ce moment de son animation
const SHOT_START := 0.45         # moment du premier tir dans « vise_et_tire »
const SHOT_GAP := 0.25           # temps entre les trois tirs de la rafale
const RIVAL_RANGE := 20.0        # distance à laquelle il remarque un ennemi de l'autre camp
const CORPSE_TIME := 8.0         # le corps reste au sol, puis disparaît

var ranged: bool = false
var health: int = 110            # infecté ; monte chaque jour (main.gd)
var speed: float = 3.0
var target: Node3D
var fallback_target: Node3D   # cible de remplacement si la première disparaît
var rival: Node3D             # ennemi de l'autre camp (zombie contre soldat), s'il est plus proche que la cible
var look_in: float = randf() * 0.5
var killed_by_rival: bool = false
var attack_timer: float = 1.0
var flash: float = 0.0
var blind: bool = false         # vrai quand le bouclier du camp de survie cache le joueur
var sway: float = randf() * 6.0
# --- Intelligence : 0 = contourne les obstacles ; 1 = encercle et bouge en tirant ;
#     2 = zigzague, garde ses distances ; 3 = tire plus vite et plus juste. Monte avec les jours.
var smart: int = 0
var elite: bool = false          # soldat de renfort : plus solide, mieux équipé, tire mieux
var patrol: bool = false         # soldat en tournée : il marche sans chercher le joueur (patrouilles.gd)
var patrol_goal: Vector3
var calling: bool = false        # il parle à la radio, debout sur place
var on_errand: bool = false      # vrai quand il court déclencher l'alarme au lieu d'attaquer
var errand: Array[Vector3] = []  # devant la maison, au téléphone, puis on ressort
var flank: float = 1.0 if randf() < 0.5 else -1.0   # côté par lequel il préfère passer
var detour_angle: float = 0.0
var detour_hold: float = 0.0
var think: float = randf() * 0.15
var stuck_timer: float = 0.0
var stuck_from: Vector3 = Vector3.ZERO
var model: Node3D
var anim: AnimationPlayer
var skin: MeshInstance3D
var flash_mat: StandardMaterial3D
var gun: Node3D                  # l'arme du soldat, tenue par l'os « arme »
var gun_flash: Node3D
var aiming: bool = false         # soldat en position de tir
var aim: float = 0.0             # 0 = de face, 1 = de profil, canon vers la cible
var aim_head: SkeletonModifier3D
var hit_in: float = -1.0         # temps avant que le coup du zombie porte
var burst: int = 0               # tirs encore à montrer dans la rafale
var burst_in: float = 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)

	if ranged:
		health = 170 if elite else 80
	_build_model()
	if elite and ranged:
		_dress_elite()


func _build_model() -> void:
	model = (SoldierModel if ranged else ZombieModel).instantiate() as Node3D
	add_child(model)
	model.position.y = FEET
	model.rotation.y = PI        # le jeu avance vers -Z, le modèle regarde vers +Z
	if not ranged:
		# Tous les infectés n'ont pas la même taille
		model.scale = Vector3.ONE * randf_range(0.94, 1.08)
	anim = model.get_node("AnimationPlayer") as AnimationPlayer
	for loop_name in ["marche", "course", "repos"]:
		if anim.has_animation(loop_name):
			anim.get_animation(loop_name).loop_mode = Animation.LOOP_LINEAR
	skin = model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	flash_mat = StandardMaterial3D.new()
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mat.albedo_color = Color(1, 1, 1, 0.45)
	if ranged:
		# Armure noire : la texture est trop grise sur les côtés
		var armor := skin.mesh.surface_get_material(0) as StandardMaterial3D
		armor.albedo_color = Color(0.42, 0.42, 0.45)
		armor.metallic_specular = 0.25
		_give_gun()
	anim.play("repos")
	anim.seek(randf() * 2.0, true)   # pour qu'ils ne bougent pas tous ensemble


func _hold(bone: String) -> BoneAttachment3D:
	# Point d'accroche qui suit un os du personnage
	var holder := BoneAttachment3D.new()
	(skin.get_parent() as Skeleton3D).add_child(holder)
	holder.bone_name = bone
	return holder


func _give_gun() -> void:
	gun = SoldierGun.instantiate() as Node3D
	_hold("arme").add_child(gun)
	gun.rotation.x = PI * 0.5    # le canon suit l'axe Y de l'os
	gun.position = Vector3(0, -0.08, 0.092)
	var parts := gun.get_child(0)
	# Le fichier de l'arme commence démontée : on prend la fin du montage
	var build := gun.get_node("AnimationPlayer") as AnimationPlayer
	build.play("assemblage")
	build.seek(build.get_animation("assemblage").length, true)
	build.free()
	aim_head = AimModifier.new()
	skin.get_parent().add_child(aim_head)
	_make_aim_walk()
	for hidden in ["douille", "flash_tir"]:
		(parts.get_node(hidden) as Node3D).visible = false
	gun_flash = parts.get_node("flash_tir") as Node3D


func _make_aim_walk() -> void:
	# « marche_vise » : les jambes de la marche avec le haut du corps qui vise (fabriquée une seule fois)
	var library := anim.get_animation_library("")
	if library.has_animation("marche_vise"):
		return
	var walk := library.get_animation("marche").duplicate(true) as Animation
	var pose := library.get_animation("vise")
	for t in range(walk.get_track_count()):
		var path := walk.track_get_path(t)
		var bone := String(path.get_concatenated_subnames())
		if bone.begins_with("cuisse") or bone.begins_with("tibia") or bone.begins_with("pied") or bone == "hanches":
			continue
		var from := pose.find_track(path, walk.track_get_type(t))
		if from < 0:
			continue
		var value: Variant = pose.track_get_key_value(from, pose.track_get_key_count(from) - 1)
		while walk.track_get_key_count(t) > 0:
			walk.track_remove_key(t, 0)
		walk.track_insert_key(t, 0.0, value)
	library.add_animation("marche_vise", walk)


func _dress_elite() -> void:
	# Soldat d'élite : bandes dorées aux épaules, sac radio avec antenne, plus grand
	scale = Vector3.ONE * 1.08
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.75, 0.1)
	gold.emission_enabled = true
	gold.emission = gold.albedo_color
	gold.emission_energy_multiplier = 2.5
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.05, 0.055)
	var skeleton := skin.get_parent() as Skeleton3D
	var chest := Node3D.new()
	_hold("poitrine").add_child(chest)
	# Positions données dans le repère du personnage debout
	chest.transform = skeleton.get_bone_global_rest(skeleton.find_bone("poitrine")).affine_inverse()
	for sx in [-0.2, 0.2]:
		var x: float = sx
		_part(chest, Vector3(x, 1.47, 0), Vector3(0.13, 0.035, 0.19), gold)
	_part(chest, Vector3(0, 1.26, -0.2), Vector3(0.32, 0.4, 0.14), dark)
	_part(chest, Vector3(0, 1.38, -0.275), Vector3(0.24, 0.03, 0.012), gold)
	_part(chest, Vector3(-0.12, 1.7, -0.22), Vector3(0.013, 0.6, 0.013), dark)
	_part(chest, Vector3(-0.12, 2.0, -0.22), Vector3(0.035, 0.035, 0.035), gold)


func _part(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)


func _process(delta: float) -> void:
	# Choisit l'animation d'après ce que fait l'ennemi
	var pace := Vector2(velocity.x, velocity.z).length()
	var now := anim.current_animation
	if burst > 0:
		burst_in -= delta
		if burst_in <= 0.0:
			burst -= 1
			burst_in = SHOT_GAP
			_shot_effect()
	if ranged:
		aim = move_toward(aim, 1.0 if aiming else 0.0, delta * 5.0)
		model.rotation.y = PI - AIM_TURN * aim
		aim_head.set("turn", AIM_TURN * aim)
		if aiming and pace > 0.25:
			_play("marche_vise", clampf(pace / 1.24, 0.7, 1.8))
		elif pace > 2.2:
			_play("course", clampf(pace / 2.76, 0.8, 1.7))
		elif pace > 0.25:
			_play("marche", clampf(pace / 1.24, 0.7, 1.8))
		elif now == "vise_et_tire" and burst > 0:
			pass
		elif aiming:
			_play("vise", 1.0)
		else:
			_play("repos", 1.0)
	elif now == "attaque" and (hit_in > 0.0 or pace < 0.25):
		pass   # il finit son coup
	elif pace > 0.25:
		_play("marche", clampf(pace / 0.68, 0.8, 2.6))
	else:
		_play("repos", 1.0)


func _play(what: String, rate: float) -> void:
	anim.speed_scale = rate
	if anim.assigned_animation != what:
		anim.play(what, 0.18)


func _foe() -> Node3D:
	# Contre qui il se bat en ce moment
	if is_instance_valid(rival) and int(rival.get("health")) > 0:
		return rival
	return target if is_instance_valid(target) else null


func _look_for_rival() -> void:
	# Il s'en prend au plus proche : sa cible, ou un ennemi de l'autre camp
	var limit := RIVAL_RANGE
	if is_instance_valid(target):
		limit = minf(limit, global_position.distance_to(target.global_position))
	var best: Node3D = null
	for e in get_tree().get_nodes_in_group("enemies"):
		var other := e as Node3D
		if bool(other.get("ranged")) == ranged or int(other.get("health")) <= 0:
			continue
		var d := global_position.distance_to(other.global_position)
		if other == rival:
			d -= 3.0   # il ne change pas d'adversaire à tout bout de champ
		if d < limit:
			limit = d
			best = other
	rival = best


func _sees(node: Node3D) -> bool:
	var from := global_position + Vector3(0, 0.6, 0)
	var query := PhysicsRayQueryParameters3D.create(from, node.global_position + Vector3(0, 0.3, 0))
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit["collider"] == node


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	if flash > 0.0:
		flash = maxf(0.0, flash - delta)
		skin.material_overlay = flash_mat if flash > 0.0 else null

	aiming = false
	if hit_in > 0.0:
		hit_in -= delta
		if hit_in <= 0.0:
			_land_hit()

	if patrol and not (is_instance_valid(rival) and int(rival.get("health")) > 0):
		_walk_patrol(delta)
		return
	if calling:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if blind:
		# Le bouclier rend le joueur et son équipe invisibles : l'ennemi reste sur place
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if not is_instance_valid(target):
		target = fallback_target

	look_in -= delta
	if look_in <= 0.0:
		look_in = 0.5
		_look_for_rival()

	if on_errand:
		# Le guetteur court vers l'alarme du village sans s'occuper du joueur
		var to_alarm := errand[0] - global_position
		to_alarm.y = 0.0
		if to_alarm.length() < 0.35:
			errand.remove_at(0)
			if errand.size() == 1:
				errand_done.emit()      # il est au téléphone ; il ressort ensuite de la maison
			on_errand = not errand.is_empty()
		else:
			var run := to_alarm.normalized()
			rotation.y = atan2(-run.x, -run.z)
			# Dehors il contourne les obstacles ; par la porte, il va tout droit
			var path := _steer(run, delta) if errand.size() == 3 else run
			velocity.x = path.x * speed
			velocity.z = path.z * speed
			move_and_slide()
			return

	if not ranged:
		sway += delta * 5.0   # sert aux zigzags des infectés malins

	var foe := _foe()
	if foe != null:
		var to := foe.global_position - global_position
		to.y = 0.0
		var dist := to.length()
		var dir := to / maxf(dist, 0.01)
		rotation.y = atan2(-dir.x, -dir.z)
		var in_position: bool = dist <= 1.6
		if ranged:
			in_position = dist <= 16.0 and _sees(foe)
			aiming = in_position
		if in_position:
			velocity.x = 0.0
			velocity.z = 0.0
			if ranged and smart >= 1:
				# Le soldat malin ne reste pas planté là : il se déplace de côté en tirant,
				# et recule si on arrive trop près de lui
				var side := Vector3(-dir.z, 0, dir.x) * sin(sway) * speed * 0.45
				sway += delta * 1.6
				if smart >= 2 and dist < 7.0:
					side -= dir * speed * 0.6
				if not _blocked(side.normalized()):
					velocity.x = side.x
					velocity.z = side.z
			attack_timer -= delta
			if attack_timer <= 0.0:
				_attack()
		else:
			var go := _steer(_approach(dir, dist), delta)
			velocity.x = go.x * speed
			velocity.z = go.z * speed
	move_and_slide()


func _walk_patrol(delta: float) -> void:
	look_in -= delta
	if look_in <= 0.0:
		look_in = 0.5
		_look_for_rival()
	var to := patrol_goal - global_position
	to.y = 0.0
	var gap := to.length()
	velocity.x = 0.0
	velocity.z = 0.0
	if gap > 0.5:
		var go := _steer(to / gap, delta) * (1.5 if gap < 3.0 else 2.1)      # il presse le pas s'il est en retard
		velocity.x = go.x
		velocity.z = go.z
		rotation.y = lerp_angle(rotation.y, atan2(-go.x, -go.z), minf(1.0, delta * 6.0))
	move_and_slide()


func _approach(dir: Vector3, dist: float) -> Vector3:
	# Chemin voulu vers la cible. Les malins n'arrivent pas tout droit :
	# ils encerclent (chacun son côté) et les infectés zigzaguent pour éviter les balles.
	var angle := 0.0
	if smart >= 1 and dist > 6.0:
		angle += flank * 0.45
	if smart >= 2 and not ranged and dist > 4.0 and dist < 25.0:
		angle += sin(sway * 0.5) * 0.45
	return dir.rotated(Vector3.UP, angle)


func _blocked(dir: Vector3) -> bool:
	# Y a-t-il un mur, une maison ou un arbre juste devant, dans cette direction ?
	if dir.length() < 0.1:
		return false
	var side := Vector3(-dir.z, 0, dir.x) * 0.35
	var space := get_world_3d().direct_space_state
	for offset in [side, -side]:
		var from := global_position + (offset as Vector3) + Vector3(0, -0.3, 0)
		var query := PhysicsRayQueryParameters3D.create(from, from + dir * 2.4)
		query.exclude = [get_rid()]
		var hit := space.intersect_ray(query)
		if not hit.is_empty() and hit["collider"] is StaticBody3D:
			return true
	return false


func _steer(dir: Vector3, delta: float) -> Vector3:
	# Contourne les obstacles : si la voie est bouchée, il essaie des angles de plus en plus
	# grands, d'abord de son côté préféré, et garde ce détour un moment.
	stuck_timer += delta
	if stuck_timer >= 1.0:
		# Coincé (presque pas bougé en une seconde) : il repart franchement de l'autre côté
		if global_position.distance_to(stuck_from) < 0.4:
			flank = -flank
			detour_angle = flank * 1.7
			detour_hold = 1.1
		stuck_timer = 0.0
		stuck_from = global_position
	detour_hold -= delta
	think -= delta
	if think <= 0.0 and detour_hold <= 0.0:
		think = 0.12
		if not _blocked(dir) and (detour_angle == 0.0 or not _blocked(dir.rotated(Vector3.UP, signf(detour_angle) * 0.5))):
			# La voie est libre vers la cible (et le coin de l'obstacle est dépassé)
			detour_angle = 0.0
		else:
			# Il longe l'obstacle du même côté tant qu'il le peut
			var found := false
			for sgn in [flank, -flank]:
				for a in [0.6, 1.1, 1.6, 2.1]:
					var angle: float = float(sgn) * float(a)
					if not _blocked(dir.rotated(Vector3.UP, angle)):
						detour_angle = angle
						flank = float(sgn)
						found = true
						break
				if found:
					break
			if not found:
				detour_angle = flank * 2.6
			detour_hold = 0.35
	return dir.rotated(Vector3.UP, detour_angle)


func _hurt(foe: Node3D, amount: int) -> void:
	if foe == rival:
		foe.call("take_damage", amount * 2, Vector3.ZERO, true)   # entre eux, le combat va plus vite
	else:
		foe.call("take_damage", amount)


func _attack() -> void:
	var foe := _foe()
	if foe == null:
		return
	if ranged:
		attack_timer = 1.4 if smart < 3 else 1.0
		# Une rafale de trois balles à l'écran, mais un seul coup compté
		anim.speed_scale = 1.0
		anim.play("vise_et_tire", 0.1)
		anim.seek(SHOT_START, true)
		burst = 2
		burst_in = SHOT_GAP
		_shot_effect()
		# Le soldat rate parfois
		if randf() < 0.6 + smart * 0.07 + (0.1 if elite else 0.0):
			_hurt(foe, 12 if elite else 8)
	else:
		# Le zombie lève le bras puis frappe : le coup porte un peu plus tard
		attack_timer = 1.0
		hit_in = HIT_DELAY
		anim.stop(true)
		anim.speed_scale = 1.0
		anim.play("attaque", 0.1)


func _land_hit() -> void:
	# On peut éviter le coup en reculant pendant qu'il lève le bras
	var foe := _foe()
	if blind or foe == null:
		return
	var to := foe.global_position - global_position
	to.y = 0.0
	if to.length() <= 2.1:
		_hurt(foe, 10)


func _shot_effect() -> void:
	# Flamme au bout du canon et trait de balle
	var foe := _foe()
	if foe == null:
		return
	gun_flash.visible = true
	get_tree().create_timer(0.05).timeout.connect(gun_flash.set_visible.bind(false))
	_tracer(gun_flash.global_position, foe.global_position + Vector3(randf_range(-0.2, 0.2), 0.3, 0))


func _leave_corpse() -> void:
	# Le corps tombe, reste un moment au sol, s'enfonce et disparaît
	skin.material_overlay = null
	if gun_flash != null:
		gun_flash.visible = false
	model.reparent(get_parent())
	anim.speed_scale = 1.0
	anim.play("mort", 0.1)
	var tw := model.create_tween()
	tw.tween_interval(CORPSE_TIME)
	tw.tween_property(model, "position:y", model.position.y - 0.6, 1.5)
	tw.tween_callback(model.queue_free)


func _tracer(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.5:
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.35, 0.2)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bm := BoxMesh.new()
	bm.size = Vector3(0.02, 0.02, length)
	bm.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(mi)
	mi.look_at_from_position((from + to) * 0.5, to, Vector3.UP)
	get_tree().create_timer(0.08).timeout.connect(mi.queue_free)


func take_damage(amount: int, hit_pos: Vector3 = Vector3.ZERO, from_rival: bool = false) -> void:
	if health <= 0:
		return
	# Un tir dans la tête fait le double de dégâts
	if hit_pos != Vector3.ZERO and hit_pos.y - global_position.y > (0.62 if ranged else 0.5) * scale.y:
		amount *= 2
	health -= amount
	flash = 0.12
	if not from_rival:
		patrol = false      # touché : toute la patrouille est alertée
	if health <= 0:
		killed_by_rival = from_rival
		_leave_corpse()
		died.emit()
		queue_free()
