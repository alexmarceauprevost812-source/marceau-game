extends Control
# L'établi : on y monte l'arme pièce par pièce. Chaque pièce existe en 4 niveaux
# (gris, bleu, rouge, or), avec ses avantages en vert et ses désavantages en rouge.
# Flèches ou W/S : choisir la pièce. Flèches ou A/D : changer de niveau, monter ou enlever un
# accessoire. R : démonter toute l'arme en morceaux, ou la remonter. T ou Échap : fermer.

const STAT_NAMES := {
	"degats_pct": "dégâts", "portee_pct": "portée", "recul_vers_le_haut_pct": "recul vers le haut",
	"cadence_pct": "cadence de tir", "precision_pct": "précision", "vitesse_de_visee_pct": "vitesse de déplacement",
	"precision_premier_tir_pct": "précision du premier tir", "dispersion_en_rafale_pct": "dispersion en rafale",
	"recul_pct": "recul", "vitesse_de_marche_en_visant_pct": "vitesse de marche",
}
const PIECE_NAMES := {"ressort": "Ressort", "culasse": "Culasse", "canon": "Canon", "detente": "Détente", "crosse": "Crosse", "chargeur": "Chargeur"}
const LEVEL_NAMES := ["", "gris", "bleu", "rouge", "or"]
const GREEN := "#4be36a"
const RED := "#ff5a4d"

var player: Node3D
const ACCESSORIES := {
	"viseur": ["Viseur", "2 fois plus précis", "viseur_point_rouge", "attache_viseur", Vector3(0, 0.07, 0)],
	"poignee": ["Poignée", "−40 % de recul", "poignee_verticale", "attache_poignee", Vector3(0, -0.07, 0)],
	"silencieux": ["Silencieux", "tir étouffé, sans flamme", "silencieux", "attache_silencieux", Vector3(0, 0, -0.16)],
}
# Où va chaque morceau quand l'arme est démontée (le canon pointe vers -Z)
const APART := {
	"canon": Vector3(0, 0.0, -0.13), "manchon": Vector3(0, 0.07, -0.05), "mire_avant": Vector3(0, 0.1, -0.09), "mire_arriere": Vector3(0, 0.08, 0.02),
	"corps": Vector3.ZERO, "crosse": Vector3(0, -0.02, 0.12), "collier": Vector3(0, 0.03, 0.08), "culasse": Vector3(0, 0.1, 0.05), "ressort": Vector3(0, 0.1, 0.14),
	"detente": Vector3(0, -0.09, 0.03), "boitier_detente": Vector3(0, -0.045, 0.02), "pontet": Vector3(0, -0.12, 0.03), "logement": Vector3(0, -0.04, 0), "chargeur": Vector3(0, -0.1, -0.02),
	"glissiere": Vector3(0, 0.08, 0), "barillet": Vector3(0, -0.02, -0.02), "chien": Vector3(0, 0.05, 0.06), "carcasse": Vector3.ZERO,
}
const ALL_ROWS := ["ressort", "culasse", "canon", "detente", "crosse", "chargeur", "viseur", "poignee", "silencieux"]
var rows: Array = ALL_ROWS     # une arme de poing a moins de pièces à changer
var selected: int = 0
var cooldown: float = 0.0
var text: RichTextLabel
var display: Node3D            # l'arme posée devant soi, qui se monte pièce par pièce
var display_anim: AnimationPlayer
var display_mag_mesh: Mesh
var apart: bool = false        # vrai quand l'arme est démontée en morceaux
var homes: Dictionary = {}     # morceau -> sa place quand l'arme est montée
var moves: Tween
var spin: float = 0.0
var hidden_hud: Array = []    # textes du jeu cachés pendant qu'on est à l'établi


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := ColorRect.new()
	panel.color = Color(0.03, 0.04, 0.05, 0.88)
	panel.anchor_left = 0.5
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	text = RichTextLabel.new()
	text.bbcode_enabled = true
	text.scroll_active = false
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.anchor_left = 0.5
	text.anchor_right = 1.0
	text.anchor_bottom = 1.0
	text.offset_left = 22
	text.offset_top = 14
	text.offset_right = -14
	text.add_theme_font_size_override("normal_font_size", 16)
	text.add_theme_font_size_override("bold_font_size", 17)
	add_child(text)


func _weapon() -> Dictionary:
	return (player.get("weapons") as Array)[int(player.get("current"))]


