extends CharacterBody3D
# Survivant (non infecté). Au début il est en danger, attaqué par des infectés.
# Une fois ses attaquants éliminés, le joueur décide de son rôle :
#   femme ou enfant -> réfugié au Camp 54
#   homme           -> équipe (suit et combat), bâtisseur (solidifie le camp) ou garde (défend le camp)

signal died
signal recruited_changed
signal role_chosen(role: String)
signal arrived(role: String)

const MAX_HEALTH := 100.0
const ROLE_NAMES := {"equipe": "Équipe", "refugie": "Réfugié", "batisseur": "Bâtisseur", "garde": "Garde"}

var kind: String = "homme"     # "homme", "femme" ou "enfant"
var role: String = ""          # "" tant qu'il attend d'être sauvé
var health: float = MAX_HEALTH
var recruited: bool = false    # vrai quand il fait partie de l'équipe
var at_post: bool = false      # vrai quand il est arrivé au camp
var destination: Vector3 = Vector3.ZERO
var travel_time: float = 0.0
var player: Node3D
var attackers: Array = []
var shoot_timer: float = 0.0
var label: Label3D
var body: Node3D
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	add_to_group("allies")
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)

	body = Node3D.new()
	add_child(body)
	var dark := _mat(Color(0.12, 0.12, 0.14))
	var skin := _mat(Color(0.75, 0.6, 0.5))
	var hair := _mat(Color(0.2, 0.12, 0.06))
	var cloth := _mat(Color(0.15, 0.3, 0.6))
	if kind == "femme":
		cloth = _mat(Color(0.55, 0.25, 0.4))
	elif kind == "enfant":
		cloth = _mat(Color(0.85, 0.7, 0.2))
	_part(Vector3(0, 0.1, 0), Vector3(0.6, 0.8, 0.35), cloth)
	_part(Vector3(0, 0.7, 0), Vector3(0.28, 0.3, 0.28), skin)
	_part(Vector3(-0.16, -0.5, 0), Vector3(0.2, 0.8, 0.25), dark)
	_part(Vector3(0.16, -0.5, 0), Vector3(0.2, 0.8, 0.25), dark)
	_part(Vector3(-0.4, 0.1, 0), Vector3(0.15, 0.75, 0.2), cloth)
	_part(Vector3(0.4, 0.1, 0), Vector3(0.15, 0.75, 0.2), cloth)
	if kind == "homme":
		_part(Vector3(0, 0.86, 0), Vector3(0.34, 0.1, 0.34), cloth)          # casquette
		_part(Vector3(0.22, 0.15, -0.35), Vector3(0.07, 0.1, 0.7), dark)     # fusil
	else:
		_part(Vector3(0, 0.86, 0.02), Vector3(0.32, 0.1, 0.34), hair)        # cheveux
		if kind == "femme":
			_part(Vector3(0, 0.6, 0.15), Vector3(0.3, 0.45, 0.06), hair)
			_part(Vector3(0, -0.3, 0), Vector3(0.62, 0.4, 0.4), cloth)       # jupe
	if kind == "enfant":
		# Plus petit : on réduit le corps et on le repose au sol
		body.scale = Vector3.ONE * 0.62
		body.position.y = -0.34

	label = Label3D.new()
	label.position = Vector3(0, 1.4 if kind != "enfant" else 0.75, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 44
	label.outline_size = 12
	label.pixel_size = 0.006
	add_child(label)
	if role != "":
		# Survivant repris d'une sauvegarde : déjà à son poste
		recruited = role == "equipe"
		at_post = role == "garde"


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	return m


func _part(pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	body.add_child(mi)


func is_safe() -> bool:
	# Vrai quand tous ses attaquants ont été éliminés
	for a in attackers:
		if is_instance_valid(a):
			return false
	return true


func choose(new_role: String) -> void:
	if is_instance_valid(player):
		player.set("busy_at", Time.get_ticks_msec())   # ce E-là ne lance pas de magie
	# Le joueur décide du rôle du survivant
	if role != "":
		return
	role = new_role
	recruited = role == "equipe"
	health = MAX_HEALTH
	travel_time = 0.0
	role_chosen.emit(role)
	recruited_changed.emit()


func recruit() -> void:
	choose("equipe" if kind == "homme" else "refugie")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	velocity.x = 0.0
	velocity.z = 0.0

	if role == "":
		_wait_for_rescue()
	elif role == "equipe":
		label.text = "Équipe  %d" % int(health)
		label.modulate = Color(0.4, 0.8, 1.0)
		health = minf(MAX_HEALTH, health + 3.0 * delta)
		_follow()
		_fight(delta)
	elif at_post:
		label.text = "Garde du Camp 54"
		label.modulate = Color(0.5, 1.0, 0.6)
		health = minf(MAX_HEALTH, health + 3.0 * delta)
		_fight(delta)
	else:
		label.text = "%s : en route vers le Camp 54" % ROLE_NAMES[role]
		label.modulate = Color(0.5, 1.0, 0.6)
		_walk_to_camp(delta)
	move_and_slide()


func wants_answer() -> bool:
	# Sauvé, tout près du joueur, et il attend qu'on lui dise où aller (touche E)
	return role == "" and is_safe() and is_instance_valid(player) and global_position.distance_to(player.global_position) < 3.5


func _wait_for_rescue() -> void:
	if not is_safe():
		label.text = "À L'AIDE !  (%d)" % int(health)
		label.modulate = Color(1, 0.4, 0.3)
		return
	label.modulate = Color(1, 0.9, 0.3)
	var near: bool = is_instance_valid(player) and global_position.distance_to(player.global_position) < 3.5
	if kind == "homme":
		label.text = "Merci !\nE : équipe · B : bâtir le camp · G : garder le camp"
		if near:
			if Input.is_action_just_pressed("interact"):
				choose("equipe")
			elif Input.is_action_just_pressed("role_build"):
				choose("batisseur")
			elif Input.is_action_just_pressed("role_guard"):
				choose("garde")
	else:
		label.text = "Merci !\nE : envoyer au Camp 54"
		if near and Input.is_action_just_pressed("interact"):
			choose("refugie")


func _walk_to_camp(delta: float) -> void:
	travel_time += delta
	var to := destination - global_position
	to.y = 0.0
	var dist := to.length()
	# Arrivé, ou bloqué trop longtemps en chemin : il rejoint le camp
	if dist < 1.5 or travel_time > 25.0:
		global_position = Vector3(destination.x, global_position.y, destination.z)
		arrived.emit(role)
		if role == "garde":
			at_post = true
		else:
			queue_free()
		return
	var dir := to / dist
	velocity.x = dir.x * 4.5
	velocity.z = dir.z * 4.5
	rotation.y = atan2(-dir.x, -dir.z)


func _follow() -> void:
	if not is_instance_valid(player):
		return
	var to := player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	if dist > 4.0:
		var dir := to / dist
		velocity.x = dir.x * 5.5
		velocity.z = dir.z * 5.5
		rotation.y = atan2(-dir.x, -dir.z)
	# Trop loin (bloqué derrière un obstacle) : il rejoint le joueur
	if dist > 35.0:
		global_position = player.global_position + Vector3(1.5, 0.2, 1.5)


func _fight(delta: float) -> void:
	shoot_timer -= delta
	if shoot_timer > 0.0:
		return
	var best: Node3D = null
	var best_dist := 22.0
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as Node3D
		if enemy == null:
			continue
		var d := global_position.distance_to(enemy.global_position)
		if d < best_dist and _sees(enemy):
			best = enemy
			best_dist = d
	if best != null:
		shoot_timer = 0.7
		var to_enemy := best.global_position - global_position
		rotation.y = atan2(-to_enemy.x, -to_enemy.z)
		_tracer(global_position + Vector3(0, 0.5, 0), best.global_position + Vector3(0, 0.3, 0))
		best.call("take_damage", 15)


func _sees(node: Node3D) -> bool:
	var from := global_position + Vector3(0, 0.6, 0)
	var query := PhysicsRayQueryParameters3D.create(from, node.global_position + Vector3(0, 0.3, 0))
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit["collider"] == node


func _tracer(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.5:
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.4, 0.8, 1.0)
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


func take_damage(amount: int, _hit_pos: Vector3 = Vector3.ZERO) -> void:
	if health <= 0.0:
		return
	# En route vers le camp, on le laisse passer
	if role == "refugie" or role == "batisseur" or (role == "garde" and not at_post):
		return
	# Tant qu'il attend d'être sauvé, il encaisse peu : ça laisse le temps d'arriver
	var real: float = float(amount) if role != "" else 1.0
	health -= real
	if health <= 0.0:
		died.emit()
		queue_free()
