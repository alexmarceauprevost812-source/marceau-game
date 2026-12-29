extends Node3D
# Bâtir (règles d'Alex) : réparer les maisons des villages repris, poser des défenses,
# monter la ferme du Camp 54. La nuit, un village bâti se défend tout seul ; le journal le raconte.
# Modèles de l'autre Claude dans assets/travail/, collisions dans village.json.

const CowModel := preload("res://assets/travail/vache.glb")
const PigModel := preload("res://assets/travail/cochon.glb")
const HenModel := preload("res://assets/travail/poule.glb")
const FarmModel := preload("res://assets/travail/ferme.glb")
const DefenseModel := preload("res://assets/travail/defenses_village.glb")
const Travail := preload("res://scripts/travail.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Sons := preload("res://scripts/sons.gd")
const Villageois := preload("res://scripts/villageois.gd")
const TowerModel := preload("res://assets/travail/tour_sniper.glb")
const TowerGun := preload("res://assets/armes/arme_2027_fusil_precision.glb")

const HOUSE_COST := 18               # planches : cinq arbres pour les portes et les fenêtres (Alex)
const PEOPLE := 4                    # habitants par maison réparée
const MAX_COWS := 4
const STRENGTH := {"sacs": 2, "barricade": 2, "palissade": 4, "tour": 4, "tireur": 2}
# Six tours de tireurs autour du village, à 60 m, sans barrer les quatre routes
const TOWERS: Array[Vector3] = [Vector3(30, 0, -52), Vector3(-30, 0, 52), Vector3(56, 0, 21), Vector3(-56, 0, -21), Vector3(-30, 0, -52), Vector3(30, 0, 52)]
const SHOT_RANGE := 75.0
const SHOT_WAIT := 2.6
const SHOT := 60
const CROWD := 8                     # réfugiés qu'on voit se promener au Camp 54
const INCOME := {"poulailler": 5, "enclos": 8, "vache": 6}   # ferraille chaque matin, vendu au magasin
# Où se pose chaque défense, par rapport à l'entrée nord du village
const PLACES := {"sacs": Vector3(-6.5, 0, 6.5), "barricade": Vector3(14.5, 0, 1.0), "palissade": Vector3.ZERO, "tour": Vector3(12.0, 0, 5.0)}

var game: Node
var world: Node3D
var player: CharacterBody3D
var hud: Node
var work: Node3D                     # travail.gd
var plan: Dictionary = {}            # village.json
var repaired: Array[int] = []        # numéros des maisons réparées
var built: Dictionary = {}           # numéro du village (-1 = Camp 54) -> défenses bâties
var farm_built: Array[String] = []
var cows: int = 0
var farm: Node3D
var farm_blocks: Dictionary = {}     # nom de la collision -> CollisionShape3D
var gates: Array[Dictionary] = []    # {"pos", "anim", "clip", "block", "open"} : s'ouvrent quand on approche
var animals: Array[Dictionary] = []
var night_lines: Array[String] = []
var busy: bool = false
var towers: Array[Dictionary] = []   # {"node", "foot", "top", "gun", "wait"}
var people: Array[Node3D] = []       # les gens du village
var camp_people: Array[Node3D] = []
var camp_ids: Array = []             # à qui sont ces personnages (taches.gd)
var second: float = 0.0
var manned: int = 0                  # tours où il y a un tireur


func _ready() -> void:
	world = game.get("world")
	player = game.get("player")
	hud = game.get("hud")
	work = game.get("travail")
	plan = JSON.parse_string(FileAccess.get_file_as_string("res://assets/travail/village.json"))["fichiers"]
	_prepare_farm()


static func _vec(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _block(parent: Node3D, c: Dictionary, shift: Vector3) -> CollisionShape3D:
	var body := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = _vec(c["taille"])
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = _vec(c["centre"]) + shift
	body.add_child(cs)
	parent.add_child(body)
	return cs


# ---------------------------------------------------------------- maisons

func offer() -> bool:
	# L'échelle d'une tour de tireur
	for t in towers:
		var up := player.global_position.y < 3.0
		var at: Vector3 = t["foot"] if up else t["top"]
		if at.distance_to(player.global_position - Vector3(0, 0.9, 0)) < 1.7:
			hud.call("set_hint", "E : monter dans la tour" if up else "E : descendre de la tour")
			if Input.is_action_just_pressed("interact"):
				player.global_position = (t["top"] if up else t["foot"]) + Vector3(0, 1.0, 0)
				player.velocity = Vector3.ZERO
			return true
	# Devant une maison d'un village repris : son état, et la réparation
	var i := house_near(player.global_position)
	if i < 0 or busy:
		return false
	if repaired.has(i):
		return false
	hud.call("set_hint", "Maison abandonnée   ·   E : la réparer (%d planches, tu en as %d)" % [HOUSE_COST, int(work.get("bois"))])
	if Input.is_action_just_pressed("interact"):
		if int(work.get("bois")) < HOUSE_COST:
			hud.call("show_message", "Il te manque %d planches. Va bûcher autour du village." % (HOUSE_COST - int(work.get("bois"))))
		else:
			_repair(i)
	return true


func house_near(p: Vector3) -> int:
	var houses: Array = world.get("houses")
	var state: Array = game.get("village_state")
	for i in range(houses.size()):
		if int(state[int(houses[i]["village"])]) == 2 and Vector2(houses[i]["pos"].x - p.x, houses[i]["pos"].z - p.z).length() < 2.2:
			return i
	return -1


func _repair(i: int) -> void:
	busy = true
	work.call("spend", "bois", HOUSE_COST)
	# Quelqu'un du village vient clouer : deux coups par tour d'animation, à 0,21 s et 0,75 s
	var house: Dictionary = (world.get("houses") as Array)[i]
	var toward := (house["door"] as Node3D).global_position - (house["pos"] as Vector3)
	toward.y = 0.0
	toward = toward.normalized()
	var helper := _villager(i % 2 == 0)
	helper.global_position = (house["pos"] as Vector3) + toward * 0.45 + Vector3(toward.z, 0.4, -toward.x) * 0.9
	helper.rotation.y = atan2(toward.x, toward.z)
	helper.call("hold", "arme", Travail.piece("outils_travail", "marteau"))
	helper.call("play", "marteler")
	var hammer := Sons.speaker(helper, 2.0)
	hammer.stream = Sfx.click(0.12, 260.0)
	for k in range(4):
		await work.call("_seconds", 0.21)
		hammer.play()
		await work.call("_seconds", 0.54)
		hammer.play()
		await work.call("_seconds", 0.33)
	helper.queue_free()
	_show_repaired(i)
	repaired.append(i)
	busy = false
	var v := int((world.get("houses") as Array)[i]["village"])
	game.call("_add_xp", 25)
	hud.call("show_message", "Maison réparée ! Une famille s'y installe.\n%s" % summary(v))


func _show_repaired(i: int) -> void:
	# Plus de planches, une porte repeinte, et de la lumière aux fenêtres
	var house: Dictionary = (world.get("houses") as Array)[i]
	(house["boards"] as Node3D).visible = false
	var paint := [Color(0.15, 0.35, 0.55), Color(0.55, 0.12, 0.1), Color(0.16, 0.4, 0.24), Color(0.75, 0.55, 0.15)]
	(house["door"] as MeshInstance3D).material_override = world.call("mat", paint[i % paint.size()], 0.6)
	_settle(i)
	for w in (house["windows"] as Array):
		(w as MeshInstance3D).material_override = world.call("mat", Color(0.95, 0.8, 0.45), 0.3, 0.0, 0.9)


func _villager(is_woman: bool) -> Node3D:
	var v := Villageois.new()
	v.set("player", player)
	v.set("woman", is_woman)
	add_child(v)
	return v


func _settle(i: int) -> void:
	# Quelqu'un habite la maison et se promène devant
	var v := _villager(i % 2 == 1)
	var house: Dictionary = (world.get("houses") as Array)[i]
	var out := (house["pos"] as Vector3) - (house["door"] as Node3D).global_position
	out.y = 0.0
	v.position = (house["pos"] as Vector3) + out.normalized() * 2.4      # devant la galerie, sur le gazon
	v.position.y = 0.0
	v.set("home", v.position)
	people.append(v)


func _camp_crowd() -> void:
	# Les réfugiés du Camp 54, près du chantier
	var here: Array = ((game.get("taches") as Node).call("at_camp") as Array).slice(0, CROWD)
	var ids := here.map(func(p: Dictionary) -> int: return int(p["id"]))
	if ids == camp_ids:
		return
	camp_ids = ids
	for v in camp_people:
		v.queue_free()
	camp_people.clear()
	for k in range(here.size()):
		var v := _villager(String(here[k]["kind"]) == "femme")
		v.position = Vector3(-13.0 - (k / 2) * 2.0, 0, 27.0 + (k % 2) * 2.5)
		v.set("home", v.position)
		camp_people.append(v)


func next_house() -> int:
	# La prochaine maison à réparer dans un village repris, -1 s'il n'y en a plus
	var houses: Array = world.get("houses")
	for i in range(houses.size()):
		if int((game.get("village_state") as Array)[int(houses[i]["village"])]) == 2 and not repaired.has(i):
			return i
	return -1


func finish_house(i: int) -> void:
	_show_repaired(i)
	repaired.append(i)


func _man_towers() -> void:
	# Une tour ne tire que si quelqu'un a la tâche « tireur d'élite »
	manned = mini(int((game.get("taches") as Node).call("count", "tireur")), towers.size())
	for k in range(towers.size()):
		(towers[k]["guard"] as Node3D).visible = k < manned
		(towers[k]["gun"] as Node3D).visible = k < manned


func houses_done(village: int) -> int:
	var n := 0
	for i in repaired:
		if int((world.get("houses") as Array)[i]["village"]) == village:
			n += 1
	return n


func houses_in(village: int) -> int:
	return (world.get("houses") as Array).filter(func(h: Dictionary) -> bool: return int(h["village"]) == village).size()


func summary(village: int) -> String:
	if village < 0:
		return "Ferme : %s   ·   Vaches : %d   ·   Champs fermés : %d" % ["rien encore" if farm_built.is_empty() else ", ".join(PackedStringArray(farm_built)), cows, (work.get("fields") as Array).size()]
	var n := houses_done(village)
	return "Maisons réparées : %d sur %d   ·   Habitants : %d   ·   Défense : %d" % [n, houses_in(village), n * PEOPLE, strength(village)]


# ---------------------------------------------------------------- ce que vend le magasin

func has_built(kind: String, what: String, village: int) -> bool:
	if what == "tireur":
		return (built.get(village, []) as Array).count(what) >= TOWERS.size()
	if kind == "defense":
		return (built.get(village, []) as Array).has(what)
	return cows >= MAX_COWS if what == "vache" else farm_built.has(what)


func build(kind: String, what: String, village: int) -> String:
	# Renvoie la raison si on ne peut pas bâtir
	if kind == "defense":
		_raise(what, village)
		return ""
	if what == "vache":
		if (work.get("fields") as Array).is_empty():
			return "Il faut d'abord un champ fermé : coupe des sapins à 4 pieds, ou plante des piquets."
		cows += 1
		_add_cow()
		return ""
	_open_farm(what)
	return ""


# ---------------------------------------------------------------- défenses

func entrance(village: int) -> Vector3:
	if village < 0:
		return Vector3(0, 0, 20)
	var c: Vector3 = (world.get("VILLAGES") as Array)[village]["center"]
	var on_road: Vector3 = world.call("nearest_road_point", c + Vector3(0, 0, -59))
	return Vector3(on_road.x, 0, c.z - 59.0)


func _raise(what: String, village: int) -> void:
	if not built.has(village):
		built[village] = []
	(built[village] as Array).append(what)
	if what == "tireur":
		_raise_tower(village, (built[village] as Array).count(what) - 1)
		return
	var g := Node3D.new()
	g.position = entrance(village) + (PLACES[what] as Vector3)
	g.rotation.y = PI       # le dehors est au nord
	add_child(g)
	var node: String = {"sacs": "sacs_de_sable", "barricade": "barricade", "palissade": "palissade_porte", "tour": "tour_de_guet"}[what]
	var boxes: Array = plan["defenses_village.glb"]["collisions"]
	if what == "palissade":
		# La porte au milieu de la route, deux travées de chaque côté
		var model := DefenseModel.instantiate()
		for n in model.get_child(0).get_children() if model.get_child(0).get_child_count() > 0 else model.get_children():
			if n is Node3D and String(n.name) != node:
				(n as Node3D).visible = false
		(model as Node3D).position = Vector3(-6, 0, 0)
		g.add_child(model)
		var leaf: CollisionShape3D = null
		for c in boxes:
			if String(c["nom"]).begins_with("porte"):
				var cs := _block(g, c, Vector3(-6, 0, 0))
				if bool(c["mobile"]):
					leaf = cs
			elif String(c["nom"]) == "palissade_4m":
				for x in [-8.0, -4.0, 4.0, 8.0]:
					var wall := Travail.piece("defenses_village", "palissade_4m")
					wall.position.x = float(x)
					g.add_child(wall)
					_block(g, c, Vector3(float(x), 0, 0))
		gates.append({"pos": g.position, "anim": model.get_node("AnimationPlayer"), "clip": "ouvrir_porte", "block": leaf, "open": false})
		return
	g.add_child(Travail.piece("defenses_village", node))
	var origin: Vector3 = {"sacs": Vector3(6, 0, 5), "barricade": Vector3(0, 0, 5), "tour": Vector3(-7, 0, 0)}[what]
	for c in boxes:
		if String(c["nom"]).begins_with("tour" if what == "tour" else node):
			_block(g, c, -origin)


func _raise_tower(village: int, k: int) -> void:
	# Une tour de tireur, le balcon vers dehors, et son tireur dans la cabane
	var spots: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/travail/tour_sniper.json"))
	var g := Node3D.new()
	g.position = ((world.get("VILLAGES") as Array)[village]["center"] as Vector3) + TOWERS[k]
	g.rotation.y = atan2(TOWERS[k].x, TOWERS[k].z)
	add_child(g)
	g.add_child(TowerModel.instantiate())
	for c in spots["collisions"]:
		_block(g, c, Vector3.ZERO)
	var marks: Dictionary = spots["reperes"]
	var guard := _villager(k % 2 == 1)
	guard.reparent(g, false)
	guard.position = _vec(marks["tireur_au_balcon"]) + Vector3(0, 0, -0.1)
	var gun := TowerGun.instantiate() as Node3D
	g.add_child(gun)
	gun.position = guard.position + Vector3(-0.12, 1.32, 0.34)
	gun.rotation.y = PI
	var voice := Sons.speaker(g, 4.0, 160.0)
	voice.position.y = 6.0
	voice.stream = Sfx.gunshot(0.5, 70.0, 0.6)
	towers.append({"village": village, "node": g, "guard": guard, "gun": gun, "voice": voice, "wait": randf() * SHOT_WAIT,
		"foot": g.to_global(_vec(marks["pied_de_l_echelle"])), "top": g.to_global(_vec(marks["haut_de_l_echelle"]))})


func _keep_watch(delta: float) -> void:
	# Les tireurs protègent le village : l'ennemi le plus proche qu'ils voient
	for t in towers.slice(0, manned):
		t["wait"] = float(t["wait"]) - delta
		if float(t["wait"]) > 0.0:
			continue
		t["wait"] = 0.5
		var from: Vector3 = (t["gun"] as Node3D).global_position
		if from.distance_to(player.global_position) > 180.0 or bool(game.get("resting")):
			continue
		var best: Node3D = null
		var limit := SHOT_RANGE
		for e in get_tree().get_nodes_in_group("enemies"):
			var enemy := e as Node3D
			var d := from.distance_to(enemy.global_position)
			if d < limit:
				var ray := PhysicsRayQueryParameters3D.create(from, enemy.global_position + Vector3(0, 0.3, 0))
				var hit := get_world_3d().direct_space_state.intersect_ray(ray)
				if not hit.is_empty() and hit["collider"] == enemy:
					best = enemy
					limit = d
		if best == null:
			continue
		t["wait"] = SHOT_WAIT
		var guard := t["guard"] as Node3D
		var way := best.global_position - guard.global_position
		guard.global_rotation.y = atan2(way.x, way.z)
		var gun := t["gun"] as Node3D
		gun.global_position = guard.global_position + Vector3(0, 1.32, 0) + guard.global_transform.basis.orthonormalized() * Vector3(-0.12, 0, 0.34)
		gun.look_at(best.global_position + Vector3(0, 0.3, 0), Vector3.UP)
		(t["voice"] as AudioStreamPlayer3D).play()
		player.call("_spawn_tracer", gun.global_position, best.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.85, 0.5))
		best.call("take_damage", SHOT)


func strength(village: int) -> int:
	# Ce que valent les défenses et les habitants quand l'ennemi arrive
	var sum := mini(houses_done(village), 6)
	for what in (built.get(village, []) as Array):
		sum += int(STRENGTH[what])
	# Une tour vide aide moins ; les gardes se partagent entre les villages
	var empty := 0
	for n in range(manned, towers.size()):
		if int(towers[n]["village"]) == village:
			empty += 1
	return sum - empty + int((game.get("taches") as Node).call("guards_for", village))


func night(sure: bool = false) -> void:
	# Le village se défend tout seul. On ne l'apprend que le soir, dans le journal.
	# Un village repris n'est jamais perdu : au pire, l'ennemi vole des planches.
	night_lines.clear()
	var today: Array = game.get("today_villages")
	var state: Array = game.get("village_state")
	var rng: RandomNumberGenerator = game.get("rng")
	var spotted: Array = (game.get("patrouilles") as Node).get("spotted")      # signalés par une patrouille
	for i in range(state.size()):
		var title := String((world.get("VILLAGES") as Array)[i]["name"])
		if int(state[i]) != 2 or today.has(title) or (not sure and not spotted.has(i) and rng.randf() > 0.25):
			continue
		var attack := rng.randi_range(2, 3 + mini(int(game.get("day")), 10))
		if strength(i) >= attack:
			night_lines.append("%s attaqué : il a tenu !" % title)
		else:
			var stolen := mini(int(work.get("bois")), 6)
			if stolen > 0:
				work.call("spend", "bois", stolen)
			night_lines.append("%s attaqué : %s" % [title, "%d planches volées" % stolen if stolen > 0 else "l'ennemi est reparti"])
		if night_lines.size() == 2:
			break      # deux attaques au maximum, pour que tout tienne dans le journal
	var gain := income()
	if gain > 0:
		game.set("ferraille", int(game.get("ferraille")) + gain)


func income() -> int:
	var sum := 0
	for what in farm_built:
		sum += int(INCOME.get(what, 0))
	sum += cows * int(INCOME["vache"])
	return int(sum * 1.5) if farm_built.has("grange") else sum


func report() -> Array[String]:
	var out: Array[String] = night_lines.duplicate()
	if int(work.get("today_planks")) > 0 or int(work.get("today_iron")) > 0:
		out.append("Au travail : %d planches, %d de fer" % [int(work.get("today_planks")), int(work.get("today_iron"))])
	if not repaired.is_empty():
		out.append("Maisons réparées : %d, habitants : %d" % [repaired.size(), repaired.size() * PEOPLE])
	if income() > 0:
		out.append("La ferme a rapporté %d de ferraille" % income())
	return out


# ---------------------------------------------------------------- la ferme du Camp 54

func _prepare_farm() -> void:
	# Le modèle entier, caché ; chaque morceau apparaît quand on le bâtit. La grange regarde le camp.
	farm = Node3D.new()
	farm.position = world.get("FARM")
	farm.rotation.y = PI * 0.5
	add_child(farm)
	farm.add_child(FarmModel.instantiate())
	for n in farm.find_children("*", "MeshInstance3D", true, false):
		(n as Node3D).visible = false
	for c in plan["ferme.glb"]["collisions"]:
		var cs := _block(farm, c, Vector3.ZERO)
		cs.disabled = true
		var key := String(c["nom"])
		if farm_blocks.has(key):
			key += "2"
		farm_blocks[key] = cs


func _open_farm(what: String) -> void:
	farm_built.append(what)
	var starts: Array = {"grange": ["grange", "porte_grange", "abreuvoir", "balle_de_foin"], "poulailler": ["poulailler", "cour_poules"], "enclos": ["enclos_cochons"]}[what]
	for s in starts:
		for n in farm.find_children(String(s) + "*", "MeshInstance3D", true, false):
			(n as Node3D).visible = true
		for key in farm_blocks:
			if String(key).begins_with(String(s)):
				(farm_blocks[key] as CollisionShape3D).set_deferred("disabled", false)
	if what == "grange":
		gates.append({"pos": farm.to_global(Vector3(0, 0, 5)), "anim": farm.get_child(0).get_node("AnimationPlayer"), "clip": "ouvrir_grange", "block": farm_blocks["grange_portes"], "open": false})
	elif what == "poulailler":
		for k in range(3):
			_add_animal(HenModel, "picorer", 0.35, _yard(Vector3(9, 0, -0.25), Vector2(1.3, 0.65)))
	elif what == "enclos":
		for k in range(2):
			_add_animal(PigModel, "fouiller", 0.5, _yard(Vector3(-9, 0, 2.6), Vector2(1.7, 1.3)))


func _yard(center: Vector3, half: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := farm.to_global(center + Vector3(s.x * half.x, 0, s.y * half.y))
		out.append(Vector2(p.x, p.z))
	return out


func _add_cow() -> void:
	# Dans le plus grand champ, loin des fils
	var best := PackedVector2Array()
	for f in (work.get("fields") as Array):
		if best.is_empty() or Travail.area(f) > Travail.area(best):
			best = f
	if best.is_empty():
		return
	var inner := Geometry2D.offset_polygon(best, -1.3)
	_add_animal(CowModel, "brouter", 0.7, inner[0] if not inner.is_empty() else best)


func _add_animal(model: PackedScene, rest: String, speed: float, yard: PackedVector2Array) -> void:
	var node := model.instantiate() as Node3D
	add_child(node)
	var beast := {"node": node, "anim": node.get_node("AnimationPlayer"), "rest": rest, "speed": speed, "yard": yard, "wait": randf_range(1.0, 5.0), "goal": Vector3.INF}
	node.position = _spot_in(yard)
	node.rotation.y = randf() * TAU
	(beast["anim"] as AnimationPlayer).play(rest)
	(beast["anim"] as AnimationPlayer).seek(randf() * 2.0)
	for m in node.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).visibility_range_end = 130.0
	# Meuglement, grognement ou gloussement, de temps en temps
	var cry := Sons.speaker(node, -6.0, 45.0)
	cry.stream = Sons.stream({"brouter": "vache_meugle", "fouiller": "cochon_grogne", "picorer": "poule_glousse"}[rest])
	beast["cry"] = cry
	beast["quiet"] = randf_range(4.0, 30.0)
	animals.append(beast)


func _spot_in(yard: PackedVector2Array) -> Vector3:
	var box := Rect2(yard[0], Vector2.ZERO)
	for p in yard:
		box = box.expand(p)
	for attempt in range(40):
		var p := box.position + Vector2(randf(), randf()) * box.size
		if Geometry2D.is_point_in_polygon(p, yard) and int(work.call("tree_near", Vector3(p.x, 0, p.y), 1.2)) < 0:
			return Vector3(p.x, 0, p.y)
	return Vector3(yard[0].x, 0, yard[0].y)


func _way_clear(a: Vector3, b: Vector3, yard: PackedVector2Array) -> bool:
	# Pas à travers un arbre, ni hors du champ
	var steps := int(a.distance_to(b)) + 1
	for k in range(1, steps + 1):
		var p := a.lerp(b, float(k) / steps)
		if int(work.call("tree_near", p, 0.9)) >= 0 or not Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), yard):
			return false
	return true


