extends Node3D
# La table de carte du camp de survie : des lasers verts dessinent tout le pays au-dessus
# de la table. On y choisit les étapes de la marche du lendemain (voir soir.gd).

const TABLE_W := 1.7
const TABLE_L := 1.764
const TABLE_H := 0.74
const HOLO_H := 0.86
const PX := 1.25                 # points d'image par mètre du pays
const MAP_SIZE := Vector2(1120, 1162)
const GREEN := Color(0.25, 1.0, 0.45)
const LASER_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D carte : source_color, filter_linear;
uniform float trace = 0.0;
void fragment() {
	vec4 c = texture(carte, UV);
	float dessine = step(UV.y, trace);
	float trait_laser = smoothstep(0.012, 0.0, abs(UV.y - trace)) * step(trace, 0.999);
	float balaye = smoothstep(0.03, 0.0, abs(UV.y - fract(TIME * 0.12))) * 0.25;
	ALBEDO = c.rgb * c.a * dessine * (0.95 + balaye) + vec3(0.2, 1.0, 0.4) * trait_laser * 1.5;
}
"""

var game: Node
var world: Node3D
var cursor: Vector2              # point visé, en mètres du pays (x, z)
var hovered: int = -1            # numéro du lieu visé
var from: Vector3                # d'où part la marche
var trace: float = 0.0
var drawing: Control
var mat: ShaderMaterial
var beams: Array[MeshInstance3D] = []
var blink: float = 0.0


func build(main: Node, start: Vector3) -> void:
	game = main
	world = main.get("world")
	from = start
	cursor = Vector2(start.x, start.z)
	var dark: Material = world.call("mat", Color(0.09, 0.11, 0.1), 0.6, 0.3)
	var edge: Material = world.call("mat", Color(0.24, 0.27, 0.22), 0.7, 0.2)
	var black: Material = world.call("mat", Color(0.03, 0.03, 0.035), 0.4, 0.6)
	var glow: Material = world.call("mat", GREEN, 0.4, 0.0, 3.0)
	# La table : plateau sombre, rebord kaki, pieds croisés
	world.call("box", self, Vector3(0, TABLE_H, 0), Vector3(TABLE_W + 0.16, 0.04, TABLE_L + 0.16), dark, false)
	for side in [-1.0, 1.0]:
		var s: float = side
		world.call("box", self, Vector3(s * (TABLE_W + 0.16) * 0.5, TABLE_H, 0), Vector3(0.04, 0.08, TABLE_L + 0.2), edge, false)
		world.call("box", self, Vector3(0, TABLE_H, s * (TABLE_L + 0.16) * 0.5), Vector3(TABLE_W + 0.2, 0.08, 0.04), edge, false)
		for end in [-1.0, 1.0]:
			var e: float = end
			var corner := Vector3(s * (TABLE_W * 0.5 + 0.05), 0, e * (TABLE_L * 0.5 + 0.05))
			world.call("box", self, corner + Vector3(0, TABLE_H * 0.5, 0), Vector3(0.06, TABLE_H, 0.06), edge, false)
			# Un laser sur un petit pied à chaque coin
			world.call("cyl", self, corner + Vector3(0, TABLE_H + 0.1, 0), 0.016, 0.16, black, false)
			world.call("cyl", self, corner + Vector3(0, TABLE_H + 0.2, 0), 0.03, 0.06, black, false)
			world.call("cyl", self, corner + Vector3(0, TABLE_H + 0.235, 0), 0.014, 0.012, glow, false)
			beams.append(_beam(corner + Vector3(0, TABLE_H + 0.24, 0)))
	var light := OmniLight3D.new()
	light.light_color = GREEN
	light.light_energy = 0.7
	light.omni_range = 3.0
	light.position = Vector3(0, HOLO_H + 0.5, 0)
	add_child(light)
	# L'image de la carte est dessinée à part, puis projetée à plat au-dessus de la table
	var view := SubViewport.new()
	view.size = Vector2i(MAP_SIZE * PX)
	view.transparent_bg = true
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	drawing = Control.new()
	drawing.size = MAP_SIZE * PX
	drawing.draw.connect(_draw_map)
	view.add_child(drawing)
	var shader := Shader.new()
	shader.code = LASER_SHADER
	mat = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("carte", view.get_texture())
	var plane := PlaneMesh.new()
	plane.size = Vector2(TABLE_W, TABLE_L)
	plane.material = mat
	var holo := MeshInstance3D.new()
	holo.mesh = plane
	holo.position.y = HOLO_H
	holo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(holo)
	# Les villages et le Camp 54 sont en relief
	for place in (world.get("places") as Array):
		var kind := String(place["type"])
		if kind == "village" or kind == "camp54":
			_relief(place["pos"], _color(place))
	var grow := create_tween()
	grow.tween_property(self, "trace", 1.0, 1.8)


func _beam(at: Vector3) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.albedo_color = Color(0.2, 1.0, 0.4, 0.45)
	var line := BoxMesh.new()
	line.size = Vector3(0.003, 0.003, 1.0)
	line.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = line
	mi.position = at
	mi.set_meta("start", at)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _relief(pos: Vector3, color: Color) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.albedo_color = Color(color.r, color.g, color.b, 0.4)
	for spot in [Vector3(-0.02, 0.022, -0.016), Vector3(0.012, 0.03, -0.02), Vector3(-0.012, 0.018, 0.016), Vector3(0.022, 0.022, 0.012)]:
		var s: Vector3 = spot
		var house := BoxMesh.new()
		house.size = Vector3(0.018, s.y, 0.018)
		house.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = house
		mi.position = table_point(Vector2(pos.x, pos.z)) + Vector3(s.x, s.y * 0.5, s.z)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func table_point(at: Vector2) -> Vector3:
	# Point du pays (mètres) -> point au-dessus de la table
	return Vector3(((at.x + 560.0) / MAP_SIZE.x - 0.5) * TABLE_W, HOLO_H, ((at.y + 1100.0) / MAP_SIZE.y - 0.5) * TABLE_L)


func move_cursor(by: Vector2) -> void:
	cursor.x = clampf(cursor.x + by.x, -555.0, 555.0)
	cursor.y = clampf(cursor.y + by.y, -1095.0, 57.0)
	hovered = -1
	var best := 38.0
	var places: Array = world.get("places")
	for i in range(places.size()):
		var p: Vector3 = places[i]["pos"]
		var d := Vector2(p.x, p.z).distance_to(cursor)
		if String(places[i]["type"]) == "village":
			d -= 12.0      # un village est plus grand, donc plus facile à viser
		if d < best:
			best = d
			hovered = i


func _process(delta: float) -> void:
	blink += delta
	mat.set_shader_parameter("trace", trace)
	drawing.queue_redraw()
	# Les lasers dessinent la carte ligne par ligne, puis suivent le point visé
	for i in range(beams.size()):
		var target := table_point(cursor)
		if trace < 0.999:
			var x := sin(blink * (17.0 + i * 5.0) + i * 1.7) * 0.5
			target = Vector3(x * TABLE_W, HOLO_H, (trace - 0.5) * TABLE_L)
		var start: Vector3 = beams[i].get_meta("start")
		var dir := target - start
		beams[i].transform = Transform3D(Basis.looking_at(dir.normalized(), Vector3.UP).scaled_local(Vector3(1, 1, dir.length())), start + dir * 0.5)


func _color(place: Dictionary) -> Color:
	match String(place["type"]):
		"camp54": return Color(0.5, 1.0, 0.6)
		"village": return Color(0.35, 0.65, 1.0) if int(game.call("village_state_named", String(place["name"]))) == 2 else Color(1.0, 0.85, 0.3)
		"camp": return Color(1.0, 0.3, 0.25)
		"chalet": return Color(0.95, 0.6, 0.3)
		"coffre": return Color(0.95, 0.8, 0.3)
		"lac": return Color(0.35, 0.65, 1.0)
	return Color(0.75, 0.9, 0.8)


func _px(p: Vector3) -> Vector2:
	return Vector2(p.x + 560.0, p.z + 1100.0) * PX


func _draw_map() -> void:
	var font := ThemeDB.fallback_font
	var full := MAP_SIZE * PX
	drawing.draw_rect(Rect2(Vector2.ZERO, full), Color(0.02, 0.14, 0.06, 0.75))
	# Quadrillage de laser : un carreau = 100 mètres
	for i in range(1, 12):
		var k := i * 100.0 * PX
		drawing.draw_line(Vector2(k, 0), Vector2(k, full.y), Color(0.2, 1.0, 0.4, 0.13), 1.5)
		drawing.draw_line(Vector2(0, k), Vector2(full.x, k), Color(0.2, 1.0, 0.4, 0.13), 1.5)
	drawing.draw_rect(Rect2(Vector2(3, 3), full - Vector2(6, 6)), GREEN, false, 5.0)
	var rz := float(world.get("RIVER_Z"))
	drawing.draw_line(_px(Vector3(-560, 0, rz)), _px(Vector3(560, 0, rz)), Color(0.25, 0.6, 1.0, 0.9), 14.0)
	for road in (world.get("ROADS") as Array):
		for i in range((road as Array).size() - 1):
			drawing.draw_line(_px(road[i]), _px(road[i + 1]), Color(0.3, 1.0, 0.5, 0.75), 6.0)
	# Tous les lieux du pays ; ceux qu'on n'a pas encore vus sont plus pâles
	var places: Array = world.get("places")
	var discovered: Array = game.get("discovered")
	var camp_state: Array = game.get("camp_state")
	var camp_number := 0
	for i in range(places.size()):
		var kind := String(places[i]["type"])
		var at := _px(places[i]["pos"])
		var color := _color(places[i])
		if kind == "camp":
			if int(camp_state[camp_number]) == 2:
				color = Color(0.35, 0.65, 1.0)
			camp_number += 1
		if not discovered.has(i):
			if places[i].has("secret"):
				continue      # un lieu caché : à trouver soi-même
			color.a = 0.55
		if kind == "village" or kind == "camp54":
			drawing.draw_rect(Rect2(at - Vector2(34, 34), Vector2(68, 68)), color, false, 4.0)
			var title := String(places[i]["name"])
			var wide := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
			var x := clampf(at.x - wide * 0.5, 12.0, full.x - wide - 12.0)
			drawing.draw_string(font, Vector2(x, at.y - 44), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(color.r, color.g, color.b, 1.0))
		elif kind == "camp":
			for s in [-1.0, 1.0]:
				drawing.draw_line(at + Vector2(-11, -11.0 * s), at + Vector2(11, 11.0 * s), color, 6.0)
		else:
			drawing.draw_circle(at, 9.0, color)
	# La marche prévue : du joueur vers chaque étape
	var last := _px(from)
	var plan: Array = game.get("plan")
	var orange := Color(1.0, 0.55, 0.1)
	for n in range(plan.size()):
		var to := _px(places[int(plan[n])]["pos"])
		drawing.draw_dashed_line(last, to, orange, 8.0, 26.0)
		last = to
	for n in range(plan.size()):
		var to := _px(places[int(plan[n])]["pos"]) + Vector2(66, 0)   # à côté du lieu, pour bien le lire
		drawing.draw_circle(to, 27.0, orange)
		drawing.draw_string(font, to + Vector2(-20, 14), str(n + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 38, Color(0.05, 0.02, 0.0))
	# Toi
	var me := _px(from)
	drawing.draw_circle(me, 12.0, Color.WHITE)
	drawing.draw_arc(me, 20.0 + fmod(blink * 26.0, 26.0), 0, TAU, 32, Color(1, 1, 1, 0.7), 3.0)
	# Le point visé
	var c := Vector2(cursor.x + 560.0, cursor.y + 1100.0) * PX
	drawing.draw_arc(c, 30.0, 0, TAU, 32, Color.WHITE, 5.0)
	for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		drawing.draw_line(c + d * 20.0, c + d * 46.0, Color.WHITE, 5.0)
