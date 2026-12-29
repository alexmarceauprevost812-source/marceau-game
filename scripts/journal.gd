extends Control
# Le journal du soir : le rapport de la journée s'écrit à la main, lettre par lettre.
# Une touche montre tout d'un coup ; la suivante tourne la page (voir soir.gd).
# Mesures des pages : references/journal_atelier/LISEZ_MOI_CLAUDE_CODE.md

const PAGE := Vector2(1344, 768)     # taille de l'image
const FIRST_LINE := 118.0            # première ligne du papier, puis une tous les 25,05
const LINE := 25.05
const INK := Color(0.15, 0.16, 0.31)
const RED_INK := Color(0.66, 0.25, 0.1)
const LETTERS := 25.0                # lettres écrites par seconde
const Taches := preload("res://scripts/taches.gd")
const PER_PAGE := 10                 # personnes par page, dans la liste des tâches
const MAX_LINES := 14                # lignes de texte sur la page de droite

var page: Control
var labels: Array[Label] = []
var next_page: Label
var writing: Tween
var people: Node                     # taches.gd
var sheet: Control                   # la double page « Qui fait quoi ? »
var first: int = 0                   # première personne montrée
var note: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	page = Control.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.size = PAGE
	add_child(page)
	var back := TextureRect.new()
	back.texture = load("res://assets/journal/journal_fond.png")
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(back)
	labels = [_ink(262, 640, 2, 46), _ink(262, 640, 4, 29), _ink(712, 1110, 2, 46), _ink(712, 1110, 4, 29)]
	next_page = _ink(712, 1110, 19, 29)
	next_page.add_theme_color_override("font_color", RED_INK)
	next_page.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sheet = Control.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.visible = false
	page.add_child(sheet)
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	# L'image couvre tout l'écran, sans être déformée
	var k := maxf(size.x / PAGE.x, size.y / PAGE.y)
	page.scale = Vector2.ONE * k
	page.position = (size - PAGE * k) * 0.5


func _ink(left: float, right: float, line: int, font_size: int) -> Label:
	# Un texte dont le bas des lettres tombe sur la ligne « line » du papier
	var font := load("res://assets/journal/Caveat-700.ttf") as FontFile
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", INK)
	l.add_theme_constant_override("line_spacing", int(round(LINE - font.get_height(font_size))))
	l.position = Vector2(left, FIRST_LINE + LINE * line - font.get_ascent(font_size) - 2.0)
	l.size = Vector2(right - left, 30)
	page.add_child(l)
	return l


func write(report: Dictionary) -> void:
	var texts := [String(report["titre"]), String(report["jour"]), "Trouvé aujourd'hui", _found_text(report)]
	show_people(false)
	next_page.text = "Espace : tourne la page, vers " + ("l'atelier" if (people.get("people") as Array).is_empty() else "les gens")
	next_page.visible_ratio = 0.0
	if writing != null:
		writing.kill()
	writing = create_tween()
	for i in range(labels.size()):
		labels[i].text = texts[i]
		labels[i].visible_ratio = 0.0
		writing.tween_property(labels[i], "visible_ratio", 1.0, maxf(0.1, String(texts[i]).length() / LETTERS))
	writing.tween_property(next_page, "visible_ratio", 1.0, 0.8)


# ---------------------------------------------------------------- qui fait quoi (à la souris)

func turn_page() -> bool:
	# Passe à la liste des gens. Faux si on y est déjà, ou s'il n'y a personne.
	if sheet.visible or (people.get("people") as Array).is_empty():
		return false
	first = 0
	note = ""
	show_people(true)
	return true


func turn_back() -> void:
	show_people(false)


func show_people(on: bool) -> void:
	sheet.visible = on
	for l in labels:
		l.visible = not on
	next_page.text = "Espace : tourne la page, vers l'atelier"
	if on:
		_fill_sheet()


func _word(text: String, left: float, right: float, line: float, font_size: int = 29, centered: bool = false) -> void:
	var font := load("res://assets/journal/Caveat-700.ttf") as FontFile
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", INK)
	l.position = Vector2(left, FIRST_LINE + LINE * line - font.get_ascent(font_size) - 2.0)
	l.size = Vector2(right - left, 30)
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sheet.add_child(l)


