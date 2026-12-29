extends Control
# Le magasin d'une base (village repris). On paye avec de la ferraille.
# A/D : changer de rayon. W/S : choisir. E : acheter. T : modifier ses armes. Échap : fermer.

# [genre, ce que c'est, nom affiché, prix]
const RAYONS := {
	"ARMES": [
		["arme", 4, "", 60], ["arme", 5, "", 90], ["arme", 1, "", 120], ["arme", 6, "", 160], ["arme", 2, "", 200], ["arme", 7, "", 280], ["arme", 3, "", 300],
	],
	"MUNITIONS": [
		["remplir", "", "Remplir tous mes chargeurs", 15],
		["chargeur_plein", "", "Un chargeur plein de plus (arme en main)", 25],
	],
	"MODIFICATIONS": [
		["mod", "viseur", "Viseur (arme en main)", 40], ["mod", "poignee", "Poignée (arme en main)", 40],
		["mod", "silencieux", "Silencieux (arme en main)", 50], ["mod", "chargeur", "Chargeur long (arme en main)", 60],
		["mod", "mag_court", "Chargeur court", 40],
		["mod", "piece_ressort_2", "Ressort bleu", 70], ["mod", "piece_culasse_2", "Culasse bleue", 70],
		["mod", "piece_canon_2", "Canon bleu", 70], ["mod", "piece_detente_2", "Détente bleue", 70], ["mod", "piece_crosse_2", "Crosse bleue", 70],
		["mod", "piece_ressort_3", "Ressort rouge", 150], ["mod", "piece_culasse_3", "Culasse rouge", 150],
		["mod", "piece_canon_3", "Canon rouge", 150], ["mod", "piece_detente_3", "Détente rouge", 150], ["mod", "piece_crosse_3", "Crosse rouge", 150],
	],
	"PEINTURES": [
		["mod", "peinture_2", "Canne de peinture désert", 30], ["mod", "peinture_3", "Canne de peinture or", 80],
		["mod", "peinture_4", "Canne de peinture néon", 50], ["mod", "sapin", "Camouflage sapin", 30],
		["mod", "peinture_6", "Camouflage neige", 40], ["mod", "peinture_7", "Camouflage orange", 40],
	],
	"PROTECTION": [
		["mod", "plaque_1", "Une plaque d'armure", 20], ["mod", "plaque_3", "Trois plaques d'armure", 50],
	],
	# Le travail et la construction. Le 5e élément est ce qu'il faut en plus de la ferraille.
	"OUTILS": [
		["outil", "hache", "Hache de bûcheron, avec sa canne de peinture", 20],
		["outil", "pioche", "Pioche de mineur", 25],
	],
	"DÉFENSES": [
		["defense", "sacs", "Sacs de sable", 0, {"fer": 3}],
		["defense", "barricade", "Barricade de pieux", 0, {"bois": 4, "fer": 4}],
		["defense", "palissade", "Palissade avec sa porte", 0, {"bois": 16, "fer": 8}],
		["defense", "tour", "Tour de guet", 0, {"bois": 12, "fer": 6}],
		["defense", "tireur", "Tour de tireur (donne la tâche le soir, au journal)", 0, {"bois": 10, "fer": 3}],
	],
	"FERME": [
		["ferme", "grange", "Grange (la ferme rapporte plus)", 0, {"bois": 30}],
		["ferme", "poulailler", "Poulailler et 3 poules : des œufs", 20, {"bois": 10}],
		["ferme", "enclos", "Enclos et 2 cochons : de la viande", 30, {"bois": 12}],
		["ferme", "vache", "Une vache : lait et viande (4 au maximum)", 40],
	],
}
const CAMP_ONLY := ["FERME"]                              # rayons du chantier du Camp 54 seulement
const CAMP_LIST := ["OUTILS", "FERME", "DÉFENSES"]        # tout ce que vend le chantier

