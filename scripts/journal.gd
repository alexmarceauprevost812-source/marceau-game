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
const MAX_LINES := 14                # lignes de texte sur la page de droite

var page: Control
var labels: Array[Label] = []
var next_page: Label
var writing: Tween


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
	next_page.text = "Espace : tourne la page, vers l'atelier"
	next_page.visible_ratio = 0.0
	if writing != null:
		writing.kill()
	writing = create_tween()
	for i in range(labels.size()):
		labels[i].text = texts[i]
		labels[i].visible_ratio = 0.0
		writing.tween_property(labels[i], "visible_ratio", 1.0, maxf(0.1, String(texts[i]).length() / LETTERS))
	writing.tween_property(next_page, "visible_ratio", 1.0, 0.8)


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
