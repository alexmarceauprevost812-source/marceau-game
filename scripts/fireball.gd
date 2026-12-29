extends Node3D
# Sort « Boule de feu » : avance tout droit, explose au premier obstacle
# et blesse tous les robots proches.

const SPEED := 28.0
const RADIUS := 4.5
const DAMAGE := 70

var direction: Vector3 = Vector3.FORWARD
var caster_rid: RID
var life: float = 4.0
var exploded: bool = false
var mesh: MeshInstance3D
var light: OmniLight3D


func _ready() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.5, 0.1)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = Color(1.0, 0.45, 0.1)
	m.emission_energy_multiplier = 4.0
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	sm.material = m
	mesh = MeshInstance3D.new()
	mesh.mesh = sm
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)

	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 3.0
	light.omni_range = 8.0
	add_child(light)


func _physics_process(delta: float) -> void:
	if exploded:
		# L'explosion grossit puis disparaît
		life -= delta
		mesh.scale += Vector3.ONE * delta * 60.0
		var mat := (mesh.mesh as SphereMesh).material as StandardMaterial3D
		mat.albedo_color.a = clampf(life / 0.3, 0.0, 1.0)
		light.light_energy = 12.0 * clampf(life / 0.3, 0.0, 1.0)
		if life <= 0.0:
			queue_free()
		return

	life -= delta
	var from := global_position
	var to := from + direction * SPEED * delta
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [caster_rid]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit["position"]
		_explode()
	elif life <= 0.0:
		_explode()
	else:
		global_position = to


func _explode() -> void:
	exploded = true
	life = 0.3
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as Node3D
		if enemy and enemy.global_position.distance_to(global_position) <= RADIUS:
			enemy.call("take_damage", DAMAGE)
	# Le blindé est gros : on mesure depuis sa coque, pas depuis son centre
	for v in get_tree().get_nodes_in_group("vehicles"):
		if (v as Node3D).global_position.distance_to(global_position) <= RADIUS + 1.5:
			v.call("burn", DAMAGE)