var game: Node
var player: Node3D
var rayon: int = 0
var village: int = -1         # village du magasin ; -1 = le chantier du Camp 54
var selected: int = 0
var cooldown: float = 0.0
var note: String = ""
var hidden_hud: Array = []    # textes du jeu cachés pendant les achats
var text: RichTextLabel


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := ColorRect.new()
	panel.color = Color(0.03, 0.04, 0.05, 0.9)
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
	text.offset_top = 18
	text.offset_right = -14
	text.add_theme_font_size_override("normal_font_size", 18)
	text.add_theme_font_size_override("bold_font_size", 19)
	add_child(text)


func _process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)


func names() -> Array:
	# Les rayons de l'endroit où on est
	if village < 0:
		return CAMP_LIST
	return RAYONS.keys().filter(func(k: String) -> bool: return not CAMP_ONLY.has(k))


func items() -> Array:
	var list: Array = RAYONS[names()[rayon]]
	if village < 0:      # les tours de tireurs entourent les villages, pas le camp
		return list.filter(func(i: Array) -> bool: return i[1] != "tireur")
	return list


func open(where: int = 0) -> void:
	if visible or not bool(player.get("has_weapon")):
		return
	visible = true
	village = where
	rayon = mini(rayon, names().size() - 1)
	selected = 0
	note = "Bienvenue, soldat. Prends ce qu'il te faut."
	cooldown = 0.3
	player.set("frozen", true)
	hidden_hud.clear()
	for c in get_parent().get_children():
		if c != self and c is Control and (c as Control).visible:
			(c as Control).visible = false
			hidden_hud.append(c)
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
	player.set("frozen", false)
	player.call("_refresh_hud")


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
	elif event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("workbench") and village >= 0:
		# Du comptoir à l'établi, sans ressortir
		close()
		game.call("open_bench")
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		if cooldown <= 0.0:
			buy()
	else:
		return
	get_viewport().set_input_as_handled()


func move(step: int) -> void:
	selected = posmod(selected + step, items().size())
	_refresh()


func change(step: int) -> void:
	rayon = posmod(rayon + step, names().size())
	selected = 0
	_refresh()


func owned(item: Array) -> bool:
	# Vrai si le joueur a déjà cet article
	if item[0] == "arme":
		return bool((player.get("weapons") as Array)[int(item[1])]["owned"])
	if item[0] == "outil":
		return bool((game.get("travail") as Node).call("has_tool", String(item[1])))
	if item[0] == "defense" or item[0] == "ferme":
		return bool((game.get("batir") as Node).call("has_built", String(item[0]), String(item[1]), village))
	if item[0] != "mod":
		return false
	var kind := String(item[1])
	if kind.begins_with("piece_"):
		var bits := kind.split("_")
		return ((player.get("piece_stock") as Dictionary)[bits[1]] as Array).has(int(bits[2]))
	if kind.begins_with("plaque"):
		return false
	if kind == "mag_court":
		return (player.get("mag_stock") as Array).has("court")
	if kind == "sapin" or kind.begins_with("peinture_"):
		var skin := 5 if kind == "sapin" else int(kind.trim_prefix("peinture_"))
		return (player.get("unlocked_skins") as Array).has(skin)
	return (_weapon()["mod_kinds"] as Array).has(kind)


func _weapon() -> Dictionary:
	return (player.get("weapons") as Array)[int(player.get("current"))]


