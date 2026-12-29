extends Control
# La carte du pays dessinée à l'encre sur un parchemin. Le soir, on y choisit la destination
# du lendemain (soir.gd) ; map_view.gd s'en sert aussi pour la carte de la touche M.
# Mesures : references/journal_atelier/LISEZ_MOI_CLAUDE_CODE.md, « La carte du soir ».

const PAGE := Vector2(1344, 768)
const CORNER := Vector2(262, 66)      # coin nord-ouest du pays sur l'image
const SCALE_PX := 0.555               # points d'image par mètre
const LAND := Vector2(1120, 1162)
const NOTES := Vector2(912, 122)      # première ligne de la marge de droite
const LINE := 28.0
const BROWN := Color(0.27, 0.19, 0.12)
const BLUE := Color(0.18, 0.33, 0.66)
const RED := Color(0.68, 0.14, 0.13)
const GREEN := Color(0.15, 0.45, 0.2)
const ORANGE := Color(0.85, 0.4, 0.06)
const DIRECTIONS := ["le nord", "le nord-est", "l'est", "le sud-est", "le sud", "le sud-ouest", "l'ouest", "le nord-ouest"]

var game: Node
var world: Node3D
var live: bool = false                # vrai pour la carte M : on voit où regarde le joueur, et tous les noms
var from: Vector3                     # « toi »
var aim: int = -1                     # destination visée
var cursor: Vector2                   # point visé à la souris, en mètres (x, z)
var march: String = ""                # durée de la marche, écrite par soir.gd
var trace: float = 1.0                # la flèche orange se dessine de 0 à 1
var page: Control
var sheet: Control
var bar: ColorRect
var ink: FontFile
var trees: PackedVector2Array = []
var taken: Array[Rect2] = []          # places déjà prises par des noms


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	ink = load("res://assets/journal/Caveat-700.ttf") as FontFile
	page = Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.size = PAGE
	add_child(page)
	var back := TextureRect.new()
	back.texture = load("res://assets/journal/carte_fond.png")
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(back)
	sheet = Control.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.size = PAGE
	sheet.draw.connect(_draw_sheet)
	page.add_child(sheet)
	bar = ColorRect.new()
	bar.color = Color(0.02, 0.02, 0.02, 0.9)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.anchor_top = 1.0
	bar.anchor_right = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -42
	add_child(bar)
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	var k := maxf(size.x / PAGE.x, size.y / PAGE.y)
	page.scale = Vector2.ONE * k
	page.position = (size - PAGE * k) * 0.5


func spot(p: Vector3) -> Vector2:
	# Un point du pays -> un point du parchemin
	return CORNER + Vector2(p.x + 560.0, p.z + 1100.0) * SCALE_PX


# ---------------------------------------------------------------- choisir la destination

func start(at: Vector3) -> void:
	from = at
	var plan: Array = game.get("plan")
	aim = int(plan[0]) if not plan.is_empty() else nearest_enemy_village()
	_cursor_on_aim()
	draw_arrow()


func draw_arrow() -> void:
	trace = 0.0
	create_tween().tween_property(self, "trace", 1.0, 0.7)


func _flat_distance(i: int) -> float:
	var p: Vector3 = (world.get("places") as Array)[i]["pos"]
	return Vector2(p.x - from.x, p.z - from.z).length()


func nearest_enemy_village() -> int:
	# Le village ennemi découvert le plus proche ; sinon le plus proche, même jamais vu
	var places: Array = world.get("places")
	var best := -1
	var best_cost := INF
	for i in range(places.size()):
		if String(places[i]["type"]) != "village" or int(game.call("village_state_named", String(places[i]["name"]))) == 2:
			continue
		var cost := _flat_distance(i) + (0.0 if (game.get("discovered") as Array).has(i) else 10000.0)
		if cost < best_cost:
			best_cost = cost
			best = i
	return best


func choices() -> Array[int]:
	# Gauche et droite passent par les villages et les lieux déjà vus, d'ouest en est
	var places: Array = world.get("places")
	var out: Array[int] = []
	for i in range(places.size()):
		var kind := String(places[i]["type"])
		if kind == "village" or (kind != "camp54" and (game.get("discovered") as Array).has(i)):
			out.append(i)
	out.sort_custom(func(a: int, b: int) -> bool: return (places[a]["pos"] as Vector3).x < (places[b]["pos"] as Vector3).x)
	return out


