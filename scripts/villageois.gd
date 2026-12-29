extends Node3D
# Un villageois ou une villageoise (modèles de l'autre Claude) : se promène près de chez soi,
# salue le joueur, court se cacher si un ennemi approche, porte les billots, donne du marteau.

const Man := preload("res://assets/travail/villageois.glb")
const Woman := preload("res://assets/travail/villageoise.glb")

var player: Node3D
var woman: bool = false
var home: Vector3 = Vector3.INF      # sa porte ; INF = personne ne se promène (porteur, tireur, marteau)
var around: float = 5.0              # jusqu'où il se promène
var goal: Vector3 = Vector3.INF
var speed: float = 1.3
var wait: float = 2.0
var greeting: float = 0.0            # temps avant de saluer encore
var hiding: bool = false
var check: float = 0.0
var trees: Callable                  # tree_near de travail.gd, pour contourner les troncs
var anim: AnimationPlayer
var bones: Skeleton3D


func _ready() -> void:
	var model := (Woman if woman else Man).instantiate() as Node3D
	add_child(model)
	model.scale = Vector3.ONE * randf_range(0.94, 1.05)
	anim = model.get_node("AnimationPlayer") as AnimationPlayer
	bones = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	# Une teinte un peu différente pour chacun
	var tint := Color.from_hsv(randf(), randf_range(0.0, 0.16), randf_range(0.85, 1.0))
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		mi.visibility_range_end = 100.0
		for k in range(mi.mesh.get_surface_count()):
			var old := mi.mesh.surface_get_material(k) as StandardMaterial3D
			if old != null:
				var own := old.duplicate() as StandardMaterial3D
				own.albedo_color = old.albedo_color * tint
				mi.set_surface_override_material(k, own)
	wait = randf_range(0.5, 5.0)
	play("repos")


func play(clip: String) -> void:
	if anim.current_animation != clip:
		anim.play(clip, 0.25)


func hold(bone: String, thing: Node3D) -> void:
	var at := BoneAttachment3D.new()
	bones.add_child(at)
	at.bone_name = bone
	at.add_child(thing)


func go(to: Vector3, clip: String, pace: float) -> void:
	goal = Vector3(to.x, global_position.y, to.z)
	speed = pace
	play(clip)


func moving() -> bool:
	return goal != Vector3.INF


func _face(to: Vector3, delta: float) -> void:
	var d := to - global_position
	rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(1.0, delta * 6.0))


func _enemy_near() -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if (e as Node3D).global_position.distance_to(global_position) < 18.0:
			return true
	return false


func _physics_process(delta: float) -> void:
	if home != Vector3.INF:
		if global_position.distance_to(player.global_position) > 110.0:
			return
		_live(delta)
	if goal == Vector3.INF:
		return
	var gap := goal - global_position
	if gap.length() < 0.25:
		goal = Vector3.INF
		play("repos")
		return
	var dir := gap.normalized()
	if trees.is_valid():
		# On passe à côté des troncs
		var i := int(trees.call(global_position + dir * 0.9, 0.9))
		if i >= 0:
			dir = (dir + Vector3(dir.z, 0, -dir.x) * 1.2).normalized()
	global_position += dir * minf(speed * delta, gap.length())
	_face(global_position + dir, delta)


func _live(delta: float) -> void:
	greeting = maxf(0.0, greeting - delta)
	check -= delta
	if check <= 0.0:
		check = 0.5
		var danger := _enemy_near()
		if danger and not hiding:
			hiding = true
			go(home, "course", 4.5)
		elif not danger and hiding and goal == Vector3.INF:
			hiding = false
			visible = true
			wait = 3.0
	if hiding:
		if goal == Vector3.INF:
			visible = false      # rentré chez soi
		return
	var near := global_position.distance_to(player.global_position)
	if near < 4.5 and greeting <= 0.0:
		greeting = 30.0
		wait = 3.0
		goal = Vector3.INF
		play("saluer")
		anim.queue("repos")
	if goal != Vector3.INF:
		return
	if near < 4.5:
		_face(player.global_position, delta)
	wait -= delta
	if wait <= 0.0:
		wait = randf_range(3.0, 9.0)
		var a := randf() * TAU
		var to := home + Vector3(cos(a), 0, sin(a)) * randf_range(0.5, around)
		to.y = global_position.y
		# Seulement si rien ne barre le chemin
		var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.6, 0), to + Vector3(0, 0.6, 0) + (to - global_position).normalized() * 0.5)
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			go(to, "marche", 1.3)