func open() -> void:
	if visible or not bool(player.get("has_weapon")):
		return
	visible = true
	selected = 0
	apart = false
	homes.clear()
	hidden_hud.clear()
	for c in get_parent().get_children():
		if c != self and c is Control and (c as Control).visible:
			(c as Control).visible = false
			hidden_hud.append(c)
	player.set("frozen", true)
	var w := _weapon()
	(w["model"] as Node3D).visible = false
	rows = ALL_ROWS.filter(func(part: String) -> bool: return not bool(player.call("lacks", w, part)))
	# L'arme 3D se monte pièce par pièce devant soi (animation « assemblage »)
	if w.has("glb"):
		var scene := load("res://assets/armes/%s.glb" % w["bench"]) as PackedScene
		if scene != null:
			display = scene.instantiate() as Node3D
			(player.get("camera") as Node3D).add_child(display)
			display.position = Vector3(-0.21, 0.02, -0.38) if w.has("handgun") else Vector3(-0.45, 0.0, -0.86) * float(w.get("long", 1.0))
			display.rotation = Vector3(0.3, PI * 0.5, 0)
			for m in display.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			display_anim = display.get_node_or_null("AnimationPlayer") as AnimationPlayer
			var mag := display.get_child(0).get_node_or_null("chargeur") as MeshInstance3D
			display_mag_mesh = mag.mesh if mag != null else null
			if display_anim != null and display_anim.has_animation("assemblage"):
				display_anim.play("assemblage")
			_paint_display()
			_dress_display()
	_refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	cooldown = 0.4
	for c in hidden_hud:
		if is_instance_valid(c):
			(c as Control).visible = true
	hidden_hud.clear()
	if moves != null:
		moves.kill()
	homes.clear()
	if display != null:
		display.queue_free()
		display = null
		display_anim = null
	var w := _weapon()
	(w["model"] as Node3D).visible = true
	player.set("frozen", false)
	player.call("_refresh_hud")


func _paint_display() -> void:
	if display == null:
		return
	var w := _weapon()
	var gun := display.get_child(0) as Node3D
	for piece in (w["levels"] as Dictionary):
		player.call("paint_piece", gun, String(piece), int(w["levels"][piece]))
	var mag := gun.get_node_or_null("chargeur") as MeshInstance3D
	if mag != null:
		var mesh: Mesh = player.call("mag_mesh", w, String(w["mag_type"]))
		mag.mesh = mesh if mesh != null else display_mag_mesh


func _dress_display() -> void:
	# Pose sur l'arme de l'établi les accessoires montés, et retire ceux qu'on a enlevés
	if display == null:
		return
	var gun := display.get_child(0) as Node3D
	var kinds: Array = _weapon()["mod_kinds"]
	for kind in ACCESSORIES:
		var info: Array = ACCESSORIES[kind]
		var where := gun.get_node_or_null(String(info[3])) as Node3D
		if where == null:
			continue
		var shown := where.get_node_or_null("accessoire") as Node3D
		if kinds.has(kind) and shown == null:
			var node: Node3D = player.call("_take_piece", "accessoires_armes", info[2])
			if node == null:
				continue
			node.name = "accessoire"
			where.add_child(node)
			# Il arrive de l'extérieur et se pose
			node.position = _acc_offset(kind) * 1.6
			node.create_tween().tween_property(node, "position", _acc_offset(kind) if apart else Vector3.ZERO, 0.35).set_trans(Tween.TRANS_SINE)
		elif not kinds.has(kind) and shown != null:
			shown.name = "enleve"
			var off := shown.create_tween()
			off.tween_property(shown, "position", _acc_offset(kind) * 2.2, 0.3).set_trans(Tween.TRANS_SINE)
			off.tween_callback(shown.queue_free)


func _learn_homes() -> void:
	# Retient la place de chaque morceau quand l'arme est entièrement montée
	if not homes.is_empty() or display == null or display_anim == null:
		return
	if display_anim.has_animation("assemblage"):
		display_anim.play("assemblage")
		display_anim.seek(display_anim.get_animation("assemblage").length, true)
		display_anim.stop(true)
	for c in display.get_child(0).get_children():
		if c is MeshInstance3D and (c as Node3D).visible:
			homes[c] = (c as Node3D).position


func _apart_offset(piece: Node3D) -> Vector3:
	var out: Vector3
	if APART.has(String(piece.name)):
		out = APART[String(piece.name)]
	else:
		# Morceau sans place prévue : il s'écarte du milieu de l'arme
		var middle := Vector3.ZERO
		for p in homes:
			middle += homes[p]
		out = ((homes[piece] as Vector3) - middle / float(homes.size())) * 0.8
	if display != null and _weapon().has("handgun"):
		out *= 0.6
	return out


