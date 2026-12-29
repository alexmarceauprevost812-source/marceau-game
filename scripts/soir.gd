extends Control
# Le menu du soir, au camp de survie. Quatre étapes, toujours dans cet ordre (décidé par Alex) :
# 1 le rapport de la journée, 2 les armes, 3 les chargeurs, 4 la carte au laser pour planifier demain.
# Espace : étape suivante. Retour arrière : étape d'avant.

const CarteLaser := preload("res://scripts/carte_laser.gd")
const STEPS := ["RAPPORT", "ARMES", "CHARGEURS", "CARTE"]
const MAX_STOPS := 6
const WALK := 5.5                # vitesse de marche du joueur (mètres par seconde)
const GREY := "#9aa4ad"
const KIND_NAMES := {"camp54": "Ton camp", "village": "Village", "camp": "Camp ennemi", "chalet": "Chalet de chasse (établi, caisses, survivant)", "coffre": "Campement abandonné (coffre)", "lac": "Lac", "repere": "Repère"}

var game: Node
var player: CharacterBody3D
var etabli: Control
var report: String = ""
var auto_time: float = 0.0       # plus grand que 0 : les étapes passent toutes seules (tests)
var step: int = -1
var go: int = 0                  # 1 : étape suivante, -1 : étape d'avant
var selected: int = 0
var filling: bool = false
var filled: int = 0
var bench_open: bool = false
var note: String = ""
var table: Node3D
var cam_home: Transform3D
var lamp: OmniLight3D
var hidden_hud: Array = []
var veil: ColorRect
var head: RichTextLabel
var body: RichTextLabel
var foot: RichTextLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil = ColorRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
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


func run(text: String, auto: float) -> void:
	# Déroule les quatre étapes ; se termine quand le joueur va dormir
	report = text
	auto_time = auto
	selected = maxi(0, _owned().find(int(player.get("current"))))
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
	if step == 0:
		_place(body, 0.12, 0.3, 0.88, 0.92)      # la lune reste visible au-dessus
	if step == 1 and lamp == null:
		# Une lampe de camp éclaire l'arme quand on la modifie
		lamp = OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.85, 0.65)
		lamp.light_energy = 0.8
		lamp.omni_range = 2.5
		lamp.position = Vector3(0.5, 0.5, 0.1)
		(player.get("camera") as Node3D).add_child(lamp)
	if step == 2:
		_fill()
	if step == 3:
		veil.color = Color(0, 0.03, 0.01, 0.6)
		_place(veil, 0.67, 0.0, 1.0, 1.0)
		_place(head, 0.685, 0.03, 0.99, 0.15)
		_place(body, 0.685, 0.16, 0.99, 0.8)
		_place(foot, 0.685, 0.81, 0.99, 1.0)
		_open_table()
	_refresh()


func _leave() -> void:
	if step == 1:
		if bench_open:
			etabli.call("close")
			_bench_closed()
		if lamp != null:
			lamp.queue_free()
			lamp = null
	if step == 2:
		# On ne part jamais avec un chargeur vide, même si on passe vite
		filling = false
		filled += int(player.call("fill_magazines"))
	if step == 3:
		_close_table()


# ---------------------------------------------------------------- touches

func _input(event: InputEvent) -> void:
	if bench_open and not etabli.visible:
		_bench_closed()
	if not visible or step < 0 or bench_open:
		return
	if step == 3 and event is InputEventMouseMotion:
		var by := (event as InputEventMouseMotion).relative
		table.call("move_cursor", by * 1.3)
		_refresh()
	elif event.is_action_pressed("jump"):
		go = 1
	elif event is InputEventKey and event.is_pressed() and (event as InputEventKey).physical_keycode == KEY_BACKSPACE:
		if step > 0:
			go = -1
	elif event.is_action_pressed("interact") or (step == 3 and event.is_action_pressed("shoot")):
		act()
	elif event.is_action_pressed("skin"):
		paint()
	elif step != 3 and event.is_action_pressed("move_forward"):
		choose(-1)
	elif step != 3 and event.is_action_pressed("move_back"):
		choose(1)
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible and not bench_open:
		return
	if bench_open and not etabli.visible:
		_bench_closed()
	if step == 3 and table != null:
		var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if move != Vector2.ZERO:
			table.call("move_cursor", move * 330.0 * delta)
			_refresh()


func choose(by: int) -> void:
	if step == 1:
		selected = posmod(selected + by, maxi(1, _owned().size()))
		_refresh()


func act() -> void:
	# E : ouvrir l'établi, ou ajouter / enlever une étape de la marche
	if step == 1:
		var owned := _owned()
		if owned.is_empty():
			return
		player.call("_select", owned[selected])
		etabli.set("stay_frozen", true)
		bench_open = true
		etabli.call("open")
		if not etabli.visible:
			_bench_closed()
	elif step == 3:
		toggle_stop(int(table.get("hovered")))


func paint() -> void:
	var owned := _owned()
	if step == 1 and not owned.is_empty():
		player.call("_next_skin", (player.get("weapons") as Array)[owned[selected]])
		_refresh()


func _bench_closed() -> void:
	bench_open = false
	etabli.set("stay_frozen", false)
	player.set("frozen", true)
	_refresh()


# ---------------------------------------------------------------- 2 et 3 : armes et chargeurs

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
	var lean := create_tween()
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
			out += "[color=#6fb0ff]Repris : base, magasin, établi[/color]\n"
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
	head.text = "[center]%s[/center]" % ("[font_size=15]" + "  ".join(PackedStringArray(crumbs)) + "[/font_size]" if small else "      ".join(PackedStringArray(crumbs)))
	var back := "" if step == 0 else "Retour arrière : étape d'avant"
	match step:
		0:
			body.text = "[center]%s[/center]" % report
			foot.text = "[center]Espace : continuer[/center]"
		1:
			body.text = _weapons_text()
			foot.text = "[center]W/S : choisir   ·   E : modifier   ·   C : peinture   ·   Espace : continuer   ·   %s[/center]" % back
		2:
			body.text = _mags_text()
			foot.text = "[center]Espace : continuer   ·   %s[/center]" % back
		3:
			body.text = _plan_text()
			foot.text = "[font_size=16]Souris ou WASD : viser\nE ou clic : ajouter / enlever\nEspace : dormir jusqu'au matin\n%s[/font_size]" % back


func _weapons_text() -> String:
	var owned := _owned()
	var out := "[center][b]MODIFIER TES ARMES[/b][/center]\n\n"
	if owned.is_empty():
		return out + "[center]Tu n'as pas encore d'arme.[/center]"
	var skins: Array = player.get("SKINS")
	for n in range(owned.size()):
		var w: Dictionary = (player.get("weapons") as Array)[owned[n]]
		var here := n == selected
		out += "%s[b][color=%s]%s[/color][/b]   [color=%s]%s[/color]\n" % ["[color=#ffd24a]►[/color] " if here else "     ", "#ffffff" if here else "#b8c0c6", w["name"], GREY, w["era"]]
		out += "          [color=%s]Dégâts %d   ·   %d coups/min   ·   %d balles   ·   peinture : %s[/color]\n\n" % ["#e8e2c8" if here else "#7e878e", int(round(float(w["damage"]))), int(round(60.0 / float(w["interval"]))), int(w["mag"]), skins[int(w["skin"])]["name"]]
	return out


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
