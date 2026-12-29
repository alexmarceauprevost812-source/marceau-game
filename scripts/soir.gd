extends Control
# Le menu du soir, au camp de survie. Quatre étapes, toujours dans cet ordre (décidé par Alex) :
# 1 le journal écrit à la main, 2 l'atelier des armes, 3 les chargeurs, 4 la carte pour planifier demain
# (sur parchemin ; touche L : la même carte, dessinée par les lasers).
# Espace : étape suivante. Retour arrière : étape d'avant.

const CarteLaser := preload("res://scripts/carte_laser.gd")
const CartePapier := preload("res://scripts/carte_papier.gd")
const Journal := preload("res://scripts/journal.gd")
const Atelier := preload("res://scripts/atelier.gd")
const STEPS := ["JOURNAL", "ATELIER", "CHARGEURS", "CARTE"]
const MAX_STOPS := 6
const WALK := 5.5                # vitesse de marche du joueur (mètres par seconde)
const GREY := "#9aa4ad"
const KIND_NAMES := {"camp54": "Ton camp", "village": "Village", "camp": "Camp ennemi", "chalet": "Chalet de chasse (outil, caisses, survivant)", "coffre": "Campement abandonné (coffre)", "lac": "Lac", "repere": "Repère"}

var game: Node
var player: CharacterBody3D
var journal: Control
var atelier: Control
var paper: Control
var laser: bool = false          # vrai : la carte est montrée par les lasers
var backdrop: TextureRect        # l'atelier, derrière les chargeurs
var report: Dictionary = {}
var auto_time: float = 0.0       # plus grand que 0 : les étapes passent toutes seules (tests)
var step: int = -1
var go: int = 0                  # 1 : étape suivante, -1 : étape d'avant
var filling: bool = false
var filled: int = 0
var note: String = ""
var table: Node3D
var cam_home: Transform3D
var lean: Tween
var hidden_hud: Array = []
var veil: ColorRect
var head: RichTextLabel
var body: RichTextLabel
var foot: RichTextLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop = TextureRect.new()
	backdrop.texture = load("res://assets/journal/atelier_fond.png")
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	_place(backdrop, 0.0, 0.0, 1.0, 1.0)
	veil = ColorRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	journal = Journal.new()
	journal.set("people", game.get("taches"))
	atelier = Atelier.new()
	atelier.set("player", player)
	atelier.set("game", game)
	paper = CartePapier.new()
	paper.set("game", game)
	for screen in [journal, atelier, paper]:
		add_child(screen)
		_place(screen, 0.0, 0.0, 1.0, 1.0)
		(screen as Control).visible = false
	head = _text(20)
	body = _text(20)
	foot = _text(18)


func _text(font_size: int) -> RichTextLabel:
	var t := RichTextLabel.new()
	t.bbcode_enabled = true
	t.scroll_active = false
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_theme_font_size_override("normal_font_size", font_size)
	t.add_theme_font_size_override("bold_font_size", font_size + 1)
	t.add_theme_constant_override("outline_size", 5)
	t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	add_child(t)
	return t


func _place(c: Control, left: float, top: float, right: float, bottom: float) -> void:
	c.anchor_left = left
	c.anchor_top = top
	c.anchor_right = right
	c.anchor_bottom = bottom
	c.offset_left = 0
	c.offset_top = 0
	c.offset_right = 0
	c.offset_bottom = 0


func run(day_report: Dictionary, auto: float) -> void:
	# Déroule les quatre étapes ; se termine quand le joueur va dormir
	report = day_report
	auto_time = auto
	filled = 0
	note = ""
	visible = true
	for c in get_parent().get_children():
		if c != self and c is Control and (c as Control).visible:
			(c as Control).visible = false
			hidden_hud.append(c)
	step = 0
	while step < STEPS.size():
		go = 0
		_enter()
		var waited := 0.0
		while go == 0:
			await get_tree().process_frame
			waited += get_process_delta_time()
			if auto_time > 0.0 and waited > auto_time:
				go = 1
		_leave()
		step = maxi(0, step + go)
	step = -1
	visible = false
	for c in hidden_hud:
		if is_instance_valid(c):
			(c as Control).visible = true
	hidden_hud.clear()