func turn(by: int) -> void:
	var list := choices()
	if list.is_empty():
		return
	var at := list.find(aim)
	aim = list[posmod(at + by, list.size())] if at >= 0 else list[0]
	_cursor_on_aim()
	draw_arrow()


func _cursor_on_aim() -> void:
	var p := from
	if aim >= 0:
		p = (world.get("places") as Array)[aim]["pos"]
	cursor = Vector2(p.x, p.z)


func move_cursor(by: Vector2) -> void:
	# À la souris : on prend le lieu le plus proche du point visé
	cursor.x = clampf(cursor.x + by.x, -555.0, 555.0)
	cursor.y = clampf(cursor.y + by.y, -1095.0, 57.0)
	var places: Array = world.get("places")
	var best := 45.0
	var found := -1
	for i in range(places.size()):
		if String(places[i]["type"]) == "camp54":
			continue
		var p: Vector3 = places[i]["pos"]
		var d := Vector2(p.x, p.z).distance_to(cursor)
		if d < best:
			best = d
			found = i
	if found >= 0 and found != aim:
		aim = found
		draw_arrow()


# ---------------------------------------------------------------- dessin à l'encre

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		sheet.queue_redraw()


func _plant() -> void:
	# De petits sapins à l'encre, loin des routes, des lieux et de la rivière
	var rng := RandomNumberGenerator.new()
	rng.seed = 54
	var places: Array = world.get("places")
	for k in range(420):
		var p := Vector3(rng.randf_range(-545, 545), 0, rng.randf_range(-1080, 45))
		if absf(p.z - float(world.get("RIVER_Z"))) < 30.0 or float(world.call("road_distance", p)) < 28.0:
			continue
		var free := true
		for place in places:
			var q: Vector3 = place["pos"]
			var wide := 130.0 if String(place["type"]) == "village" else 30.0
			if absf(q.x - p.x) < wide and absf(q.z - p.z) < 30.0:
				free = false
				break
		if free:
			trees.append(spot(p))