func _physics_process(delta: float) -> void:
	second -= delta
	if second <= 0.0:
		second = 1.0
		_camp_crowd()
		_man_towers()
	_keep_watch(delta)
	for b in animals:
		var node := b["node"] as Node3D
		if node.global_position.distance_to(player.global_position) > 130.0:
			continue
		var anim := b["anim"] as AnimationPlayer
		b["quiet"] = float(b["quiet"]) - delta
		if float(b["quiet"]) <= 0.0:
			b["quiet"] = randf_range(15.0, 50.0)
			(b["cry"] as AudioStreamPlayer3D).pitch_scale = randf_range(0.9, 1.1)
			(b["cry"] as AudioStreamPlayer3D).play()
		if (b["goal"] as Vector3) == Vector3.INF:
			b["wait"] = float(b["wait"]) - delta
			if float(b["wait"]) <= 0.0:
				var to := _spot_in(b["yard"])
				b["wait"] = randf_range(4.0, 11.0)
				if _way_clear(node.position, to, b["yard"]):
					b["goal"] = to
					anim.play("marcher", 0.3)
			continue
		var gap := (b["goal"] as Vector3) - node.position
		if gap.length() < 0.1:
			b["goal"] = Vector3.INF
			anim.play(String(b["rest"]), 0.4)
			continue
		node.position += gap.normalized() * minf(float(b["speed"]) * delta, gap.length())
		node.rotation.y = lerp_angle(node.rotation.y, atan2(gap.x, gap.z), minf(1.0, delta * 4.0))
	# Les portes s'ouvrent devant le joueur, et devant le camion
	for g in gates:
		var at: Vector3 = g["pos"]
		var want := at.distance_to(player.global_position) < 5.5 or at.distance_to((work.get("truck") as Node3D).global_position) < 9.0
		if want != bool(g["open"]):
			g["open"] = want
			var door := g["anim"] as AnimationPlayer
			if want:
				door.play(String(g["clip"]))
			else:
				door.play_backwards(String(g["clip"]))
			(g["block"] as CollisionShape3D).set_deferred("disabled", want)


# ---------------------------------------------------------------- sauvegarde

func state() -> Dictionary:
	var list: Array = []
	for v in built:
		list.append([v, built[v]])
	return {"maisons": repaired, "defenses": list, "ferme": farm_built, "vaches": cows}


func restore(data: Dictionary) -> void:
	for i in data.get("maisons", []):
		repaired.append(int(i))
		_show_repaired(int(i))
	for entry in data.get("defenses", []):
		for what in entry[1]:
			_raise(String(what), int(entry[0]))
	for what in data.get("ferme", []):
		_open_farm(String(what))
	cows = int(data.get("vaches", 0))
	for k in range(cows):
		_add_cow()
