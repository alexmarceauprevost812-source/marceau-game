extends Node3D
# Camp de base bâti par la magie : une tente, un feu, des bûches et un bouclier discret.
# Les règles (être caché, reprendre des forces) sont dans main.gd.

const RADIUS := 6.0          # à l'intérieur, les ennemis ne nous voient plus

var fire_light: OmniLight3D
var flames: Array[MeshInstance3D] = []
var dome: MeshInstance3D
var dome_mat: StandardMaterial3D
var time: float = 0.0


func _ready() -> void:
	var canvas := _mat(Color(0.33, 0.36, 0.22))
	var wood := _mat(Color(0.3, 0.2, 0.12))
	# La tente, au fond du camp
	var cloth := PrismMesh.new()
	cloth.size = Vector3(2.8, 1.8, 3.2)
	var tent := _mesh(cloth, Vector3(0, 0.9, -2.6), canvas)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = cloth.create_convex_shape()
	body.add_child(shape)
	tent.add_child(body)
	var door := PrismMesh.new()
	door.size = Vector3(1.2, 1.35, 0.03)
	_mesh(door, Vector3(0, 0.68, -0.99), _mat(Color(0.07, 0.07, 0.05)))
	# Le feu de camp
	for i in range(8):
		var stone := SphereMesh.new()
		stone.radius = 0.13
		stone.height = 0.2
		_mesh(stone, Vector3(cos(i * PI / 4.0) * 0.5, 0.06, 0.6 + sin(i * PI / 4.0) * 0.5), _mat(Color(0.35, 0.35, 0.36)))
	for i in range(3):
		var stick := CylinderMesh.new()
		stick.top_radius = 0.05
		stick.bottom_radius = 0.05
		stick.height = 0.8
		var log_node := _mesh(stick, Vector3(0, 0.12, 0.6), wood)
		log_node.rotation = Vector3(PI * 0.5, i * PI / 3.0, 0)
	for i in range(3):
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.2 - i * 0.05
		cone.height = 0.6 - i * 0.12
		var hot := StandardMaterial3D.new()
		hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hot.albedo_color = [Color(1.0, 0.35, 0.05), Color(1.0, 0.6, 0.1), Color(1.0, 0.9, 0.5)][i]
		hot.emission_enabled = true
		hot.emission = hot.albedo_color
		hot.emission_energy_multiplier = 2.0
		var flame := _mesh(cone, Vector3((i - 1) * 0.09, 0.36, 0.6 + (i % 2) * 0.1), hot)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flames.append(flame)
	fire_light = OmniLight3D.new()
	fire_light.position = Vector3(0, 0.9, 0.6)
	fire_light.light_color = Color(1.0, 0.6, 0.25)
	fire_light.omni_range = 9.0
	add_child(fire_light)
	# Deux bûches pour s'asseoir
	for sx in [-1.0, 1.0]:
		var side: float = sx
		var seat := CylinderMesh.new()
		seat.top_radius = 0.2
		seat.bottom_radius = 0.2
		seat.height = 1.5
		var bench := _mesh(seat, Vector3(1.6 * side, 0.2, 0.7), wood)
		bench.rotation.x = PI * 0.5
	# Le bouclier
	dome_mat = StandardMaterial3D.new()
	dome_mat.albedo_color = Color(0.35, 0.9, 0.5, 0.05)
	dome_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dome_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dome_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ball := SphereMesh.new()
	ball.radius = RADIUS
	ball.height = RADIUS * 2.0
	dome = _mesh(ball, Vector3.ZERO, dome_mat)
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Tout sort de terre en une seconde
	scale = Vector3.ONE * 0.05
	create_tween().tween_property(self, "scale", Vector3.ONE, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_shield(on: bool) -> void:
	# Tirer du camp trahit sa place : le bouclier s'efface un moment
	dome.visible = on


func holds(pos: Vector3) -> bool:
	return Vector2(pos.x - global_position.x, pos.z - global_position.z).length() < RADIUS


func _process(delta: float) -> void:
	time += delta
	fire_light.light_energy = 2.0 + sin(time * 11.0) * 0.3 + sin(time * 17.0) * 0.2
	for i in range(flames.size()):
		flames[i].scale = Vector3(1.0, 1.0 + 0.2 * sin(time * (9.0 + i * 3.0)), 1.0)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	return m


func _mesh(mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi
