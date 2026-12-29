extends "res://scripts/etabli.gd"
# L'atelier des armes, le soir : le même travail que l'établi (niveaux, chargeurs, accessoires),
# mais l'arme est posée sur le tapis vert, démontée, avec le nom de chaque morceau.
# W/S : morceau. A/D : changer. 1 à 6 ou E : arme. R : remonter ou démonter. C : peinture.

const Journal := preload("res://scripts/journal.gd")
const PAGE := Vector2(1344, 768)
const MAT := Rect2(308, 212, 752, 441)      # le tapis vert sur l'image du fond
const ORANGE := Color(1.0, 0.6, 0.15)
const LEVEL_INK := [Color.WHITE, Color.WHITE, Color(0.4, 0.65, 1.0), Color(1.0, 0.4, 0.35), Color(1.0, 0.82, 0.3)]
const CODE_BUILT := "Cette arme n'a pas encore de modèle en morceaux."

var game: Node
var page: Control
var screen: TextureRect
var shade: TextureRect
var world_3d: SubViewport
var cam: Camera3D
var pivot: Node3D
var names_over: Control
var title: Label
var tabs: RichTextLabel
var today: RichTextLabel
var names: Dictionary = {}
var spread: Dictionary = {}          # morceau -> décalage quand l'arme est démontée
var turns: Dictionary = {}           # morceau -> [rotation montée, rotation démontée]
var spots: Dictionary = {}           # morceau -> place de son nom, par rapport au morceau
var glow: StandardMaterial3D
var fit_move: Tween
var is_open: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	names = JSON.parse_string(FileAccess.get_file_as_string("res://assets/journal/pieces_noms.json"))
	page = Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.size = PAGE
	add_child(page)
	var back := TextureRect.new()
	back.texture = load("res://assets/journal/atelier_fond.png")
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(back)
	# L'arme est dessinée dans sa propre petite scène, puis posée sur le tapis avec son ombre
	shade = _layer(Vector2(5, 8), Color(0, 0, 0, 0.45))
	screen = _layer(Vector2.ZERO, Color.WHITE)
	names_over = Control.new()
	names_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	names_over.position = MAT.position
	names_over.size = MAT.size
	names_over.draw.connect(_draw_names)
	page.add_child(names_over)
	_bar(0.0, 0.0, 0, 88)
	_bar(1.0, 1.0, -84, 0)
	var side := _bar(0.0, 1.0, 96, -96)
	side.anchor_left = 1.0
	side.offset_left = -268
	side.color.a = 0.8
	var left := Label.new()
	left.text = "ATELIER DES ARMES"
	left.position = Vector2(22, 9)
	left.add_theme_font_size_override("font_size", 24)
	left.add_theme_color_override("font_color", ORANGE)
	add_child(left)
	title = Label.new()
	title.anchor_left = 0.6
	title.anchor_right = 1.0
	title.offset_top = 14
	title.offset_right = -20
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title.add_theme_font_size_override("font_size", 17)
	add_child(title)
	tabs = _rich(15)
	tabs.anchor_right = 1.0
	tabs.offset_top = 60
	tabs.offset_bottom = 90
	text = _rich(15)
	text.anchor_left = 1.0
	text.anchor_right = 1.0
	text.anchor_bottom = 1.0
	text.offset_left = -258
	text.offset_right = -8
	text.offset_top = 104
	text.offset_bottom = -100
	today = _rich(16)
	today.anchor_top = 1.0
	today.anchor_right = 1.0
	today.anchor_bottom = 1.0
	today.offset_left = 22
	today.offset_right = -22
	today.offset_top = -78
	today.offset_bottom = -34
	glow = StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.55, 0.1, 0.4)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	resized.connect(_fit_page)
	_fit_page()


func _layer(shift: Vector2, tint: Color) -> TextureRect:
	var t := TextureRect.new()
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = MAT.position + shift
	t.size = MAT.size
	t.modulate = tint
	page.add_child(t)
	return t


func _bar(top: float, bottom: float, from: float, to: float) -> ColorRect:
	var b := ColorRect.new()
	b.color = Color(0.02, 0.02, 0.02, 0.9)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.anchor_right = 1.0
	b.anchor_top = top
	b.anchor_bottom = bottom
	b.offset_top = from
	b.offset_bottom = to
	add_child(b)
	return b


func _rich(font_size: int) -> RichTextLabel:
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.scroll_active = false
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_theme_font_size_override("normal_font_size", font_size)
	t.add_theme_font_size_override("bold_font_size", font_size)
	t.add_theme_constant_override("outline_size", 4)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	add_child(t)
	return t


func _fit_page() -> void:
	var k := maxf(size.x / PAGE.x, size.y / PAGE.y)
	page.scale = Vector2.ONE * k
	page.position = (size - PAGE * k) * 0.5


func owned() -> Array[int]:
	var out: Array[int] = []
	var weapons: Array = player.get("weapons")
	for i in range(weapons.size()):
		if bool(weapons[i]["owned"]):
			out.append(i)
	return out


# ---------------------------------------------------------------- ouvrir, fermer, changer d'arme

func open() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	world_3d = SubViewport.new()
	world_3d.own_world_3d = true
	world_3d.transparent_bg = true
	world_3d.msaa_3d = Viewport.MSAA_4X
	world_3d.size = Vector2i(MAT.size * 2.0)
	add_child(world_3d)
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	var env := Environment.new()
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	cam = Camera3D.new()
	cam.environment = env
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0, 0, 3)
	cam.size = 0.8
	world_3d.add_child(cam)
	# La lampe de l'établi, en haut à gauche
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, -0.6, 0)
	sun.light_color = Color(1.0, 0.9, 0.75)
	sun.light_energy = 1.7
	world_3d.add_child(sun)
	pivot = Node3D.new()
	world_3d.add_child(pivot)
	screen.texture = world_3d.get_texture()
	shade.texture = world_3d.get_texture()
	selected = 0
	_lay_weapon()


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	_clear_weapon()
	screen.texture = null
	shade.texture = null
	world_3d.queue_free()
	world_3d = null
	player.call("_refresh_hud")


func _clear_weapon() -> void:
	for t in [moves, fit_move]:
		if t != null:
			(t as Tween).kill()
	homes.clear()
	spread.clear()
	turns.clear()
	spots.clear()
	apart = false
	if display != null:
		display.queue_free()
	display = null
	display_anim = null


func choose_weapon(index: int) -> void:
	if not owned().has(index) or index == int(player.get("current")):
		return
	player.call("_select", index)
	selected = 0
	_lay_weapon()


func next_weapon() -> void:
	var mine := owned()
	if mine.size() > 1:
		choose_weapon(mine[(mine.find(int(player.get("current"))) + 1) % mine.size()])


func paint() -> void:
	if owned().is_empty():
		return
	player.call("_next_skin", _weapon())
	_camo_display()
	_refresh()


func _lay_weapon() -> void:
	# Pose l'arme en main sur le tapis, puis la démonte
	_clear_weapon()
	if owned().is_empty():
		_refresh()
		return
	var w := _weapon()
	rows = ALL_ROWS.filter(func(part: String) -> bool: return not bool(player.call("lacks", w, part)))
	if w.has("glb"):
		display = (load("res://assets/armes/%s.glb" % w["bench"]) as PackedScene).instantiate() as Node3D
	else:
		display = (w["model"] as Node3D).duplicate() as Node3D
		display.visible = true
		display.position = Vector3.ZERO
	pivot.add_child(display)
	display.rotation = Vector3(0, -PI * 0.5, 0)      # le canon pointe vers la droite
	if w.has("glb"):
		var gun := display.get_child(0) as Node3D
		for n in (names["_a_ne_pas_afficher"] as Array):
			var extra := gun.get_node_or_null(String(n)) as MeshInstance3D
			if extra != null:
				extra.visible = false
		display_anim = display.get_node_or_null("AnimationPlayer") as AnimationPlayer
		var mag := gun.get_node_or_null("chargeur") as MeshInstance3D
		display_mag_mesh = mag.mesh if mag != null else null
		_learn_spread()
		_camo_display()
		_paint_display()
		_dress_display()
		_fit_view(false, 0.0)
		take_apart()
	else:
		var box := _bounds_of(display)
		cam.size = maxf(box.size.y, box.size.x / MAT.size.aspect()) * 1.35
		cam.position = Vector3(box.get_center().x, box.get_center().y, 3)
	_refresh()


func _bounds_of(root: Node3D) -> AABB:
	var out := AABB()
	for m in root.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).is_visible_in_tree():
			var one: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
			out = one if out.size == Vector3.ZERO else out.merge(one)
	return out


# ---------------------------------------------------------------- démonter

func _learn_spread() -> void:
	# Au début de l'animation « assemblage », les morceaux sont écartés : ce sont leurs places
	if display_anim == null or not display_anim.has_animation("assemblage"):
		return
	display_anim.play("assemblage")
	display_anim.seek(0.0, true)
	var far := {}
	for c in display.get_child(0).get_children():
		if c is MeshInstance3D:
			far[c] = (c as Node3D).position
	_learn_homes()
	for p in homes:
		var by: Vector3 = (far[p] as Vector3) - (homes[p] as Vector3)
		var piece := String((p as Node).name)
		if absf(by.x) > 0.05:
			# Un morceau qui s'écarte sur le côté : vu d'en haut, on le monte plutôt vers le haut
			by = Vector3(0, 0.11 if _weapon().has("handgun") else 0.09, 0)
			if piece == "chargeur" and not _weapon().has("handgun"):
				# Le long chargeur se couche à plat, sous l'arme
				by = Vector3(0, -0.17, -0.02)
				turns[p] = [(p as Node3D).rotation, Vector3(0, 0, PI * 0.5)]
		if not _weapon().has("handgun"):
			by.y *= 1.5   # une arme longue laisse de la place en haut et en bas du tapis
		spread[p] = by


func _apart_offset(piece: Node3D) -> Vector3:
	return spread.get(piece, Vector3.ZERO)


func _lift() -> float:
	return 1.0


func _acc_offset(kind: String) -> Vector3:
	if kind == "silencieux":
		return Vector3(0, 0, -0.36 if not _weapon().has("handgun") else -0.3)
	if kind == "viseur":
		return Vector3(0, 0.13 if _weapon().has("handgun") else 0.3, 0)
	return Vector3(0, -0.12, -0.22)


func _slide_all(time: float) -> void:
	super(time)
	for p in turns:
		moves.tween_property(p, "rotation", turns[p][1] if apart else turns[p][0], time)
	_fit_view(apart, time)
	_place_names()


func _fit_view(opened: bool, time: float) -> void:
	# Cadre toute l'arme sur le tapis, montée ou démontée
	var low := Vector2.INF
	var high := -Vector2.INF
	for at in _goals(opened).values():
		var r := at as Rect2
		low = low.min(r.position)
		high = high.max(r.end)
	if low == Vector2.INF:
		return
	var span := high - low
	var goal := maxf(span.y * 1.3, span.x / MAT.size.aspect() * 1.1)
	var middle := (low + high) * 0.5
	if fit_move != null:
		fit_move.kill()
	if time <= 0.0:
		cam.size = goal
		cam.position = Vector3(middle.x, middle.y, 3)
		return
	fit_move = create_tween().set_parallel(true)
	fit_move.tween_property(cam, "size", goal, time)
	fit_move.tween_property(cam, "position", Vector3(middle.x, middle.y, 3), time)


func _goals(opened: bool) -> Dictionary:
	# Où sera chaque morceau à la fin du mouvement, vu par la caméra
	var out := {}
	var gun := display.get_child(0) as Node3D
	for p in homes:
		var piece := p as MeshInstance3D
		var turn := piece.basis
		if turns.has(p):
			turn = Basis.from_euler(turns[p][1] if opened else turns[p][0]).scaled(piece.scale)
		var at: Vector3 = (homes[p] as Vector3) + (_apart_offset(piece) if opened else Vector3.ZERO)
		out[p] = _flat(gun.global_transform * Transform3D(turn, at) * piece.get_aabb())
	for kind in ACCESSORIES:
		var node := _accessory(kind) as MeshInstance3D
		if node != null:
			var where := (node.get_parent() as Node3D).global_transform
			out[node] = _flat(where * Transform3D(node.basis, _acc_offset(kind) if opened else Vector3.ZERO) * node.get_aabb())
	return out


func _flat(box: AABB) -> Rect2:
	return Rect2(box.position.x, box.position.y, box.size.x, box.size.y)


func _accessory(kind: String) -> Node3D:
	if display == null or not _weapon().has("glb"):
		return null
	return display.get_child(0).get_node_or_null("%s/accessoire" % ACCESSORIES[kind][3]) as Node3D


# ---------------------------------------------------------------- noms des morceaux

func _name_of(piece: Node) -> String:
	if String(piece.name) == "accessoire":
		for kind in ACCESSORIES:
			if String(piece.get_parent().name) == String(ACCESSORIES[kind][3]):
				return ACCESSORIES[kind][0]
	var special: Dictionary = (names["_cas_speciaux"] as Dictionary).get(_weapon()["bench"], {})
	return String(special.get(String(piece.name), names.get(String(piece.name), "")))


func _place_names() -> void:
	# Cherche pour chaque nom une place libre, au-dessus ou au-dessous de son morceau
	spots.clear()
	if not apart:
		return
	var goals := _goals(true)
	var low := Vector2.INF
	var high := -Vector2.INF
	for r in goals.values():
		low = low.min((r as Rect2).position)
		high = high.max((r as Rect2).end)
	var middle := (low + high) * 0.5
	var scale_px := MAT.size.y / maxf((high.y - low.y) * 1.3, (high.x - low.x) / MAT.size.aspect() * 1.1)
	var px := {}
	var used: Array[Rect2] = []
	for p in goals:
		var r := goals[p] as Rect2
		var flat := Rect2(Vector2(r.position.x - middle.x, middle.y - r.end.y) * scale_px + MAT.size * 0.5, r.size * scale_px)
		px[p] = flat
		used.append(flat)
	var font := get_theme_default_font()
	var order: Array = px.keys()
	order.sort_custom(func(a: Variant, b: Variant) -> bool: return (px[a] as Rect2).size.x < (px[b] as Rect2).size.x)
	for p in order:
		var label := _name_of(p)
		if label == "":
			continue
		var wide := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15) + Vector2(8, 2)
		var at := (px[p] as Rect2).get_center()
		var half := (px[p] as Rect2).size.y * 0.5
		var best := Rect2()
		var best_cost := INF
		for up in [-1.0, 1.0]:
			for far in [16.0, 34.0, 54.0, 76.0, 100.0]:
				for side in [0.0, -45.0, 45.0, -90.0, 90.0]:
					var c := at + Vector2(side, up * (half + far))
					var r := Rect2(c - wide * 0.5, wide)
					var cost: float = far + absf(side) * 0.6
					if r.position.x < 2 or r.end.x > MAT.size.x - 2 or r.position.y < 2 or r.end.y > MAT.size.y - 2:
						cost += 500.0
					for u in used:
						if u.intersects(r):
							cost += 150.0
					if cost < best_cost:
						best_cost = cost
						best = r
		used.append(best)
		spots[p] = best.get_center() - at


func _draw_names() -> void:
	if not apart or display == null:
		return
	var font := get_theme_default_font()
	var levels: Dictionary = _weapon()["levels"]
	for p in spots:
		if not is_instance_valid(p):
			continue
		var piece := p as MeshInstance3D
		var at := cam.unproject_position(piece.global_transform * piece.get_aabb().get_center()) * 0.5
		var where: Vector2 = at + (spots[p] as Vector2)
		var label := _name_of(piece)
		var color: Color = LEVEL_INK[int(levels.get(String(piece.name), 1))]
		if piece == _chosen_node():
			color = ORANGE
		names_over.draw_line(at, where, color, 1.5, true)
		names_over.draw_circle(at, 3.5, color)
		var wide := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
		var base := where + Vector2(-wide.x * 0.5, 5)
		names_over.draw_string_outline(font, base, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 7, Color.BLACK)
		names_over.draw_string(font, base, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, color)


func _chosen_node() -> Node3D:
	var row: String = rows[selected]
	if ACCESSORIES.has(row):
		return _accessory(row)
	for p in homes:
		if String((p as Node).name) == row:
			return p
	return null


# ---------------------------------------------------------------- peinture

func _camo_display() -> void:
	# La peinture choisie se voit aussi sur l'arme posée sur le tapis
	if display == null:
		return
	var w := _weapon()
	if not w.has("glb"):
		return
	var skin: Dictionary = (player.get("SKINS") as Array)[int(w["skin"])]
	var camo := "res://assets/armes/camo_%s_%s.jpg" % [skin.get("camo", ""), w.get("camo_name", "")]
	for c in display.get_child(0).get_children():
		var mesh := c as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		for s in range(mesh.mesh.get_surface_count()):
			var original := mesh.mesh.surface_get_material(s) as StandardMaterial3D
			if original == null:
				continue
			var copy := original.duplicate() as StandardMaterial3D
			if skin.has("camo") and ResourceLoader.exists(camo):
				copy.albedo_texture = load(camo) as Texture2D
			elif skin.has("main"):
				copy.albedo_color = skin["main"]
			mesh.set_surface_override_material(s, copy)


# ---------------------------------------------------------------- touches et texte

func _process(_delta: float) -> void:
	if not is_open:
		return
	var chosen := _chosen_node() if display != null else null
	for p in homes:
		(p as MeshInstance3D).material_overlay = glow if p == chosen and apart else null
	for kind in ACCESSORIES:
		var node := _accessory(kind) as MeshInstance3D
		if node != null:
			node.material_overlay = glow if node == chosen and apart else null
	names_over.queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_open or owned().is_empty():
		return
	if event.is_action_pressed("move_forward") or event.is_action_pressed("ui_up"):
		move(-1)
	elif event.is_action_pressed("move_back") or event.is_action_pressed("ui_down"):
		move(1)
	elif event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		change(-1)
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		change(1)
	elif event.is_action_pressed("reload"):
		take_apart()
	elif event.is_action_pressed("skin"):
		paint()
	elif event.is_action_pressed("interact"):
		next_weapon()
	else:
		for i in range((player.get("weapons") as Array).size()):
			if event.is_action_pressed("weapon_%d" % (i + 1)):
				choose_weapon(i)
				get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()


func change(step: int) -> void:
	super(step)
	if ACCESSORIES.has(rows[selected]) and display != null and not homes.is_empty():
		_fit_view(apart, 0.3)
		_place_names()