func _lift() -> float:
	# Le morceau choisi s'écarte un peu plus que les autres
	return 1.45


func _acc_offset(kind: String) -> Vector3:
	return ACCESSORIES[kind][4]


func take_apart() -> void:
	# R : toute l'arme se démonte en morceaux, ou se remonte
	_learn_homes()
	if homes.is_empty():
		return
	apart = not apart
	_slide_all(0.7)
	player.call("_play", "mag")
	_refresh()


func _slide_all(time: float) -> void:
	if moves != null:
		moves.kill()
	moves = create_tween().set_parallel(true)
	if not _weapon().has("handgun") and display.get_parent() == player.get("camera"):
		# Une arme longue en morceaux prend plus de place : on la recule un peu
		moves.tween_property(display, "position", (Vector3(-0.56, 0.0, -1.1) if apart else Vector3(-0.45, 0.0, -0.86)) * float(_weapon().get("long", 1.0)), time)
	for p in homes:
		var goal: Vector3 = homes[p]
		if apart:
			# Le morceau choisi s'écarte un peu plus que les autres
			goal += _apart_offset(p) * (_lift() if String((p as Node).name) == rows[selected] else 1.0)
		moves.tween_property(p, "position", goal, time).set_trans(Tween.TRANS_CUBIC)
	var gun := display.get_child(0) as Node3D
	for kind in ACCESSORIES:
		var node := gun.get_node_or_null("%s/accessoire" % ACCESSORIES[kind][3]) as Node3D
		if node != null:
			moves.tween_property(node, "position", _acc_offset(kind) if apart else Vector3.ZERO, time)


func _swap_piece(row: String) -> void:
	# Le morceau sort de l'arme, change, puis se remet en place
	_learn_homes()
	var piece: Node3D = null
	for p in homes:
		if String((p as Node).name) == row:
			piece = p
	if piece == null:
		_paint_display()
		return
	var home: Vector3 = homes[piece]
	var out := home + _apart_offset(piece) * _lift()
	if moves != null:
		moves.kill()
		for p in homes:
			(p as Node3D).position = (homes[p] as Vector3) + (_apart_offset(p) if apart else Vector3.ZERO)
	moves = create_tween()
	moves.tween_property(piece, "position", out + _apart_offset(piece) * 0.5, 0.22).set_trans(Tween.TRANS_SINE)
	moves.tween_callback(_paint_display)
	moves.tween_property(piece, "position", out if apart else home, 0.28).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if visible and display != null:
		# L'arme se balance doucement pour qu'on la voie bien
		spin += delta
		display.rotation.y = PI * 0.5 + sin(spin * 0.6) * 0.25


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("move_forward"):
		move(-1)
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("move_back"):
		move(1)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		change(-1)
	elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
		change(1)
	elif event.is_action_pressed("reload"):
		take_apart()
	elif event.is_action_pressed("workbench") or event.is_action_pressed("ui_cancel"):
		close()
	else:
		return
	get_viewport().set_input_as_handled()


func move(step: int) -> void:
	selected = posmod(selected + step, rows.size())
	if apart:
		_slide_all(0.25)
	_refresh()


func change(step: int) -> void:
	# Passe à la pièce suivante ou précédente parmi celles qu'on a trouvées
	var w := _weapon()
	var index := int(player.get("current"))
	var row: String = rows[selected]
	if ACCESSORIES.has(row):
		# A : enlever, D : monter
		var done: bool = player.call("remove_accessory", row) if step < 0 else player.call("mount_accessory", row)
		if done:
			_dress_display()
			_refresh()
		return
	if row == "chargeur":
		var owned: Array = []
		for t in (player.get("MAG_TYPES") as Array):
			if (player.get("mag_stock") as Array).has(t):
				owned.append(t)
		var at := owned.find(String(w["mag_type"])) + step
		if at < 0 or at >= owned.size():
			return
		player.call("set_mag_type", index, owned[at])
	else:
		var levels: Array = (player.get("piece_stock") as Dictionary)[row]
		var at2 := levels.find(int(w["levels"][row])) + step
		if at2 < 0 or at2 >= levels.size():
			return
		player.call("set_piece_level", index, row, int(levels[at2]))
	_swap_piece(row)
	_refresh()


