extends CharacterBody3D
# Ennemi. Deux sortes :
#   infecté (ranged = false) : marche vers sa cible et frappe au contact
#   soldat (ranged = true)  : s'arrête à distance et tire quand il voit sa cible

signal died
signal errand_done

var ranged: bool = false
var health: int = 60
var speed: float = 3.0
var target: Node3D
var fallback_target: Node3D   # cible de remplacement si la première disparaît
var attack_timer: float = 1.0
var flash: float = 0.0
var arms_forward: bool = false
var blind: bool = false         # vrai quand le bouclier du camp de survie cache le joueur
var custom_body: bool = false   # vrai quand le corps est construit en entier ailleurs
var sway: float = randf() * 6.0
# --- Intelligence : 0 = contourne les obstacles ; 1 = encercle et bouge en tirant ;
#     2 = zigzague, garde ses distances ; 3 = tire plus vite et plus juste. Monte avec les jours.
var smart: int = 0
var elite: bool = false          # soldat de renfort : plus solide, mieux équipé, tire mieux
var on_errand: bool = false      # vrai quand il court déclencher l'alarme au lieu d'attaquer
var errand: Vector3 = Vector3.ZERO
var flank: float = 1.0 if randf() < 0.5 else -1.0   # côté par lequel il préfère passer
var detour_angle: float = 0.0
var detour_hold: float = 0.0
var think: float = randf() * 0.15
var stuck_timer: float = 0.0
var stuck_from: Vector3 = Vector3.ZERO
var body_mat: StandardMaterial3D
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)

	body_mat = StandardMaterial3D.new()
	body_mat.emission_enabled = true
	body_mat.emission = Color(1, 1, 1)
	body_mat.emission_energy_multiplier = 0.0

	var second := StandardMaterial3D.new()
	second.roughness = 0.7

	if ranged:
		# Soldat hostile, d'après l'image de référence : armure noire intégrale,
		# casque rond fermé, visière et circuits ROUGES, épaulières, ceinture à poches.
		health = 80
		custom_body = true
		body_mat.albedo_color = Color(0.075, 0.075, 0.085)   # plaques d'armure
		body_mat.roughness = 0.5
		body_mat.metallic = 0.35
		second.albedo_color = Color(0.035, 0.035, 0.04)      # combinaison en tissu
		second.roughness = 0.95
		var red := _glow(Color(1.0, 0.08, 0.05), 3.5)

		# Jambes : bottes, tibias, genouillères, cuisses
		for sx in [-0.13, 0.13]:
			_part(Vector3(sx, -0.83, -0.04), Vector3(0.15, 0.13, 0.3), body_mat)
			_cap(Vector3(sx, -0.6, 0), 0.075, 0.42, body_mat)
			_part(Vector3(sx, -0.4, -0.07), Vector3(0.15, 0.14, 0.07), body_mat)
			_cap(Vector3(sx, -0.19, 0), 0.092, 0.44, second)
			_part(Vector3(sx * 1.45, -0.18, 0), Vector3(0.05, 0.24, 0.17), body_mat)  # plaque de cuisse
		_part(Vector3(0.13, -0.32, -0.085), Vector3(0.1, 0.012, 0.01), red)          # bandes rouges au genou
		_part(Vector3(0.13, -0.3, -0.085), Vector3(0.1, 0.012, 0.01), red)
		_part(Vector3(-0.23, -0.2, -0.02), Vector3(0.06, 0.2, 0.12), body_mat)       # étui à la cuisse

		# Bassin, ceinture, poches, boucle
		_part(Vector3(0, 0.02, 0), Vector3(0.34, 0.16, 0.22), second)
		_part(Vector3(0, 0.11, 0), Vector3(0.4, 0.07, 0.27), body_mat)
		for px in [-0.17, -0.08, 0.08, 0.17]:
			_part(Vector3(px, 0.1, -0.15), Vector3(0.07, 0.09, 0.05), body_mat)
		_part(Vector3(0, 0.11, -0.145), Vector3(0.06, 0.05, 0.03), second)
		_part(Vector3(-0.17, 0.12, -0.178), Vector3(0.012, 0.03, 0.005), red)

		# Torse : combinaison, plastron en deux plaques, bretelles
		_part(Vector3(0, 0.27, 0), Vector3(0.34, 0.3, 0.2), second)
		_part(Vector3(0, 0.47, -0.01), Vector3(0.44, 0.26, 0.28), body_mat)
		_part(Vector3(0, 0.31, -0.02), Vector3(0.34, 0.12, 0.25), body_mat)
		_part(Vector3(0, 0.45, 0.13), Vector3(0.38, 0.3, 0.06), body_mat)             # plaque dorsale
		for sx in [-0.12, 0.12]:
			_part(Vector3(sx, 0.61, -0.02), Vector3(0.07, 0.05, 0.27), body_mat)
			_part(Vector3(sx, 0.6, -0.158), Vector3(0.035, 0.012, 0.006), red)

		# Bras : épaulières rondes, haut du bras, brassards, gants
		for sx in [-0.31, 0.31]:
			_ball(Vector3(sx * 0.9, 0.57, 0), 0.105, body_mat, Vector3(1.05, 0.7, 1.25))
			_part(Vector3(sx * 0.97, 0.5, 0), Vector3(0.1, 0.1, 0.2), body_mat)
			_cap(Vector3(sx, 0.36, 0), 0.062, 0.32, second)
		_cap(Vector3(-0.32, 0.12, 0), 0.07, 0.3, body_mat)                            # bras gauche le long du corps
		_ball(Vector3(-0.32, -0.07, 0), 0.062, second)
		_cap(Vector3(0.31, 0.2, -0.14), 0.07, 0.3, body_mat, Vector3(-1.15, 0, 0))    # bras droit plié, tient le fusil
		_ball(Vector3(0.31, 0.14, -0.3), 0.062, second)

		# Fusil
		_part(Vector3(0.31, 0.15, -0.5), Vector3(0.05, 0.08, 0.62), second)
		_part(Vector3(0.31, 0.07, -0.42), Vector3(0.035, 0.12, 0.05), second)
		_part(Vector3(0.31, 0.2, -0.45), Vector3(0.03, 0.03, 0.12), body_mat)

		# Cou et circuits rouges
		_cap(Vector3(0, 0.66, 0), 0.062, 0.16, second)
		_part(Vector3(-0.022, 0.66, -0.063), Vector3(0.01, 0.1, 0.006), red)
		_part(Vector3(0.012, 0.635, -0.063), Vector3(0.01, 0.06, 0.006), red)
		_part(Vector3(-0.005, 0.69, -0.063), Vector3(0.03, 0.01, 0.006), red)

		# Tête : masque, casque rond, visière rouge, protège-mâchoire, écouteurs
		_ball(Vector3(0, 0.8, 0), 0.125, second)
		_ball(Vector3(0, 0.84, 0.015), 0.152, body_mat, Vector3(1.0, 0.86, 1.08))
		_part(Vector3(0, 0.815, -0.118), Vector3(0.2, 0.062, 0.05), red)
		_part(Vector3(0, 0.852, -0.125), Vector3(0.23, 0.02, 0.06), body_mat)         # bord du casque
		_part(Vector3(0, 0.745, -0.105), Vector3(0.13, 0.08, 0.07), body_mat)
		_part(Vector3(0, 0.72, -0.12), Vector3(0.07, 0.04, 0.06), second)
		for sx in [-0.145, 0.145]:
			_ball(Vector3(sx, 0.81, 0.01), 0.055, body_mat, Vector3(0.5, 1.0, 1.0))
	else:
		# Infecté du virus Time-Off, d'après l'image de référence : peau verte, cheveux longs,
		# lunettes et circuits VERT LIME, veste en jean ouverte, jean déchiré, bottes brunes.
		custom_body = true
		arms_forward = true
		body_mat.albedo_color = Color(0.2, 0.23, 0.28).lerp(Color(0.27, 0.25, 0.22), randf() * 0.6)  # veste
		body_mat.roughness = 1.0
		second.albedo_color = Color(0.5, 0.62, 0.46)        # peau
		second.roughness = 0.8
		var jeans := _flat(Color(0.2, 0.2, 0.22))
		var top := _flat(Color(0.5, 0.48, 0.45))
		var boots := _flat(Color(0.3, 0.2, 0.12))
		var hair := _flat(Color(0.05, 0.04, 0.04))
		var cloth := _flat(Color(0.8, 0.76, 0.68))
		var white := _flat(Color(0.88, 0.88, 0.88))
		var lime := _glow(Color(0.35, 1.0, 0.1), 3.5)

		# Jambes : bottes, jean, déchirures qui laissent voir la peau et un bandage
		for sx in [-0.11, 0.11]:
			_part(Vector3(sx, -0.82, -0.04), Vector3(0.13, 0.16, 0.28), boots)
			_part(Vector3(sx, -0.7, 0), Vector3(0.14, 0.1, 0.16), boots)
			_cap(Vector3(sx, -0.56, 0), 0.066, 0.42, jeans)
			_cap(Vector3(sx, -0.19, 0), 0.084, 0.46, jeans)
		_part(Vector3(-0.11, -0.37, -0.066), Vector3(0.09, 0.08, 0.012), cloth)     # genou bandé
		_part(Vector3(-0.11, -0.345, -0.07), Vector3(0.1, 0.012, 0.012), second)
		_part(Vector3(0.11, -0.16, -0.082), Vector3(0.08, 0.07, 0.012), second)     # trou à la cuisse
		_part(Vector3(0.11, -0.42, -0.066), Vector3(0.07, 0.05, 0.012), second)

		# Bassin, ventre nu, débardeur
		_part(Vector3(0, 0.04, 0), Vector3(0.29, 0.15, 0.2), jeans)
		_part(Vector3(0, 0.115, -0.005), Vector3(0.3, 0.025, 0.21), boots)           # ceinture
		_cap(Vector3(0, 0.2, 0), 0.11, 0.26, second)
		_part(Vector3(0, 0.39, 0), Vector3(0.25, 0.22, 0.18), top)

		# Veste en jean ouverte : deux pans devant, dos, col, épaules
		for sx in [-0.14, 0.14]:
			_part(Vector3(sx, 0.34, -0.01), Vector3(0.1, 0.42, 0.24), body_mat)
			_part(Vector3(sx * 0.8, 0.57, -0.09), Vector3(0.09, 0.05, 0.07), body_mat)   # col
			_ball(Vector3(sx * 1.7, 0.52, 0), 0.085, body_mat)
		_part(Vector3(0, 0.35, 0.1), Vector3(0.36, 0.44, 0.06), body_mat)
		_part(Vector3(-0.14, 0.42, -0.132), Vector3(0.05, 0.04, 0.008), cloth)       # accroc sur la veste

		# Bras tendus vers l'avant : manches, mains vertes, circuits sur une main
		for sx in [-0.25, 0.25]:
			var drop := 0.0 if sx < 0.0 else 0.05
			_cap(Vector3(sx, 0.47 + drop, -0.15), 0.057, 0.32, body_mat, Vector3(-1.35, 0, 0))
			_cap(Vector3(sx, 0.42 + drop, -0.42), 0.05, 0.3, body_mat, Vector3(-1.45, 0, 0))
			_ball(Vector3(sx, 0.4 + drop, -0.6), 0.05, second, Vector3(0.9, 0.6, 1.3))
			for f in range(3):
				_part(Vector3(sx - 0.03 + f * 0.03, 0.385 + drop, -0.68), Vector3(0.018, 0.018, 0.07), second, Vector3(0.35, 0, 0))
		_part(Vector3(-0.25, 0.432, -0.6), Vector3(0.008, 0.006, 0.07), lime)
		_part(Vector3(-0.235, 0.432, -0.59), Vector3(0.008, 0.006, 0.05), lime)

		# Cou et circuits
		_cap(Vector3(0, 0.62, 0), 0.045, 0.14, second)
		_part(Vector3(-0.012, 0.62, -0.046), Vector3(0.008, 0.08, 0.005), lime)
		_part(Vector3(0.012, 0.6, -0.046), Vector3(0.008, 0.05, 0.005), lime)

		# Tête, cheveux longs, lunettes lumineuses, circuits sur la joue, bouche
		_ball(Vector3(0, 0.76, 0), 0.112, second, Vector3(0.94, 1.12, 1.0))
		_ball(Vector3(0, 0.795, 0.022), 0.122, hair, Vector3(1.0, 1.0, 1.02))
		_part(Vector3(0, 0.58, 0.095), Vector3(0.22, 0.4, 0.06), hair)
		for sx in [-0.112, 0.112]:
			_part(Vector3(sx, 0.63, 0.01), Vector3(0.04, 0.34, 0.1), hair)
		_part(Vector3(0, 0.78, -0.092), Vector3(0.225, 0.068, 0.04), white)
		_part(Vector3(0, 0.78, -0.113), Vector3(0.195, 0.046, 0.012), lime)
		_part(Vector3(0, 0.78, 0), Vector3(0.235, 0.03, 0.2), white)                 # sangle
		_part(Vector3(-0.055, 0.71, -0.098), Vector3(0.008, 0.07, 0.005), lime)
		_part(Vector3(-0.035, 0.7, -0.1), Vector3(0.008, 0.045, 0.005), lime)
		_part(Vector3(0.01, 0.675, -0.103), Vector3(0.05, 0.012, 0.005), _dark())

	if custom_body:
		return
	_part(Vector3(0, 0.1, 0), Vector3(0.6, 0.8, 0.35), body_mat)       # torse
	_part(Vector3(-0.16, -0.5, 0), Vector3(0.2, 0.8, 0.25), body_mat)  # jambes
	_part(Vector3(0.16, -0.5, 0), Vector3(0.2, 0.8, 0.25), body_mat)
	if not arms_forward:
		_part(Vector3(-0.4, 0.1, 0), Vector3(0.15, 0.75, 0.2), second)     # bras le long du corps
		_part(Vector3(0.4, 0.1, 0), Vector3(0.15, 0.75, 0.2), second)

	if elite and ranged:
		_ready_elite()


