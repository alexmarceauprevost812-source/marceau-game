extends CharacterBody3D
# Survivant (non infecté). Au début il est en danger, attaqué par des infectés.
# Une fois ses attaquants éliminés, le joueur décide de son rôle :
#   enfant          -> toujours à l'abri au Camp 54
#   homme           -> même menu de tâches que les femmes (menu_taches.gd, taches.gd)

signal died
signal recruited_changed
signal role_chosen(role: String)
signal arrived(role: String)

const MAX_HEALTH := 100.0
const Taches := preload("res://scripts/taches.gd")
const Man := preload("res://assets/travail/villageois.glb")
const Woman := preload("res://assets/travail/villageoise.glb")
const Gun := preload("res://assets/armes/arme_1950_mitraillette_perforee.glb")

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
var anim: AnimationPlayer      # modèle de l'autre Claude ; aucun encore pour l'enfant
var gun: Node3D
var greeting: float = 0.0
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
	if kind != "enfant":
		_dress()
	else:
		_box_child()
	_make_label()


func _box_child() -> void:
	var dark := _mat(Color(0.12, 0.12, 0.14))
	var skin := _mat(Color(0.75, 0.6, 0.5))
	var hair := _mat(Color(0.2, 0.12, 0.06))
	var cloth := _mat(Color(0.15, 0.3, 0.6))
	cloth = _mat(Color(0.85, 0.7, 0.2))
	_part(Vector3(0, 0.1, 0), Vector3(0.6, 0.8, 0.35), cloth)
	_part(Vector3(0, 0.7, 0), Vector3(0.28, 0.3, 0.28), skin)
	_part(Vector3(-0.16, -0.5, 0), Vector3(0.2, 0.8, 0.25), dark)
	_part(Vector3(0.16, -0.5, 0), Vector3(0.2, 0.8, 0.25), dark)
	_part(Vector3(-0.4, 0.1, 0), Vector3(0.15, 0.75, 0.2), cloth)
	_part(Vector3(0.4, 0.1, 0), Vector3(0.15, 0.75, 0.2), cloth)
	_part(Vector3(0, 0.86, 0.02), Vector3(0.32, 0.1, 0.34), hair)        # cheveux
	# Plus petit : on réduit le corps et on le repose au sol
	body.scale = Vector3.ONE * 0.62
	body.position.y = -0.34



func _dress() -> void:
	# Le modèle regarde vers +Z, le survivant marche vers -Z
	var model := (Woman if kind == "femme" else Man).instantiate() as Node3D
	body.add_child(model)
	model.rotation.y = PI
	model.position.y = -0.9
	anim = model.get_node("AnimationPlayer") as AnimationPlayer
	anim.process_mode = Node.PROCESS_MODE_ALWAYS      # il salue pendant que le menu est ouvert
	anim.play("repos")
	var at := BoneAttachment3D.new()
	(model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).add_child(at)
	at.bone_name = "arme"
	gun = Gun.instantiate() as Node3D
	at.add_child(gun)
	gun.rotation.x = PI * 0.5
	gun.position = Vector3(0, -0.08, 0.092)
	var build := gun.get_node("AnimationPlayer") as AnimationPlayer
	build.play("assemblage")
	build.advance(build.get_animation("assemblage").length)
	build.stop(true)
	gun.visible = role == "equipe" or role == "garde"


func greet() -> void:
	# Il se tourne vers le joueur et le salue
	greeting = 1.6
	var to := player.global_position - global_position
	rotation.y = atan2(-to.x, -to.z)
	anim.play("saluer", 0.2)
	anim.queue("repos")


func _animate(delta: float) -> void:
	if anim == null:
		return
	greeting = maxf(0.0, greeting - delta)
	var speed := Vector2(velocity.x, velocity.z).length()
	var clip := "course" if speed > 3.0 else ("marche" if speed > 0.2 else "repos")
	if (greeting <= 0.0 or speed > 0.2) and anim.current_animation != clip:
		anim.play(clip, 0.2)


func _make_label() -> void:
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
	greeting = 0.0
	recruited = role == "equipe"
	if gun != null:
		gun.visible = role == "equipe" or role == "garde"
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
		label.text = "%s : en route vers le Camp 54" % Taches.JOBS[role][0]
		label.modulate = Color(0.5, 1.0, 0.6)
		_walk_to_camp(delta)
	move_and_slide()
	_animate(delta)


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
	label.text = "Merci !\nE : %s" % ("envoyer au Camp 54" if kind == "enfant" else "lui parler")
	if near and Input.is_action_just_pressed("interact"):
		if kind == "enfant":
			choose("refugie")
		else:
			player.set("busy_at", Time.get_ticks_msec())
			get_parent().call("open_tasks", self)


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
	if role != "" and role != "equipe" and not at_post:
		return
	# Tant qu'il attend d'être sauvé, il encaisse peu : ça laisse le temps d'arriver
	var real: float = float(amount) if role != "" else 1.0
	health -= real
	if health <= 0.0:
		died.emit()
		queue_free()
