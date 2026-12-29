extends Control
# La carte du pays (touche M) : routes, rivière, lieux découverts, position du joueur.
# Les lieux pas encore découverts restent cachés.

var world: Node3D
var game: Node
var tick: float = 0.0


func _process(delta: float) -> void:
	if not visible:
		return
	tick += delta
	if tick > 0.2:
		tick = 0.0
		queue_redraw()


func _to_map(p: Vector3, origin: Vector2, scale_px: float) -> Vector2:
	return origin + Vector2(p.x + 560.0, p.z + 1100.0) * scale_px


func _draw() -> void:
	if world == null or game == null:
		return
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.03, 0.82))
	var scale_px := minf((size.x - 420.0) / 1120.0, (size.y - 60.0) / 1162.0)
	var origin := Vector2((size.x - 300.0 - 1120.0 * scale_px) * 0.5, 30.0)
	draw_rect(Rect2(origin, Vector2(1120.0, 1162.0) * scale_px), Color(0.13, 0.22, 0.12))
	draw_rect(Rect2(origin, Vector2(1120.0, 1162.0) * scale_px), Color(0.6, 0.7, 0.6), false, 2.0)
	# Rivière et routes
	var rz := float(world.get("RIVER_Z"))
	draw_line(_to_map(Vector3(-560, 0, rz), origin, scale_px), _to_map(Vector3(560, 0, rz), origin, scale_px), Color(0.2, 0.45, 0.7), 5.0)
	for road in (world.get("ROADS") as Array):
		var pts: Array = road
		for i in range(pts.size() - 1):
			draw_line(_to_map(pts[i], origin, scale_px), _to_map(pts[i + 1], origin, scale_px), Color(0.75, 0.75, 0.72), 2.5)
	# Lieux découverts
	var colors := {"camp54": Color(0.3, 1.0, 0.4), "village": Color(1.0, 0.9, 0.4), "chalet": Color(0.8, 0.55, 0.3), "coffre": Color(0.95, 0.75, 0.2), "camp": Color(1.0, 0.25, 0.2), "repere": Color(0.8, 0.8, 0.9), "lac": Color(0.3, 0.6, 1.0)}
	var places: Array = world.get("places")
	var discovered: Array = game.get("discovered")
	var camp_state: Array = game.get("camp_state")
	var camp_number := 0
	for i in range(places.size()):
		var place: Dictionary = places[i]
		var kind := String(place["type"])
		var number := camp_number
		if kind == "camp":
			camp_number += 1
		if not discovered.has(i):
			continue
		var at := _to_map(place["pos"], origin, scale_px)
		var color: Color = colors.get(kind, Color.WHITE)
		if kind == "camp" and number < camp_state.size() and int(camp_state[number]) == 2:
			color = Color(0.3, 0.5, 1.0)
		if kind == "village" and int(game.call("village_state_named", String(place["name"]))) == 2:
			color = Color(0.3, 0.5, 1.0)
		if kind == "village" or kind == "camp54":
			draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), color)
			draw_string(font, at + Vector2(9, 5), String(place["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, color)
		else:
			draw_circle(at, 4.0, color)
			draw_string(font, at + Vector2(7, 4), String(place["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)
	# La marche prévue la veille (menu du soir)
	var walker: Node3D = game.get("player")
	if is_instance_valid(walker):
		var last := _to_map(walker.global_position, origin, scale_px)
		for n in (game.get("plan") as Array):
			var stop := _to_map(places[int(n)]["pos"], origin, scale_px)
			draw_dashed_line(last, stop, Color(1.0, 0.55, 0.1), 3.0, 9.0)
			draw_arc(stop, 11.0, 0, TAU, 24, Color(1.0, 0.55, 0.1), 3.0)
			last = stop
	# Le joueur : une flèche qui montre où il regarde
	var player: Node3D = game.get("player")
	if is_instance_valid(player):
		var me := _to_map(player.global_position, origin, scale_px)
		var f := -player.global_transform.basis.z
		var dir := Vector2(f.x, f.z).normalized()
		var side := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([me + dir * 13.0, me - dir * 7.0 + side * 7.0, me - dir * 7.0 - side * 7.0]), Color(1, 1, 1))
	# Légende et objectifs
	var x := origin.x + 1120.0 * scale_px + 24.0
	var lines := [
		["CARTE DU PAYS", Color(1, 1, 1)], ["Le nord est en haut", Color(0.7, 0.7, 0.7)], ["", Color.WHITE],
		["Villages repris : %d / %d" % [int(game.call("freed_count")), (game.get("village_state") as Array).size()], Color(1.0, 0.9, 0.4)],
		["Survivants trouvés : %d / %d" % [int(game.call("found_count")), (game.get("site_state") as Array).size()], Color(0.4, 0.8, 1.0)],
		["Camps détruits : %d / %d" % [int(game.call("cleared_count")), camp_state.size()], Color(1.0, 0.4, 0.3)],
		["Lieux découverts : %d / %d" % [discovered.size(), places.size()], Color(1.0, 0.9, 0.4)],
		["", Color.WHITE],
		["■ Village ennemi", colors["village"]], ["■ Village repris (base, magasin)", Color(0.3, 0.5, 1.0)], ["● Chalet de chasse", colors["chalet"]], ["● Coffre", colors["coffre"]],
		["● Camp ennemi", colors["camp"]], ["● Camp libéré", Color(0.3, 0.5, 1.0)], ["● Repère", colors["repere"]], ["● Lac", colors["lac"]],
		["▲ Toi", Color(1, 1, 1)], ["- - Ta marche prévue", Color(1.0, 0.55, 0.1)], ["", Color.WHITE], ["M : fermer la carte", Color(0.7, 0.7, 0.7)],
	]
	for i in range(lines.size()):
		draw_string(font, Vector2(x, 60.0 + i * 24.0), String(lines[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, lines[i][1])