func _enter() -> void:
	note = ""
	veil.color = Color(0, 0, 0.05, 0.5)
	_place(veil, 0.0, 0.0, 1.0, 1.0)
	_place(head, 0.03, 0.03, 0.97, 0.12)
	_place(body, 0.2, 0.27, 0.8, 0.92)
	_place(foot, 0.03, 0.93, 0.97, 1.0)
	journal.visible = step == 0
	backdrop.visible = step == 2
	head.visible = step != 0
	body.visible = step >= 2
	foot.visible = step != 0
	if step == 0:
		journal.modulate.a = 0.0
		create_tween().tween_property(journal, "modulate:a", 1.0, 0.6)
		journal.call("write", report)
	if step == 1:
		_place(head, 0.25, 0.02, 0.62, 0.07)
		_place(foot, 0.02, 0.95, 0.98, 1.0)
		atelier.call("open")
	if step == 2:
		veil.color = Color(0, 0, 0.03, 0.72)
		_fill()
	if step == 3:
		laser = false
		paper.set("world", game.get("world"))
		paper.call("start", player.global_position)
		_show_map()
	_refresh()


func _show_map() -> void:
	# La carte du soir : le parchemin, ou la table des lasers
	paper.visible = not laser
	head.visible = laser
	body.visible = laser
	if not laser:
		_place(foot, 0.02, 0.95, 0.98, 1.0)
		return
	veil.color = Color(0, 0.03, 0.01, 0.6)
	_place(veil, 0.67, 0.0, 1.0, 1.0)
	_place(head, 0.685, 0.03, 0.99, 0.15)
	_place(body, 0.685, 0.16, 0.99, 0.8)
	_place(foot, 0.685, 0.81, 0.99, 1.0)
	_open_table()


func switch_map() -> void:
	if laser:
		_close_table()
	laser = not laser
	_show_map()
	_refresh()


func _mouse(free: bool) -> void:
	if not get_tree().root.has_meta("test_mode"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED


func _leave() -> void:
	if step == 0:
		journal.call("finish")
		_mouse(false)
	if step == 1:
		atelier.call("close")
	if step == 2:
		# On ne part jamais avec un chargeur vide, même si on passe vite
		filling = false
		filled += int(player.call("fill_magazines"))
	if step == 3:
		if laser:
			_close_table()
		paper.visible = false
		# Sans étape choisie, on marche demain vers la destination montrée par la flèche
		var plan: Array = game.get("plan")
		if go == 1 and auto_time <= 0.0 and plan.is_empty() and int(paper.get("aim")) >= 0:
			plan.append(int(paper.get("aim")))


# ---------------------------------------------------------------- touches

func _input(event: InputEvent) -> void:
	if not visible or step < 0:
		return
	if step == 3 and event is InputEventMouseMotion:
		var by := (event as InputEventMouseMotion).relative
		(table if laser else paper).call("move_cursor", by * 1.3)
		_refresh()
	elif step == 3 and event is InputEventKey and event.is_pressed() and (event as InputEventKey).physical_keycode == KEY_L:
		switch_map()
	elif step == 3 and not laser and (event.is_action_pressed("move_left") or event.is_action_pressed("ui_left")):
		paper.call("turn", -1)
		_refresh()
	elif step == 3 and not laser and (event.is_action_pressed("move_right") or event.is_action_pressed("ui_right")):
		paper.call("turn", 1)
		_refresh()
	elif event.is_action_pressed("jump") or (event is InputEventKey and event.is_pressed() and (event as InputEventKey).physical_keycode == KEY_ENTER):
		# Le journal : une première fois pour tout montrer, une deuxième pour tourner la page
		# (puis la page des gens, où la souris sert à changer les tâches)
		if step != 0:
			go = 1
		elif not bool(journal.call("finish")):
			if bool(journal.call("turn_page")):
				_mouse(true)
			else:
				go = 1
	elif event is InputEventKey and event.is_pressed() and (event as InputEventKey).physical_keycode == KEY_BACKSPACE:
		if step > 0:
			go = -1
		elif (journal.get("sheet") as Control).visible:
			journal.call("turn_back")
			_mouse(false)
	elif event.is_action_pressed("interact") or (step == 3 and event.is_action_pressed("shoot")):
		act()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	if step == 3 and table != null:
		var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if move != Vector2.ZERO:
			table.call("move_cursor", move * 330.0 * delta)
			_refresh()


func act() -> void:
	# E : ajouter ou enlever une étape de la marche
	if step == 3:
		toggle_stop(int(table.get("hovered")) if laser else int(paper.get("aim")))


# ---------------------------------------------------------------- 3 : les chargeurs

func _owned() -> Array[int]:
	var out: Array[int] = []
	var weapons: Array = player.get("weapons")
	for i in range(weapons.size()):
		if bool(weapons[i]["owned"]):
			out.append(i)
	return out


func _fill() -> void:
	# Les chargeurs se remplissent un par un, avec le bruit
	filling = true
	for index in _owned():
		var w: Dictionary = (player.get("weapons") as Array)[index]
		var spare: Array = w["mags"]
		for i in range(spare.size() + 1):
			var full := int(w["mag"])
			var has := int(w["ammo"]) if i == spare.size() else int(spare[i])
			if has >= full:
				continue
			await get_tree().create_timer(0.16).timeout
			if not filling:
				return
			if i == spare.size():
				w["ammo"] = full
			else:
				spare[i] = full
			filled += 1
			player.call("_play", "mag")
			_refresh()
	filling = false
	_refresh()


# ---------------------------------------------------------------- 4 : la carte au laser

func _open_table() -> void:
	var cam: Camera3D = player.get("camera")
	cam_home = cam.transform
	table = CarteLaser.new()
	game.add_child(table)
	var feet := player.global_position - Vector3(0, 0.9, 0)
	var yaw := _free_side(feet)
	var forward := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
	table.global_transform = Transform3D(Basis(Vector3.UP, yaw), feet + forward * 1.35)
	table.call("build", game, player.global_position)
	table.call("move_cursor", Vector2.ZERO)
	# On se penche au-dessus de la table ; elle reste à gauche, le plan s'écrit à droite
	var eye := table.to_global(Vector3(0.45, 2.22, 0.36))
	var view := Transform3D(Basis.IDENTITY, eye).looking_at(table.to_global(Vector3(0.45, 0.86, 0.03)), Vector3.UP)
	lean = create_tween()
	lean.tween_property(cam, "global_transform", view, 0.9).set_trans(Tween.TRANS_SINE)


func _free_side(feet: Vector3) -> float:
	# Cherche autour du joueur un côté sans mur, arbre ni équipier pour poser la table
	var space := player.get_world_3d().direct_space_state
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 1.9, 2.0)
	for k in range(8):
		var yaw := player.rotation.y + k * PI * 0.25
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = shape
		q.exclude = [player.get_rid()]
		var b := Basis(Vector3.UP, yaw)
		q.transform = Transform3D(b, feet + b * Vector3(0, 0, -1.35) + Vector3(0, 1.2, 0))
		if space.intersect_shape(q, 1).is_empty():
			return yaw
	return player.rotation.y


