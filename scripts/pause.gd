extends Control
# Le menu Échap (demandé par Alex) : sauvegarder quand on veut, reprendre ou quitter.
# La partie est arrêtée tant qu'il est ouvert.

var game: Node
var note: Label
var buttons: Array[Button] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.04, 0.78)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	middle.add_child(column)
	var title := Label.new()
	title.text = "PAUSE"
	title.add_theme_font_size_override("font_size", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_button(column, "Reprendre", close)
	_button(column, "Sauvegarder la partie", save)
	_button(column, "Sauvegarder et quitter", func() -> void:
		if save():
			get_tree().quit())
	note = Label.new()
	note.custom_minimum_size = Vector2(520, 60)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 19)
	note.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	column.add_child(note)


func _button(column: Control, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(380, 54)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 23)
	b.pressed.connect(action)
	column.add_child(b)
	buttons.append(b)


func open() -> void:
	visible = true
	note.text = "Jour %d, %s.   Flèches ou souris, puis Entrée." % [int(game.get("day")), String(game.call("game_time"))]
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	buttons[0].grab_focus()


func close() -> void:
	visible = false
	get_tree().paused = false
	if not get_tree().root.has_meta("test_mode"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func save() -> bool:
	var refusal := String(game.call("save_now"))
	note.text = "Partie sauvegardée. Tu reprendras ici même." if refusal == "" else refusal
	return refusal == ""


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
