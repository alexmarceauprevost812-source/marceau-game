extends AnimatableBody3D
# Le camion du village (modèle de l'autre Claude) : il suit une liste de points, attend si le
# joueur est devant lui, et dit « arrived » au bout. L'avant regarde vers +Z.

const Model := preload("res://assets/travail/camion_village.glb")

const Sons := preload("res://scripts/sons.gd")

signal arrived

const SPEED := 7.0

var player: Node3D
var route: Array[Vector3] = []
var speed: float = 0.0
var wheels: Array[Node3D] = []
var loads: Dictionary = {}
var engine: AudioStreamPlayer3D
var running: bool = false      # moteur en marche (éteint à sa place)


func _ready() -> void:
	sync_to_physics = false
	var model := Model.instantiate()
	add_child(model)
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var title := String(n.name)
		if title.begins_with("roue"):
			wheels.append(n as Node3D)
		elif title.begins_with("chargement"):
			loads[title.trim_prefix("chargement_")] = n
	carry("")
	engine = Sons.speaker(self, -4.0, 70.0)
	engine.stream = Sons.stream("camion_moteur_boucle")
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.24, 2.0, 6.35)
	cs.shape = shape
	cs.position = Vector3(0, 1.3, 0)
	add_child(cs)


func carry(what: String) -> void:
	# Un seul chargement visible à la fois : "billots", "2x4", "nourriture" ou rien
	for k in loads:
		(loads[k] as Node3D).visible = k == what


func stop_engine() -> void:
	running = false
	engine.stop()


func drive(points: Array[Vector3]) -> void:
	if not running:
		running = true
		engine.play()
	route = points


func _physics_process(delta: float) -> void:
	engine.pitch_scale = lerpf(engine.pitch_scale, 1.0 + 0.6 * speed / SPEED, minf(1.0, delta * 4.0))
	if route.is_empty():
		return
	var to := route[0] - global_position
	to.y = 0.0
	var last := route.size() == 1
	if to.length() < (0.4 if last else 1.5):
		route.remove_at(0)
		if route.is_empty():
			speed = 0.0
			arrived.emit()
		return
	var dir := to.normalized()
	# On ralentit avant le dernier point, et on attend si le joueur est devant
	var goal := SPEED if not last else clampf(to.length(), 1.0, SPEED)
	var gap := player.global_position - global_position
	gap.y = 0.0
	if gap.dot(dir) > 0.0 and gap.length() < 7.5 and absf(gap.cross(dir).y) < 1.7:
		goal = 0.0
	speed = move_toward(speed, goal, delta * (12.0 if goal < speed else 3.0))
	global_position += dir * minf(speed * delta, to.length())
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 2.5 * signf(speed)))
	for w in wheels:
		w.rotate_x(speed * delta / 0.48)
