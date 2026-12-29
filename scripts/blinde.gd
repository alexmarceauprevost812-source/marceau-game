extends AnimatableBody3D
# Le blindé des renforts : il roule jusqu'au village, ouvre ses portes arrière et sa tourelle
# protège les soldats qui descendent. Sa coque arrête presque les balles ; le moteur, derrière
# les grilles rouges, est son point faible. L'avant regarde vers -Z.

const Sfx := preload("res://scripts/sfx.gd")

signal arrived
signal destroyed

const SPEED := 10.0
const RANGE := 45.0          # portée de la tourelle
const TURN := 0.9            # vitesse de la tourelle, en radians par seconde
const HIT := 7               # dégâts d'une rafale
const HEALTH := 420.0

var player: Node3D
var stop: Vector3
var health: float = HEALTH
var blind: bool = false      # le bouclier du soir cache le joueur
var parked: bool = false
var speed: float = 0.0
var age: float = 0.0
var reload: float = 2.5
var turret: Node3D
var muzzle: Node3D
var wheels: Array[Node3D] = []
var doors: Array[Node3D] = []
var lights: Array[MeshInstance3D] = []
var hull_mat: StandardMaterial3D
var sound: AudioStreamPlayer3D


func _ready() -> void:
	sync_to_physics = false
	add_to_group("vehicles")
	rotation.y = 0.0 if stop.z < position.z else PI
	_build()
	sound = AudioStreamPlayer3D.new()
	sound.stream = Sfx.gunshot(0.35, 60.0, 0.5)
	sound.max_distance = 120.0
	sound.unit_size = 14.0
	add_child(sound)


