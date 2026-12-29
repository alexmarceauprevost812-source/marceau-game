extends Control
# Parler à quelqu'un qu'on vient de sauver : il dit merci, puis on clique sa tâche à la souris.
# La partie est arrêtée pendant qu'on choisit. Voix : assets/voix/villageois/.

const Taches := preload("res://scripts/taches.gd")
const VOICES := "res://assets/voix/villageois/"

var game: Node
var ally: CharacterBody3D
var voice: AudioStreamPlayer
var title: Label
var buttons: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	voice = AudioStreamPlayer.new()
	voice.volume_db = -2.0
	add_child(voice)
	var middle := CenterContainer.new()
	add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.anchor_left = 0.56      # la personne reste visible à gauche
	var panel := PanelContainer.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.05, 0.06, 0.08, 0.88)
	look.set_corner_radius_all(10)
	look.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", look)
	middle.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	title = Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	column.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 1
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 5)
	column.add_child(grid)
	for job in Taches.JOBS:
		var b := _button(grid, choose.bind(job))
		b.custom_minimum_size = Vector2(440, 38)
		buttons[job] = b
	_button(column, close).text = "Plus tard (Échap)"


func _button(parent: Control, action: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE      # à la souris seulement
	b.add_theme_font_size_override("font_size", 16)
	for look in [["normal", Color(0.17, 0.2, 0.25)], ["hover", Color(0.55, 0.36, 0.1)], ["pressed", Color(0.75, 0.5, 0.15)]]:
		var box := StyleBoxFlat.new()
		box.bg_color = look[1]
		box.set_corner_radius_all(5)
		box.set_content_margin_all(6)
		b.add_theme_stylebox_override(look[0], box)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func open(who: CharacterBody3D) -> void:
	ally = who
	visible = true
	title.text = "« Merci, tu m'as sauvé la vie. Dis-moi quoi faire. »\nClique sa tâche (à changer le soir, au journal)."
	var people: Node = game.get("taches")
	for job in buttons:
		(buttons[job] as Button).text = "%s (%d)  ·  %s" % [Taches.JOBS[job][0], int(people.call("count", job)), Taches.JOBS[job][1]]
	ally.call("greet")
	say("merci")
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func say(what: String) -> void:
	voice.stream = load(VOICES + "%s_%s.wav" % [String(ally.get("kind")), what])
	voice.play()


func choose(job: String) -> void:
	say(job)
	close()
	ally.call("choose", job)


func close() -> void:
	visible = false
	get_tree().paused = false
	(game.get("player") as Node).set("busy_at", Time.get_ticks_msec())
	if not get_tree().root.has_meta("test_mode"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
