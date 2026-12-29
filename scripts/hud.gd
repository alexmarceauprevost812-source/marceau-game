extends CanvasLayer
# Affichage à l'écran : viseur, vie, munitions, arme, score.

const MESSAGE_WIDTH := 660.0     # place libre entre les barres et les munitions

var health_bar: ProgressBar
var mana_bar: ProgressBar
var stamina_bar: ProgressBar
var stamina_label: Label
var mana_label: Label
var health_label: Label
var ammo_label: Label
var weapon_label: Label
var score_label: Label
var hit_marker: Label
var message_label: Label
var hint_label: Label
var channel_label: Label
var saved_label: Label
var day_label: Label
var compass_label: Label
var plate_label: Label
var plate_icon: TextureRect
var armor_bars: Array[ProgressBar] = []
var camp_label: Label
var summary_panel: ColorRect
var summary_label: Label
var message_time: float = 0.0
var damage_rect: ColorRect
var hit_time: float = 0.0
var damage_alpha: float = 0.0
var scope_view: TextureRect
var aiming: bool = false
var hint_at: int = -1000         # dernier moment où un « E : ... » était affiché
var magic_name: String = "FEU"
var cross_parts: Array = []      # la croix du viseur, cachée dans la lunette


func _ready() -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Voile rouge quand on prend un coup
	damage_rect = ColorRect.new()
	damage_rect.color = Color(0.8, 0.0, 0.0, 0.0)
	damage_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(damage_rect)
	damage_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# La lunette, en plein écran (image de l'autre Claude), sous les autres textes
	scope_view = TextureRect.new()
	scope_view.texture = load("res://assets/lunette/lunette.png")
	scope_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scope_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	scope_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope_view.visible = false
	root.add_child(scope_view)
	scope_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Viseur
	cross_parts = [_cross(root, Vector2(14, 2)), _cross(root, Vector2(2, 14))]

	hit_marker = _label(root, "X", 22)
	hit_marker.add_theme_color_override("font_color", Color(1, 0.25, 0.2))
	hit_marker.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	hit_marker.visible = false

	# Vie (bas gauche)
	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(left)
	stamina_label = _label(left, "ENDURANCE", 16)
	stamina_bar = _bar(left, Color(0.95, 0.8, 0.2), 12)
	mana_label = _label(left, "MANA 100", 16)
	mana_bar = _bar(left, Color(0.3, 0.5, 1.0), 12)
	# Les 3 couches d'armure, juste au-dessus de la vie
	var armor_row := HBoxContainer.new()
	armor_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	armor_row.add_theme_constant_override("separation", 8)
	left.add_child(armor_row)
	_label(armor_row, "ARMURE", 16)
	plate_icon = TextureRect.new()
	plate_icon.texture = load("res://assets/objets/icone_plaque_armure.png")
	plate_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plate_icon.custom_minimum_size = Vector2(30, 30)
	plate_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	armor_row.add_child(plate_icon)
	plate_label = _label(armor_row, "0 / 5", 16)
	var layers := HBoxContainer.new()
	layers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layers.add_theme_constant_override("separation", 7)
	left.add_child(layers)
	for i in range(3):
		var one := _bar(layers, Color(0.55, 0.8, 1.0), 14)
		one.custom_minimum_size.x = 82
		one.value = 0.0
		armor_bars.append(one)
	health_label = _label(left, "VIE 100", 20)
	health_bar = _bar(left, Color(0.3, 0.85, 0.35), 20)
	left.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)

	# Arme et munitions (bas droite)
	var right := VBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.grow_vertical = Control.GROW_DIRECTION_BEGIN
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(right)
	weapon_label = _label(right, "Arme", 18)
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ammo_label = _label(right, "0 / 0", 34)
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)

	# Score (haut gauche)
	var top := VBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	day_label = _label(top, "Jour 1", 22)
	day_label.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0))
	_label(top, "Mission : libérer le pays", 20).add_theme_color_override("font_color", Color(1, 0.9, 0.4))
	saved_label = _label(top, "", 18)
	camp_label = _label(top, "Camp 54 : vide", 18)
	score_label = _label(top, "Infectés éliminés : 0", 20)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 24)

	# Indication sous le viseur (exemple : « E : prendre l'arme »)
	hint_label = _label(root, "", 22)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	hint_label.position.y += 70

	# Décompte du soin du cœur
	channel_label = _label(root, "", 26)
	channel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	channel_label.add_theme_color_override("font_color", Color(1, 0.5, 0.6))
	channel_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	channel_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	channel_label.position.y += 110

	# Message en bas au centre, comme un sous-titre : il ne cache ni la liste, ni les barres, ni les munitions
	message_label = _label(root, "", 21)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_color_override("font_color", Color(1, 0.9, 0.4))
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	message_label.anchor_left = 0.5
	message_label.anchor_right = 0.5
	message_label.anchor_top = 1.0
	message_label.anchor_bottom = 1.0
	message_label.offset_left = -MESSAGE_WIDTH * 0.5
	message_label.offset_right = MESSAGE_WIDTH * 0.5
	message_label.offset_bottom = -138.0
	message_label.offset_top = -138.0
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.0, 0.0, 0.0, 0.45)
	back.set_corner_radius_all(8)
	back.content_margin_left = 14
	back.content_margin_right = 14
	back.content_margin_top = 5
	back.content_margin_bottom = 6
	message_label.add_theme_stylebox_override("normal", back)
	message_label.visible = false

	# Résumé de la journée, affiché sous la lune
	summary_panel = ColorRect.new()
	summary_panel.color = Color(0, 0, 0.05, 0.55)
	summary_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summary_panel.visible = false
	root.add_child(summary_panel)
	summary_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	summary_label = _label(summary_panel, "", 26)
	summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	summary_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 60)

	# Boussole, en haut au centre
	compass_label = _label(root, "", 18)
	compass_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	compass_label.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0))
	compass_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	compass_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 6)

	# Aide (haut droite)
	var help := _label(root, "WASD bouger · Souris viser · Clic tirer · Espace sauter\nCaps Lock courir ou marcher (2 fois : sprinter) · R recharger · 1 à 8 armes · C peinture\nClic droit viser · E magie, ou prendre / engager · X changer de magie · Q énergie · F santé\nV plaque d'armure · L livre du camp de survie (la nuit) · M carte · Échap menu · F5 sauvegarder", 14)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	help.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	help.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)