func _ready_elite() -> void:
	# Soldat d'élite : bandes dorées aux épaules, sac radio avec antenne, plus grand
	health = 170
	scale = Vector3.ONE * 1.08
	var gold := _glow(Color(1.0, 0.75, 0.1), 2.5)
	for sx in [-0.3, 0.3]:
		var x: float = sx
		_part(Vector3(x, 0.52, 0), Vector3(0.2, 0.05, 0.26), gold)
	_part(Vector3(0, 0.25, 0.26), Vector3(0.36, 0.44, 0.16), _dark())
	_part(Vector3(0.13, 0.75, 0.3), Vector3(0.015, 0.7, 0.015), _dark())
	_part(Vector3(0.13, 1.1, 0.3), Vector3(0.04, 0.04, 0.04), gold)
	_part(Vector3(0, 0.3, -0.24), Vector3(0.3, 0.06, 0.03), gold)


func _ball(pos: Vector3, radius: float, mat: Material, stretch: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 20
	sm.rings = 10
	sm.material = mat
	mi.mesh = sm
	mi.position = pos
	mi.scale = stretch
	add_child(mi)


func _cap(pos: Vector3, radius: float, height: float, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = height
	cm.radial_segments = 16
	cm.material = mat
	mi.mesh = cm
	mi.position = pos
	mi.rotation = rot
	add_child(mi)


func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


func _dark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.08, 0.02, 0.02)
	return m


func _part(pos: Vector3, size: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	mi.rotation = rot
	add_child(mi)


func _flat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	return m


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
		body_mat.emission_energy_multiplier = flash * 12.0

	if blind:
		# Le bouclier rend le joueur et son équipe invisibles : l'ennemi reste sur place
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return

	if not is_instance_valid(target):
		target = fallback_target

	if on_errand:
		# Le guetteur court vers l'alarme du village sans s'occuper du joueur
		var to_alarm := errand - global_position
		to_alarm.y = 0.0
		if to_alarm.length() < 1.9:
			on_errand = false
			errand_done.emit()
		else:
			var run := to_alarm.normalized()
			rotation.y = atan2(-run.x, -run.z)
			var path := _steer(run, delta)
			velocity.x = path.x * speed
			velocity.z = path.z * speed
			move_and_slide()
			return

	# Les infectés titubent en marchant
	if not ranged:
		sway += delta * 5.0
		rotation.z = sin(sway) * 0.09

	if is_instance_valid(target):
		var to := target.global_position - global_position
		to.y = 0.0
		var dist := to.length()
		var dir := to / maxf(dist, 0.01)
		rotation.y = atan2(-dir.x, -dir.z)
		var in_position: bool = dist <= 1.6
		if ranged:
			in_position = dist <= 16.0 and _sees(target)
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


func _attack() -> void:
	if ranged:
		attack_timer = 1.4 if smart < 3 else 1.0
		_tracer(global_position + Vector3(0, 0.5, 0), target.global_position + Vector3(0, 0.3, 0))
		# Le soldat rate parfois
		if randf() < 0.6 + smart * 0.07 + (0.1 if elite else 0.0):
			target.call("take_damage", 12 if elite else 8)
	else:
		attack_timer = 1.0
		target.call("take_damage", 10)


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


func take_damage(amount: int, hit_pos: Vector3 = Vector3.ZERO) -> void:
	if health <= 0:
		return
	# Un tir dans la tête fait le double de dégâts
	if hit_pos != Vector3.ZERO and hit_pos.y - global_position.y > 0.55:
		amount *= 2
	health -= amount
	flash = 0.12
	if health <= 0:
		died.emit()
		queue_free()