func buy() -> bool:
	# On ne paye que si l'achat a vraiment marché
	var item: Array = items()[selected]
	var price := int(item[3])
	var refusal := ""
	if owned(item):
		refusal = "Tu as déjà cet article."
	elif int(game.get("ferraille")) < price:
		refusal = "Il te manque %d de ferraille." % (price - int(game.get("ferraille")))
	elif lacking(item) != "":
		refusal = "Il te manque %s." % lacking(item)
	else:
		match String(item[0]):
			"arme":
				game.call("buy_weapon", int(item[1]))
			"outil":
				(game.get("travail") as Node).call("add_tool", String(item[1]))
			"defense", "ferme":
				refusal = String((game.get("batir") as Node).call("build", String(item[0]), String(item[1]), village))
			"remplir":
				if int(player.call("fill_magazines")) == 0:
					refusal = "Tes chargeurs sont déjà pleins."
			"chargeur_plein":
				(_weapon()["mags"] as Array).append(int(_weapon()["mag"]))
				player.call("_refresh_hud")
			_:
				refusal = String(player.call("apply_mod", String(item[1])))
	if refusal != "":
		note = refusal
		_refresh()
		return false
	game.set("ferraille", int(game.get("ferraille")) - price)
	for what in need(item):
		(game.get("travail") as Node).call("spend", what, int(need(item)[what]))
	game.call("_refresh_campaign")
	note = "Acheté : %s." % label(item)
	if str(item[1]).begins_with("piece_") or str(item[1]) == "mag_court":
		note += " Appuie sur T pour la monter."
	_refresh()
	return true


func need(item: Array) -> Dictionary:
	# Bois et fer demandés, en plus de la ferraille
	return item[4] if item.size() > 4 else {}


func lacking(item: Array) -> String:
	var work := game.get("travail") as Node
	var out: Array[String] = []
	for what in need(item):
		var gap := int(need(item)[what]) - int(work.get(what))
		if gap > 0:
			out.append("%d %s" % [gap, "de fer" if what == "fer" else "planches"])
	return " et ".join(PackedStringArray(out))


func cost_text(item: Array) -> String:
	var out: Array[String] = []
	if int(item[3]) > 0:
		out.append("%d ferraille" % int(item[3]) if need(item).size() > 0 else str(int(item[3])))
	for what in need(item):
		out.append("%d %s" % [int(need(item)[what]), "fer" if what == "fer" else "planches"])
	return " + ".join(PackedStringArray(out))


func label(item: Array) -> String:
	if item[0] == "arme":
		var w: Dictionary = (player.get("weapons") as Array)[int(item[1])]
		return "%s (%s)" % [w["name"], w["era"]]
	return String(item[2])


func _refresh() -> void:
	var money := int(game.get("ferraille"))
	var work := game.get("travail") as Node
	var out := "[b]%s[/b]      [color=#ffd24a]Ferraille : %d   ·   Planches : %d   ·   Fer : %d[/color]\n" % ["CHANTIER DU CAMP 54" if village < 0 else "MAGASIN DE LA BASE", money, int(work.get("bois")), int(work.get("fer"))]
	out += "[color=#9aa4ad]A/D : rayon   ·   W/S : choisir   ·   E : acheter%s   ·   Échap : fermer[/color]\n\n" % ("" if village < 0 else "   ·   T : modifier")
	var titles := names()
	for i in range(titles.size()):
		out += "[b][color=#ffffff][%s][/color][/b]  " % titles[i] if i == rayon else "[color=#7b848c]%s[/color]  " % titles[i]
	out += "\n\n"
	var list := items()
	for i in range(list.size()):
		var item: Array = list[i]
		var mark := "[color=#ffd24a]►[/color] " if i == selected else "    "
		if owned(item):
			out += "%s[color=#565b61]%s   déjà à toi[/color]\n" % [mark, label(item)]
		else:
			var color := "#4be36a" if money >= int(item[3]) and lacking(item) == "" else "#ff5a4d"
			out += "%s%s   [color=%s]%s[/color]\n" % [mark, label(item), color, cost_text(item)]
	var under := "Arme en main : %s" % _weapon()["name"]
	if ["OUTILS", "DÉFENSES", "FERME"].has(titles[rayon]):
		under = String((game.get("batir") as Node).call("summary", village))
	out += "\n[color=#9aa4ad]%s[/color]\n[color=#ffe27a]%s[/color]" % [under, note]
	text.text = out