func _refresh() -> void:
	var found: Dictionary = game.get("found_today")
	var list: Array[String] = Journal.count_same((found["coffres"] as Array) + (found["soldats"] as Array) + (found["ailleurs"] as Array))
	today.text = "[color=#ffd24a]Trouvé aujourd'hui :[/color]   %s" % ("rien" if list.is_empty() else "   ·   ".join(PackedStringArray(list)))
	if owned().is_empty():
		title.text = ""
		tabs.text = ""
		text.text = "Tu n'as pas encore d'arme."
		return
	var w := _weapon()
	title.text = "%s  —  %s" % [w["name"], "démontée" if apart else "montée"]
	var line := ""
	for i in owned():
		var here := i == int(player.get("current"))
		line += "[color=%s]%s%d  %s%s[/color]      " % ["#ffd24a" if here else "#d5d9dc", "[b]" if here else "", i + 1, (player.get("weapons") as Array)[i]["name"], "[/b]" if here else ""]
	tabs.text = "[center]%s[/center]" % line
	var info: Dictionary = player.call("pieces_info")
	var out := ""
	for i in range(rows.size()):
		var row: String = rows[i]
		var here := i == selected
		var label := String(ACCESSORIES[row][0]) if ACCESSORIES.has(row) else String(PIECE_NAMES[row])
		if w.has("glb") and not ACCESSORIES.has(row):
			label = String(((names["_cas_speciaux"] as Dictionary).get(w["bench"], {}) as Dictionary).get(row, label))
		var state := ""
		if ACCESSORIES.has(row):
			if (w["mod_kinds"] as Array).has(row):
				state = "[color=%s]monté[/color]" % GREEN
			elif int((player.get("acc_stock") as Dictionary)[row]) > 0:
				state = "en réserve"
			else:
				state = "[color=#70767c]à trouver[/color]"
		elif row == "chargeur":
			state = "%s, %d balles" % [w["mag_type"], int(w["mag"])]
		else:
			for l in range(1, 5):
				var color := String(info["niveaux"][str(l)]["couleur"])
				var mine: bool = ((player.get("piece_stock") as Dictionary)[row] as Array).has(l)
				state += "[color=%s]%s[/color]" % [color if mine else "#555a5f", "◆" if l == int(w["levels"][row]) else ("■" if mine else "□")]
		out += "%s[color=%s]%s[/color]  %s\n" % ["[color=#ffd24a]►[/color] " if here else "    ", "#ff9a26" if here else "#ffffff", label, state]
	out += "\n" + _details(w, info) + "\n"
	out += "\n[b]Dégâts[/b] %d     [b]Portée[/b] %d m\n[b]Cadence[/b] %d coups/min" % [int(round(float(w["damage"]))), int(float(w["range"])), int(round(60.0 / float(w["interval"])))]
	out += "\n[b]Peinture[/b] %s" % (player.get("SKINS") as Array)[int(w["skin"])]["name"]
	out += "\n[b]Plaques d'armure[/b] %d" % int(player.get("plates"))
	if not w.has("glb"):
		out += "\n\n[color=#9aa4ad]%s[/color]" % CODE_BUILT
	text.text = out


func _details(w: Dictionary, info: Dictionary) -> String:
	# Ce que fait le morceau choisi
	var row: String = rows[selected]
	if ACCESSORIES.has(row):
		var on := (w["mod_kinds"] as Array).has(row)
		var have := int((player.get("acc_stock") as Dictionary)[row]) > 0
		return "[color=%s]%s[/color]\n[color=#9aa4ad]%s[/color]" % [GREEN, ACCESSORIES[row][1], "A : enlever" if on else ("D : monter" if have else "")]
	if row == "chargeur":
		match String(w["mag_type"]):
			"court":
				return "[color=%s]recharge plus vite, plus léger[/color]\n[color=%s]moins de balles[/color]" % [GREEN, RED]
			"tambour":
				return "[color=%s]beaucoup plus de balles[/color]\n[color=%s]recharge lente, plus lourd[/color]" % [GREEN, RED]
		return "[color=#9aa4ad]chargeur d'origine[/color]"
	var piece: Dictionary = info["pieces"][row]
	var level := int(w["levels"][row])
	var good := _effects(piece["avantages"], level, true)
	var bad := _effects(piece["desavantages"], level, false)
	if good == "" and bad == "":
		return "[color=#9aa4ad]pièce d'origine[/color]"
	return (good + "\n" + bad).strip_edges()