func _word(at: Vector2, text: String, font_size: int, color: Color) -> void:
	sheet.draw_string(ink, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _flag(at: Vector2, color: Color) -> void:
	sheet.draw_line(at, at + Vector2(0, -32), BROWN, 2.0, true)
	sheet.draw_colored_polygon(PackedVector2Array([at + Vector2(1, -32), at + Vector2(16, -27), at + Vector2(1, -21)]), color)
	sheet.draw_circle(at, 3.5, BROWN)


func _name(at: Vector2, text: String, font_size: int, color: Color, must: bool = true) -> void:
	# À droite du lieu, ou à gauche quand il n'y a plus de place. Un petit lieu dont le nom
	# tomberait sur un autre nom garde seulement son dessin (must = false).
	var wide := ink.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var tall := font_size * 0.7
	for x in [at.x + 14.0, at.x - wide - 10.0]:
		var box := Rect2(x, at.y - tall, wide, tall)
		var free: bool = box.position.x > CORNER.x + 2.0 and box.end.x < CORNER.x + LAND.x * SCALE_PX - 4.0
		if not must:
			for u in taken:
				free = free and not u.intersects(box)
		if free or (must and x < at.x):
			taken.append(box)
			_word(Vector2(x, at.y), text, font_size, color)
			return


func _draw_sheet() -> void:
	if world == null or game == null:
		return
	if trees.is_empty():
		_plant()
	sheet.draw_rect(Rect2(CORNER, LAND * SCALE_PX), Color(BROWN, 0.8), false, 1.5)
	for t in trees:
		sheet.draw_polyline(PackedVector2Array([t + Vector2(-3, 5), t + Vector2(0, -5), t + Vector2(3, 5)]), Color(0.25, 0.42, 0.3, 0.55), 1.0, true)
	# Rivière
	var rz := float(world.get("RIVER_Z"))
	var water := PackedVector2Array()
	for i in range(57):
		water.append(spot(Vector3(-560 + i * 20.0, 0, rz + sin(i * 0.5) * 6.0)))
	sheet.draw_polyline(water, Color(BLUE, 0.85), 4.0, true)
	_word(spot(Vector3(-545, 0, rz)) + Vector2(0, -14), "rivière aux Loups", 19, BLUE)
	# Routes en tirets
	for road in (world.get("ROADS") as Array):
		for i in range((road as Array).size() - 1):
			sheet.draw_dashed_line(spot(road[i]), spot(road[i + 1]), Color(BROWN, 0.85), 2.0, 9.0, true, true)
	# Nos champs clôturés, dessinés à mesure qu'on bûche
	var work := game.get("travail") as Node
	if work != null:
		for wire in work.call("wires_on_map"):
			sheet.draw_line(spot(wire[0]), spot(wire[1]), GREEN, 2.0, true)
	taken.clear()
	taken.append(Rect2(spot(Vector3(-545, 0, rz)) + Vector2(0, -28), Vector2(110, 18)))
	_draw_places(true)
	_draw_places(false)
	if live:
		_draw_patrols()
	_draw_march()
	_draw_notes()


func _draw_places(big: bool) -> void:
	# D'abord les villages et le camp (big), puis les petits lieux avec les places qui restent
	var places: Array = world.get("places")
	var discovered: Array = game.get("discovered")
	var camp_state: Array = game.get("camp_state")
	var camp_number := 0
	for i in range(places.size()):
		var kind := String(places[i]["type"])
		var title := String(places[i]["name"])
		var at := spot(places[i]["pos"])
		var beaten := false
		if kind == "camp":
			beaten = int(camp_state[camp_number]) == 2
			camp_number += 1
		if big != (kind == "village" or kind == "camp54"):
			continue
		if not discovered.has(i):
			if kind == "village":
				_word(at + Vector2(-8, 12), "?", 40, Color(BROWN, 0.5))
			elif not live:
				_word(at + Vector2(-4, 6), "?", 18, Color(BROWN, 0.35))
			continue
		var small := BROWN
		match kind:
			"village":
				var color := BLUE if int(game.call("village_state_named", title)) == 2 else RED
				_flag(at, color)
				_name(at + Vector2(6, -4), title, 26, color)
				continue
			"camp54":
				sheet.draw_rect(Rect2(at - Vector2(6, 6), Vector2(12, 12)), GREEN, false, 3.0)
				_name(at + Vector2(0, 7), "Camp 54", 22, GREEN)
				continue
			"camp":
				small = BLUE if beaten else RED
				for s in [-1.0, 1.0]:
					sheet.draw_line(at + Vector2(-5, -5.0 * s), at + Vector2(5, 5.0 * s), small, 2.5, true)
			"chalet":
				_cabin(at)
			"lac":
				small = BLUE
				sheet.draw_arc(at, 7.0, 0, TAU, 20, BLUE, 2.0, true)
			"coffre":
				_chest(at)
			_:
				sheet.draw_circle(at, 3.5, BROWN)
		if live and kind != "coffre":
			_name(at + Vector2(-3, 5), title, 17, small, false)


func _cabin(at: Vector2) -> void:
	sheet.draw_polyline(PackedVector2Array([at + Vector2(-6, 0), at + Vector2(0, -6), at + Vector2(6, 0), at + Vector2(4, 0), at + Vector2(4, 6), at + Vector2(-4, 6), at + Vector2(-4, 0), at + Vector2(-6, 0)]), BROWN, 1.6, true)


func _chest(at: Vector2) -> void:
	sheet.draw_rect(Rect2(at - Vector2(5, 3.5), Vector2(10, 7)), BROWN, false, 1.6)
	sheet.draw_line(at + Vector2(-5, -0.5), at + Vector2(5, -0.5), BROWN, 1.4)


func _draw_patrols() -> void:
	# Tirets et « ? » : le pigeon l'a dit. Rond plein : on les a vus.
	var watch := game.get("patrouilles") as Node
	if watch == null:
		return
	for mark in watch.call("marks"):
		var at := spot(mark["pos"])
		if bool(mark["sure"]):
			sheet.draw_circle(at, 6.0, RED)
			_word(at + Vector2(10, 6), "patrouille", 20, RED)
		else:
			for k in range(10):
				sheet.draw_arc(at, 34.0, k * TAU / 10.0, (k + 0.6) * TAU / 10.0, 5, RED, 2.5, true)
			_word(at + Vector2(-44, -42), "patrouille ?", 20, RED)


func _draw_march() -> void:
	var places: Array = world.get("places")
	var plan: Array = game.get("plan")
	var me := spot(from)
	if live:
		var walker: Node3D = game.get("player")
		if is_instance_valid(walker):
			me = spot(walker.global_position)
	var stops: Array = plan.duplicate()
	if stops.is_empty() and aim >= 0 and not live:
		stops = [aim]
	var last := me
	for n in range(stops.size()):
		var to := spot(places[int(stops[n])]["pos"]) + Vector2(0, -12)
		var gap := (to - last).normalized()
		var a := last + gap * (12.0 if n == 0 else 26.0)
		var b := to - gap * 26.0
		if last.distance_to(to) > 44.0:
			_arrow(a, a.lerp(b, trace if n == 0 else 1.0))
		sheet.draw_arc(to, 24.0, 0, TAU, 40, ORANGE, 3.0, true)
		if stops.size() > 1:
			_word(to + Vector2(-26, -20), str(n + 1), 26, ORANGE)
		last = to
	if not live and aim >= 0 and not stops.has(aim):
		sheet.draw_arc(spot(places[aim]["pos"]) + Vector2(0, -12), 24.0, 0, TAU, 24, Color(ORANGE, 0.6), 1.5, true)
	# Toi
	if live and is_instance_valid(game.get("player")):
		var f := -(game.get("player") as Node3D).global_transform.basis.z
		var dir := Vector2(f.x, f.z).normalized()
		var side := Vector2(-dir.y, dir.x)
		sheet.draw_colored_polygon(PackedVector2Array([me + dir * 14.0, me - dir * 7.0 + side * 8.0, me - dir * 7.0 - side * 8.0]), Color(0.08, 0.07, 0.06))
	else:
		sheet.draw_circle(me, 7.5, Color(0.08, 0.07, 0.06))
	_word(me + Vector2(-36, 7), "toi", 22, Color(0.08, 0.07, 0.06))


func _arrow(a: Vector2, b: Vector2) -> void:
	sheet.draw_line(a, b, ORANGE, 4.0, true)
	var back := (a - b).normalized()
	if a.distance_to(b) > 12.0:
		for s in [-0.5, 0.5]:
			sheet.draw_line(b, b + back.rotated(float(s)) * 15.0, ORANGE, 4.0, true)


func way_to(i: int) -> String:
	# « 310 m vers le nord »
	var p: Vector3 = (world.get("places") as Array)[i]["pos"]
	var here := from
	if live and is_instance_valid(game.get("player")):
		here = (game.get("player") as Node3D).global_position
	var d := Vector2(p.x - here.x, p.z - here.z)
	return "%d m vers %s" % [int(d.length()), DIRECTIONS[posmod(int(round(atan2(d.x, -d.y) / (PI / 4.0))), 8)]]


func _draw_notes() -> void:
	var places: Array = world.get("places")
	var plan: Array = game.get("plan")
	var first := int(plan[0]) if not plan.is_empty() else (-1 if live else aim)
	_word(NOTES, "Carte du pays" if live else "Demain", 42, BROWN)
	var lines: Array = []
	if first >= 0:
		lines.append([String(places[first]["name"]), ORANGE])
		lines.append([way_to(first), BROWN])
		for n in range(1, plan.size()):
			lines.append(["puis %s" % places[int(plan[n])]["name"], ORANGE])
		if march != "" and not live:
			lines.append([march, BROWN])
	if not live and aim >= 0 and aim != first:
		lines.append(["Visé : %s" % places[aim]["name"], Color(BROWN, 0.8)])
	if not lines.is_empty():
		lines.append(["", BROWN])
	lines.append_array([
		["Villages repris : %d / %d" % [int(game.call("freed_count")), (game.get("village_state") as Array).size()], BLUE],
		["Survivants : %d / %d" % [int(game.call("found_count")), (game.get("site_state") as Array).size()], BROWN],
		["Camps détruits : %d / %d" % [int(game.call("cleared_count")), (game.get("camp_state") as Array).size()], RED],
	])
	var y := NOTES.y + 34.0
	for l in lines:
		_word(Vector2(NOTES.x, y), l[0], 25, l[1])
		y += LINE
	# Légende, s'il reste de la place au-dessus de la boussole
	y += 12.0
	for k in range(5 if live else 3):
		if y > (600.0 if live else 500.0):
			break
		var mark := Vector2(NOTES.x + 7, y - 9)
		match k:
			0, 1: _flag(Vector2(NOTES.x + 6, y + 6), BLUE if k == 0 else RED)
			2: _word(Vector2(NOTES.x + 2, y), "?", 28, Color(BROWN, 0.6))
			3: _cabin(mark)
			4: _chest(mark)
		_word(Vector2(NOTES.x + 32, y - 4), ["repris (base, magasin)", "aux mains de l'ennemi", "pas encore vu", "chalet de chasse", "coffre"][k], 21, [BLUE, RED, BROWN, BROWN, BROWN][k])
		y += 38.0 if k < 1 else 34.0
	if live:
		_word(Vector2(NOTES.x, 660), "M : fermer", 25, BROWN)