func _close_table() -> void:
	var cam: Camera3D = player.get("camera")
	lean.kill()      # si on ferme vite, la caméra ne doit pas continuer à se pencher
	cam.transform = cam_home
	table.queue_free()
	table = null


func toggle_stop(place: int) -> void:
	var plan: Array = game.get("plan")
	if place < 0:
		note = "Vise un lieu de la carte."
	elif plan.has(place):
		plan.erase(place)
		note = ""
	elif plan.size() >= MAX_STOPS:
		note = "%d étapes au maximum." % MAX_STOPS
	else:
		plan.append(place)
		note = ""
	player.call("_play", "mag")
	_refresh()


func _march(plan: Array) -> Array:
	# Longueur de la marche et heures du jeu qu'elle prend, en ligne droite
	var places: Array = (game.get("world") as Node).get("places")
	var at := player.global_position
	var total := 0.0
	for n in plan:
		var p: Vector3 = places[int(n)]["pos"]
		total += Vector2(p.x - at.x, p.z - at.z).length()
		at = p
	return [total, total / WALK / float(game.get("day_length")) * 12.0]


func _place_info(i: int) -> String:
	var world: Node = game.get("world")
	var place: Dictionary = (world.get("places") as Array)[i]
	var kind := String(place["type"])
	var out := "[b][color=#ffffff]%s[/color][/b]\n[color=%s]%s[/color]\n" % [place["name"], GREY, KIND_NAMES[kind]]
	if kind == "village":
		var title := String(place["name"])
		if int(game.call("village_state_named", title)) == 2:
			out += "[color=#6fb0ff]Repris : magasin, armes à modifier[/color]\n"
		else:
			var number := -1
			var villages: Array = world.get("VILLAGES")
			for v in range(villages.size()):
				if String(villages[v]["name"]) == title:
					number = v
			out += "[color=#ff7a6b]Encore aux mains de l'ennemi[/color]\n"
			if number >= 0:
				out += "Survivants à sauver : %d\n" % int(game.call("village_survivors_left", number))
	if not (game.get("discovered") as Array).has(i):
		out += "[color=%s]Pas encore exploré[/color]\n" % GREY
	return out