func set_aim(on: bool) -> void:
	# En visant, la mire de l'arme remplace la croix
	if on == aiming:
		return
	aiming = on
	for c in cross_parts:
		(c as Control).visible = not on


func set_magic(title: String) -> void:
	magic_name = title


func set_scope(on: bool) -> void:
	scope_view.visible = on
	for c in cross_parts:
		(c as Control).visible = not on


func _cross(parent: Control, size: Vector2) -> Control:
	var r := ColorRect.new()
	r.color = Color(1, 1, 1, 0.9)
	r.custom_minimum_size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	r.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	return r


func _bar(parent: Control, color: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(260, height)
	bar.max_value = 100.0
	bar.value = 100.0
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	return bar


func _label(parent: Control, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l


func _process(delta: float) -> void:
	if hit_time > 0.0:
		hit_time -= delta
		hit_marker.visible = hit_time > 0.0
	if message_time > 0.0:
		message_time -= delta
		if message_time <= 0.0:
			_clear_message()
	if damage_alpha > 0.0:
		damage_alpha = maxf(0.0, damage_alpha - delta)
		damage_rect.color.a = damage_alpha


func update_status(health: float, mana: float, weapon: Dictionary, reloading: bool, skin: String) -> void:
	health_bar.value = health
	health_label.text = "VIE %d" % int(ceilf(health))
	mana_bar.value = mana
	mana_label.text = "MAGIE : %s  %d  (E, X)" % [magic_name, int(mana)]
	if weapon.is_empty():
		weapon_label.text = "Aucune arme"
		ammo_label.text = "—"
		return
	weapon_label.text = "%s  [%s]  ·  %s" % [weapon["name"], weapon["era"], skin]
	if reloading:
		ammo_label.text = "Rechargement..."
	else:
		ammo_label.text = "%d / %d" % [int(weapon["ammo"]), int(weapon["reserve"])]


func set_armor(armor: float, plate: float, spare: int) -> void:
	for i in range(armor_bars.size()):
		armor_bars[i].value = clampf(armor / plate - i, 0.0, 1.0) * 100.0
	plate_label.text = "%d / 5  (V)" % spare if spare > 0 else "0 / 5"
	plate_icon.modulate.a = 1.0 if spare > 0 else 0.35


func flash_armor() -> void:
	# L'armure a tout arrêté : voile bleu au lieu de rouge
	damage_rect.color = Color(0.3, 0.6, 1.0, 0.22)
	damage_alpha = 0.22


func set_score(value: int) -> void:
	score_label.text = "Infectés éliminés : %d" % value


func set_day(text: String) -> void:
	day_label.text = text


func set_camp(text: String) -> void:
	camp_label.text = text


func show_summary(text: String) -> void:
	summary_label.text = text
	_clear_message()
	message_time = 0.0
	summary_panel.visible = true


func hide_summary() -> void:
	summary_panel.visible = false


func set_saved(text: String) -> void:
	saved_label.text = text


func set_compass(text: String) -> void:
	compass_label.text = text


func set_stamina(value: float, exhausted: bool) -> void:
	stamina_bar.value = value
	stamina_label.text = "À BOUT DE SOUFFLE" if exhausted else "ENDURANCE"


func set_hint(text: String) -> void:
	hint_label.text = text
	if text != "":
		hint_at = Time.get_ticks_msec()


func _clear_message() -> void:
	message_label.text = ""
	message_label.visible = false


func show_message(text: String) -> void:
	message_label.text = text
	message_label.visible = text != ""
	message_label.offset_top = message_label.offset_bottom      # reprend sa hauteur exacte, vers le haut
	message_time = 5.0


func show_hit() -> void:
	hit_time = 0.12
	hit_marker.visible = true


func set_channel(text: String) -> void:
	channel_label.text = text


func flash_heart() -> void:
	damage_rect.color = Color(1.0, 0.3, 0.5, 0.3)
	damage_alpha = 0.3


func flash_heal() -> void:
	damage_rect.color = Color(0.2, 0.55, 1.0, 0.25)
	damage_alpha = 0.25


func flash_damage() -> void:
	damage_rect.color = Color(0.8, 0.0, 0.0, 0.35)
	damage_alpha = 0.35
	damage_rect.color.a = damage_alpha