func _effects(entries: Dictionary, level: int, good: bool) -> String:
	var parts: Array = []
	for key in entries:
		var value := float((entries[key] as Array)[level - 1])
		if value == 0.0:
			continue
		parts.append("%s%d %% %s" % ["+" if value > 0.0 else "−", int(absf(value)), STAT_NAMES.get(String(key), String(key))])
	if parts.is_empty():
		return ""
	return "[color=%s]%s[/color]" % [GREEN if good else RED, "   ".join(PackedStringArray(parts))]


func _refresh() -> void:
	var w := _weapon()
	var info: Dictionary = player.call("pieces_info")
	var out := "[b]ÉTABLI  ·  %s[/b]\n" % String(w["name"])
	out += "[color=#9aa4ad]W/S : choisir   ·   A/D : changer   ·   R : %s   ·   T : fermer[/color]\n\n" % ("remonter l'arme" if apart else "démonter en morceaux")
	for i in range(rows.size()):
		var row: String = rows[i]
		var mark := "[color=#ffd24a]►[/color] " if i == selected else "    "
		if ACCESSORIES.has(row):
			var on := (w["mod_kinds"] as Array).has(row)
			var stock := int((player.get("acc_stock") as Dictionary)[row])
			var where := "[color=#565b61]à trouver sur la carte[/color]"
			if on:
				where = "[color=%s]monté : %s[/color]%s" % [GREEN, ACCESSORIES[row][1], "   [color=#9aa4ad]A : enlever[/color]" if i == selected else ""]
			elif stock > 0:
				where = "[color=#c8ccd0]en réserve[/color]%s" % ("   [color=#9aa4ad]D : monter[/color]" if i == selected else "")
			out += "%s[b]%s[/b]   %s\n" % [mark, ACCESSORIES[row][0], where]
			continue
		if row == "chargeur":
			var type := String(w["mag_type"])
			var owned: Array = player.get("mag_stock")
			var choices := ""
			for t in (player.get("MAG_TYPES") as Array):
				var cap := int(player.call("mag_capacity", w, String(t)))
				if t == type:
					choices += "[b][color=#ffffff][%s %d][/color][/b]  " % [t, cap]
				elif owned.has(t):
					choices += "[color=#c8ccd0]%s %d[/color]  " % [t, cap]
				else:
					choices += "[color=#565b61]%s (à trouver)[/color]  " % t
			out += "%s[b]Chargeur[/b]   %s\n" % [mark, choices]
			if type == "court":
				out += "      [color=%s]−20 %% temps de recharge   +5 %% vitesse de déplacement[/color]\n      [color=%s]moins de balles par chargeur[/color]\n" % [GREEN, RED]
			elif type == "tambour":
				out += "      [color=%s]beaucoup plus de balles par chargeur[/color]\n      [color=%s]+35 %% temps de recharge   −10 %% vitesse de déplacement[/color]\n" % [GREEN, RED]
			else:
				out += "      [color=#9aa4ad]chargeur d'origine : aucun changement[/color]\n"
			continue
		var level := int(w["levels"][row])
		var owned_levels: Array = (player.get("piece_stock") as Dictionary)[row]
		var squares := ""
		for l in range(1, 5):
			var color := String(info["niveaux"][str(l)]["couleur"])
			if l == level:
				squares += "[color=%s]◆[/color]" % color
			elif owned_levels.has(l):
				squares += "[color=%s]■[/color]" % color
			else:
				squares += "[color=#3a3e43]□[/color]"
		var level_color := String(info["niveaux"][str(level)]["couleur"])
		out += "%s[b]%s[/b]   %s   [color=%s]niveau %s[/color]\n" % [mark, PIECE_NAMES[row], squares, level_color, LEVEL_NAMES[level]]
		var piece: Dictionary = info["pieces"][row]
		if i == selected:
			out += "      [color=#9aa4ad]%s[/color]\n" % String(piece["description"])
		var good := _effects(piece["avantages"], level, true)
		var bad := _effects(piece["desavantages"], level, false)
		if good == "" and bad == "":
			out += "      [color=#9aa4ad]pièce d'origine : aucun changement[/color]\n"
		else:
			if good != "":
				out += "      %s\n" % good
			if bad != "":
				out += "      %s\n" % bad
	out += "\n[color=#9aa4ad]◆ montée   ■ trouvée   □ pas encore trouvée[/color]\n"
	out += "[b]Dégâts[/b] %d   [b]Cadence[/b] %d coups/min   [b]Portée[/b] %d m   [b]Chargeur[/b] %d balles" % [int(round(float(w["damage"]))), int(round(60.0 / float(w["interval"]))), int(float(w["range"])), int(w["mag"])]
	text.text = out