# ---------------------------------------------------------------- texte

func _refresh() -> void:
	if step < 0 or step >= STEPS.size():
		return
	var crumbs: Array = []
	for i in range(STEPS.size()):
		crumbs.append(("[b][color=#ffd24a]%d %s[/color][/b]" if i == step else "[color=#8d969e]%d %s[/color]") % [i + 1, STEPS[i]])
	var small := step == 3
	head.text = "[center]%s[/center]" % ("[font_size=15]" + "  ".join(PackedStringArray(crumbs)) + "[/font_size]" if small else ("[font_size=15]" + "   ".join(PackedStringArray(crumbs)) + "[/font_size]" if step == 1 else "      ".join(PackedStringArray(crumbs))))
	var back := "" if step == 0 else "Retour arrière : étape d'avant"
	match step:
		0:
			pass   # le journal écrit tout lui-même
		1:
			foot.text = "[center][font_size=16]W/S : morceau   ·   A/D : changer   ·   1 à 8 : arme   ·   R : monter / démonter   ·   C : peinture   ·   Espace : continuer   ·   Retour arrière : journal[/font_size][/center]"
		2:
			body.text = _mags_text()
			foot.text = "[center]Espace : continuer   ·   %s[/center]" % back
		3:
			if laser:
				body.text = _plan_text()
				foot.text = "[font_size=16]Souris ou WASD : viser\nE ou clic : ajouter / enlever\nL : parchemin   ·   Espace : dormir\n%s[/font_size]" % back
			else:
				paper.set("march", _march_text())
				foot.text = "[center][font_size=16]A/D ou souris : destination   ·   E ou clic : ajouter / enlever une étape   ·   L : carte au laser   ·   Espace : partir, le matin se lève   ·   Retour arrière : chargeurs[/font_size][/center]"


func _mags_text() -> String:
	var out := "[center][b]REMPLIR LES CHARGEURS[/b][/center]\n\n"
	for index in _owned():
		var w: Dictionary = (player.get("weapons") as Array)[index]
		var full := int(w["mag"])
		out += "[b]%s[/b]\n     " % w["name"]
		var all: Array = [int(w["ammo"])]
		all.append_array(w["mags"])
		for n in all:
			out += "[color=%s]▮ %d[/color]   " % ["#4be36a" if int(n) >= full else ("#ff5a4d" if int(n) == 0 else "#ffb04a"), int(n)]
		out += "\n\n"
	out += "[center][color=#ffd24a]%s[/color][/center]" % ("Remplissage..." if filling else "Tout est plein pour demain.   Chargeurs remplis : %d" % filled)
	return out


func _march_text() -> String:
	var plan: Array = game.get("plan")
	var m := _march(plan if not plan.is_empty() else ([paper.get("aim")] if int(paper.get("aim")) >= 0 else []))
	var minutes := int(float(m[1]) * 60.0)
	return "%d h %02d de marche%s" % [minutes / 60, minutes % 60, " : trop long !" if float(m[1]) > 12.0 else ""]


func _plan_text() -> String:
	var plan: Array = game.get("plan")
	var places: Array = (game.get("world") as Node).get("places")
	var out := "[b]PLAN DE MARCHE[/b]\n[color=%s]Jour %d[/color]\n\n" % [GREY, int(game.get("day")) + 1]
	for n in range(plan.size()):
		out += "[color=#ff9a33]%d[/color]  %s\n" % [n + 1, places[int(plan[n])]["name"]]
	if plan.is_empty():
		out += "[color=%s]Aucune étape. Choisis où aller demain.[/color]\n" % GREY
	else:
		var m := _march(plan)
		var minutes := int(float(m[1]) * 60.0)
		out += "\n%d m, environ %d h %02d de marche\n" % [int(m[0]), minutes / 60, minutes % 60]
		if float(m[1]) > 12.0:
			out += "[color=#ff7a6b]Trop long pour une seule journée[/color]\n"
	if note != "":
		out += "[color=#ff7a6b]%s[/color]\n" % note
	out += "\n"
	var at := int(table.get("hovered")) if table != null else -1
	if at >= 0:
		out += _place_info(at)
	return out