func _mat(color: Color, rough: float, metal: float = 0.0, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	return m


func _add(parent: Node3D, mesh: Mesh, m: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, pos: Vector3, size: Vector3, m: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _add(parent, bm, m, pos, rot)


func _tube(parent: Node3D, pos: Vector3, radius: float, length: float, m: Material, rot: Vector3) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = 20
	return _add(parent, cm, m, pos, rot)


func _solid(pos: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = pos
	add_child(cs)


func _hull(outline: PackedVector2Array, half: float, top_half: float) -> ArrayMesh:
	# Coque aux pans inclinés : un profil (z, y) étiré en largeur, plus étroit en haut
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var high := -INF
	var low := INF
	for p in outline:
		high = maxf(high, p.y)
		low = minf(low, p.y)
	var at := func(p: Vector2, side: float) -> Vector3:
		var k := clampf((p.y - low) / (high - low) * 1.6 - 0.6, 0.0, 1.0)
		return Vector3(side * lerpf(half, top_half, k), p.y, p.x)
	var center := Vector3(0, (high + low) * 0.5, 0)
	var tris: Array = []
	var n := outline.size()
	for i in range(n):
		var a := outline[i]
		var b := outline[(i + 1) % n]
		tris.append([at.call(a, -1.0), at.call(b, -1.0), at.call(b, 1.0)])
		tris.append([at.call(a, -1.0), at.call(b, 1.0), at.call(a, 1.0)])
	var ids := Geometry2D.triangulate_polygon(outline)
	for i in range(0, ids.size(), 3):
		for side in [-1.0, 1.0]:
			tris.append([at.call(outline[ids[i]], side), at.call(outline[ids[i + 1]], side), at.call(outline[ids[i + 2]], side)])
	for t in tris:
		var a3: Vector3 = t[0]
		var b3: Vector3 = t[1]
		var c3: Vector3 = t[2]
		var normal := (c3 - a3).cross(b3 - a3).normalized()
		if normal.dot((a3 + b3 + c3) / 3.0 - center) < 0.0:
			normal = -normal
			var keep := b3
			b3 = c3
			c3 = keep
		for v in [a3, b3, c3]:
			st.set_normal(normal)
			st.add_vertex(v)
	return st.commit()


func _build() -> void:
	hull_mat = _mat(Color(0.115, 0.12, 0.125), 0.62, 0.35)
	var dark := _mat(Color(0.045, 0.045, 0.05), 0.8)
	var steel := _mat(Color(0.2, 0.2, 0.21), 0.45, 0.7)
	var red := _mat(Color(1.0, 0.07, 0.04), 0.4, 0.0, 2.6)
	var tire := _mat(Color(0.03, 0.03, 0.032), 0.95)
	# La caisse : (z, y), l'avant est à gauche (-Z)
	_add(self, _hull(PackedVector2Array([Vector2(-3.5, 1.15), Vector2(-2.9, 0.62), Vector2(2.9, 0.62), Vector2(3.3, 1.1), Vector2(3.15, 2.25), Vector2(-1.5, 2.25)]), 1.35, 1.05), hull_mat, Vector3.ZERO)
	_solid(Vector3(0, 1.45, 0.75), Vector3(2.6, 1.7, 5.0))
	_solid(Vector3(0, 1.1, -2.5), Vector3(2.6, 1.0, 1.7))
	# Huit roues, garde-boue
	for sx in [-1.0, 1.0]:
		var side: float = sx
		for wz in [-2.3, -0.85, 0.75, 2.2]:
			var z: float = wz
			var wheel := Node3D.new()
			wheel.position = Vector3(side * 1.3, 0.55, z)
			add_child(wheel)
			wheels.append(wheel)
			_tube(wheel, Vector3.ZERO, 0.55, 0.4, tire, Vector3(0, 0, PI * 0.5))
			_tube(wheel, Vector3(side * 0.17, 0, 0), 0.27, 0.1, steel, Vector3(0, 0, PI * 0.5))
			for k in range(5):
				var ang := TAU * k / 5.0
				_tube(wheel, Vector3(side * 0.23, cos(ang) * 0.17, sin(ang) * 0.17), 0.03, 0.03, dark, Vector3(0, 0, PI * 0.5))
		_box(self, Vector3(side * 1.36, 1.22, -0.05), Vector3(0.42, 0.06, 5.7), hull_mat)
		_box(self, Vector3(side * 1.36, 1.36, -0.05), Vector3(0.03, 0.07, 4.6), red)
		# Coffres, échappement, barreau
		_box(self, Vector3(side * 1.3, 1.62, 1.2), Vector3(0.26, 0.42, 1.3), dark)
		_box(self, Vector3(side * 1.31, 1.62, -0.35), Vector3(0.2, 0.34, 0.9), hull_mat)
		_tube(self, Vector3(side * 1.22, 2.05, 2.4), 0.07, 1.1, steel, Vector3(PI * 0.5, 0, 0))
		# Phares et feux
		lights.append(_box(self, Vector3(side * 0.95, 1.3, -3.36), Vector3(0.26, 0.14, 0.1), _mat(Color(1.0, 0.93, 0.75), 0.3, 0.0, 4.0)))
		lights.append(_box(self, Vector3(side * 1.12, 1.75, 3.27), Vector3(0.12, 0.2, 0.04), red))
	# Meurtrières du conducteur, crochets, trappes
	for x in [-0.5, 0.5]:
		var px: float = x
		_box(self, Vector3(px, 1.98, -2.02), Vector3(0.5, 0.1, 0.14), _mat(Color(0.25, 0.03, 0.02), 0.15, 0.4, 0.8), Vector3(-0.5, 0, 0))
		_box(self, Vector3(px * 1.4, 0.88, -3.24), Vector3(0.12, 0.16, 0.16), steel)
	_box(self, Vector3(0.55, 2.28, 1.9), Vector3(0.75, 0.06, 0.75), dark)
	_box(self, Vector3(-0.8, 2.75, 2.5), Vector3(0.02, 1.0, 0.02), dark)
	# Portes arrière et, dessous, les grilles rougeoyantes du moteur
	for sx2 in [-1.0, 1.0]:
		var s2: float = sx2
		var hinge := Node3D.new()
		hinge.position = Vector3(s2 * 0.86, 1.72, 3.25)
		add_child(hinge)
		doors.append(hinge)
		_box(hinge, Vector3(-s2 * 0.42, 0, 0), Vector3(0.82, 0.92, 0.07), hull_mat)
		_box(hinge, Vector3(-s2 * 0.72, 0, 0.06), Vector3(0.05, 0.3, 0.05), steel)
	_box(self, Vector3(0, 1.72, 3.2), Vector3(1.66, 0.9, 0.04), dark)
	for k in range(4):
		_box(self, Vector3(0, 0.8 + k * 0.12, 3.17 + k * 0.05), Vector3(1.5, 0.045, 0.08), red)
	# Tourelle : anneau, tête à pans coupés, canon
	turret = Node3D.new()
	turret.position = Vector3(0, 2.25, 0.1)
	add_child(turret)
	_tube(turret, Vector3(0, 0.05, 0), 0.82, 0.12, steel, Vector3.ZERO)
	_add(turret, _hull(PackedVector2Array([Vector2(-0.95, 0.12), Vector2(0.95, 0.12), Vector2(0.75, 0.62), Vector2(-0.5, 0.62)]), 0.72, 0.5), hull_mat, Vector3.ZERO)
	_tube(turret, Vector3(0, 0.36, -1.3), 0.075, 1.5, steel, Vector3(PI * 0.5, 0, 0))
	_tube(turret, Vector3(0, 0.36, -2.0), 0.105, 0.26, dark, Vector3(PI * 0.5, 0, 0))
	_box(turret, Vector3(0.42, 0.68, -0.25), Vector3(0.2, 0.16, 0.24), dark)
	_box(turret, Vector3(0.42, 0.68, -0.38), Vector3(0.12, 0.08, 0.02), red)
	muzzle = Node3D.new()
	muzzle.position = Vector3(0, 0.36, -2.2)
	turret.add_child(muzzle)


func _physics_process(delta: float) -> void:
	if health <= 0.0 or not is_instance_valid(player):
		return
	age += delta
	if not parked:
		_drive(delta)
	elif age > 240.0 and global_position.distance_to(player.global_position) > 110.0:
		queue_free()        # il repart quand on est loin
	if not blind:
		_aim(delta)


func _drive(delta: float) -> void:
	var left := stop - global_position
	left.y = 0.0
	# Il freine avant son arrêt, et s'arrête si le joueur est devant lui
	var gap := player.global_position - global_position
	var ahead := gap.dot(-global_basis.z)
	var in_way := ahead > 0.0 and ahead < 8.5 and absf(gap.dot(global_basis.x)) < 2.4
	var wanted := minf(SPEED, left.length() * 1.1 + 0.5)
	speed = move_toward(speed, 0.0 if in_way else wanted, delta * (14.0 if in_way else 6.0))
	global_position += left.normalized() * minf(speed * delta, left.length())
	for w in wheels:
		w.rotate_x(-speed * delta / 0.55)
	if left.length() < 0.15 or (in_way and speed <= 0.01):
		parked = true
		for i in range(2):
			create_tween().tween_property(doors[i], "rotation:y", 1.9 if i == 1 else -1.9, 0.7).set_trans(Tween.TRANS_SINE)
		arrived.emit()


func _aim(delta: float) -> void:
	var goal := player.global_position + Vector3(0, 0.3, 0)
	var to := goal - turret.global_position
	if to.length() > RANGE:
		return
	var local := global_basis.inverse() * to
	var yaw := atan2(-local.x, -local.z)
	turret.rotation.y = rotate_toward(turret.rotation.y, yaw, TURN * delta)
	reload -= delta
	if reload > 0.0 or absf(angle_difference(turret.rotation.y, yaw)) > 0.06:
		return
	var query := PhysicsRayQueryParameters3D.create(turret.global_position + Vector3(0, 0.36, 0), goal)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit["collider"] != player:
		return
	reload = 2.6
	_burst(goal)
	if randf() < 0.6:
		player.call("take_damage", HIT)


func _burst(goal: Vector3) -> void:
	for k in range(4):
		get_tree().create_timer(k * 0.09).timeout.connect(_shot.bind(goal + Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.3), randf_range(-0.3, 0.3))))


func _shot(goal: Vector3) -> void:
	if not is_inside_tree() or health <= 0.0:
		return
	sound.pitch_scale = randf_range(0.92, 1.05)
	sound.play()
	var from := muzzle.global_position
	var bm := BoxMesh.new()
	bm.size = Vector3(0.035, 0.035, from.distance_to(goal))
	var m := _mat(Color(1.0, 0.4, 0.15), 1.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var line := _add(get_parent() as Node3D, bm, m, Vector3.ZERO)
	line.look_at_from_position((from + goal) * 0.5, goal, Vector3.UP)
	get_tree().create_timer(0.07).timeout.connect(line.queue_free)
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	var flash := _add(muzzle, ball, m, Vector3.ZERO)
	get_tree().create_timer(0.05).timeout.connect(flash.queue_free)


func take_damage(amount: int, hit_pos: Vector3 = Vector3.ZERO, _from_rival: bool = false) -> void:
	# Les balles rebondissent presque sur le blindage ; dans le moteur, elles font le double
	var rear := hit_pos != Vector3.ZERO and to_local(hit_pos).z > 3.0
	_lose(amount * (2.0 if rear else 0.25))


func burn(amount: int) -> void:
	_lose(amount)


func _lose(amount: float) -> void:
	if health <= 0.0:
		return
	health -= amount
	if health <= 0.0:
		_blow_up()


func _blow_up() -> void:
	# La carcasse brûlée reste sur place jusqu'au matin
	if not parked:
		parked = true
		arrived.emit()      # les soldats sautent du blindé en feu
	hull_mat.albedo_color = Color(0.035, 0.03, 0.028)
	hull_mat.roughness = 1.0
	for l in lights:
		l.visible = false
	var tw := create_tween()
	tw.tween_property(turret, "position:y", 3.4, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(turret, "rotation:z", 0.35, 0.5)
	tw.tween_property(turret, "position:y", 2.35, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	sound.stream = Sfx.gunshot(1.6, 34.0, 0.25)
	sound.volume_db = 6.0
	sound.play()
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.5, 0.15)
	glow.light_energy = 14.0
	glow.omni_range = 16.0
	glow.position = Vector3(0, 3.0, 0)
	add_child(glow)
	create_tween().tween_property(glow, "light_energy", 1.6, 1.2)
	_smoke(Color(1.0, 0.45, 0.1), 40, 0.9, 1.6, 0.55, true)
	_smoke(Color(0.05, 0.05, 0.05, 0.75), 40, 4.0, 2.2, 1.5, false)
	destroyed.emit()


func _smoke(color: Color, amount: int, life: float, rise: float, size: float, bright: bool) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.8, 0.2, 1.8)
	p.direction = Vector3.UP
	p.spread = 18.0
	p.gravity = Vector3(0.3, 0.6, 0)
	p.initial_velocity_min = rise * 0.6
	p.initial_velocity_max = rise
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color, 0.0))
	p.color_ramp = fade
	var ball := SphereMesh.new()
	ball.radius = size * 0.5
	ball.height = size
	ball.radial_segments = 12
	ball.rings = 6
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if bright else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	ball.material = m
	p.mesh = ball
	p.position = Vector3(0, 2.0, 0.6)
	add_child(p)