func _key(text: String, left: float, width: float, line: float, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", load("res://assets/journal/Caveat-700.ttf") as FontFile)
	b.add_theme_font_size_override("font_size", 32)
	b.add_theme_color_override("font_color", RED_INK)
	b.add_theme_color_override("font_hover_color", Color(0.9, 0.35, 0.1))
	b.position = Vector2(left, FIRST_LINE + LINE * (line - 1.0) - 12.0)
	b.size = Vector2(width, 34)
	b.pressed.connect(func() -> void:
		action.call()
		_fill_sheet())
	sheet.add_child(b)


func _fill_sheet() -> void:
	for c in sheet.get_children():
		c.queue_free()
	# À gauche : combien de monde par tâche
	_word("Combien par tâche ?", 262, 640, 2, 42)
	var line := 3.7
	for job in Taches.JOBS:
		_word(String(Taches.JOBS[job][0]), 262, 460, line)
		_word(str(people.call("count", job)), 510, 560, line, 29, true)
		if job != "refugie":
			_key("-", 470, 40, line, func() -> void:
				note = ""
				people.call("less", job))
			_key("+", 560, 40, line, func() -> void:
				note = "" if bool(people.call("more", job)) else "Plus personne à l'abri : change quelqu'un à droite.")
		line += 1.3
	_word(note, 262, 640, 18.4, 23)
	# À droite : chaque personne et sa tâche
	_word("Qui fait quoi ?", 712, 1110, 2, 42)
	var all: Array = people.get("people")
	first = clampi(first, 0, maxi(0, (all.size() - 1) / PER_PAGE * PER_PAGE))
	line = 3.7
	for p in all.slice(first, first + PER_PAGE):
		_word(String(p["name"]), 712, 860, line)
		var small := String(p["kind"]) == "enfant"
		_word("à l'abri (enfant)" if small else String(Taches.JOBS[p["job"]][0]), 900, 1070, line, 29, true)
		if not small:
			var id := int(p["id"])
			_key("<", 866, 34, line, func() -> void: people.call("turn_job", id, -1))
			_key(">", 1070, 34, line, func() -> void: people.call("turn_job", id, 1))
		line += 1.3
	if all.size() > PER_PAGE:
		var last := first + PER_PAGE >= all.size()
		_key("%d à %d sur %d : voir la suite" % [first + 1, mini(first + PER_PAGE, all.size()), all.size()], 712, 398, 17.2, func() -> void:
			first = 0 if last else first + PER_PAGE)


func finish() -> bool:
	# Montre tout d'un coup. Faux si tout était déjà écrit.
	if writing == null or not writing.is_running():
		return false
	writing.kill()
	for l in labels:
		l.visible_ratio = 1.0
	next_page.visible_ratio = 1.0
	return true


static func count_same(names: Array) -> Array[String]:
	# ["plaque d'armure", "plaque d'armure"] devient ["2 plaques d'armure"]
	var out: Array[String] = []
	var seen: Array = []
	for n in names:
		if seen.has(n):
			continue
		seen.append(n)
		var many := names.count(n)
		if many == 1:
			out.append(String(n))
		else:
			var words := String(n).split(" ", true, 1)
			var first := words[0] if words[0].ends_with("s") else words[0] + "s"
			if words.size() > 1 and String(n).begins_with("chargeur "):
				words[1] = words[1] + "s"
			out.append("%d %s%s" % [many, first, " " + words[1] if words.size() > 1 else ""])
	return out


func _found_text(report: Dictionary) -> String:
	var found: Dictionary = report["trouve"]
	var groups: Array = []
	for info in [["coffres", "Dans les coffres :"], ["soldats", "Sur les soldats :"], ["ailleurs", "Sur mon chemin :"]]:
		var list := count_same(found[info[0]])
		if not list.is_empty():
			groups.append([info[1], list])
	var tomorrow := String(report["demain"])
	if groups.is_empty():
		return "Rien aujourd'hui.\nDemain, je fouille mieux." + ("" if tomorrow == "" else "\n\nDemain : %s." % tomorrow)
	# Place pour les objets : la page moins les titres, les lignes vides et « Demain »
	var room := MAX_LINES - groups.size() * 2 + 1 - (2 if tomorrow != "" else 0)
	var each := maxi(1, room / groups.size())
	var spare := room
	for g in groups:
		spare -= mini((g[1] as Array).size(), each)
	var lines: Array[String] = []
	for g in groups:
		if not lines.is_empty():
			lines.append("")
		lines.append(g[0])
		var list: Array = g[1]
		var can := mini(list.size(), each + spare)
		spare -= maxi(0, can - each)
		for i in range(can):
			if i == can - 1 and can < list.size():
				lines.append("   - et %d autres choses" % (list.size() - can + 1))
			else:
				lines.append("   - " + String(list[i]))
	if tomorrow != "":
		lines.append_array(["", "Demain : %s." % tomorrow])
	return "\n".join(PackedStringArray(lines))
