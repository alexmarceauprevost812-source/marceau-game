extends Node3D
# Le travail (règles d'Alex) : marquer et abattre les sapins, piocher le fer des grosses roches.
# La vue recule et on voit notre héros travailler. Un sapin coupé à 4 pieds laisse un piquet :
# les piquets voisins se relient tout seuls, et le champ se dessine à mesure qu'on bûche.
# Le camion vient chercher le bois. Modèles de l'autre Claude dans assets/travail/.

const HeroModel := preload("res://assets/travail/heros.glb")
const TruckModel := preload("res://assets/travail/camion_village.glb")
const BackGun := preload("res://assets/armes/arme_1970_fusil_pompe.glb")
const Camion := preload("res://scripts/camion.gd")
const Decor := preload("res://scripts/decor.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Sons := preload("res://scripts/sons.gd")
const Villageois := preload("res://scripts/villageois.gd")

signal tick

const DEPOT := Vector3(-8, 0, 26)          # la table du chantier, à l'entrée du Camp 54
const PARKING := Vector3(5.5, 0, 9)        # place du camion
const REACH := 2.3                         # distance pour travailler un arbre
const LOW := 0.15                          # 6 pouces
const HIGH := 1.22                         # 4 pieds
const WIRE_MAX := 13.0                     # distance maximum entre deux piquets reliés
const WIRE_MIN := 1.8
const FIELD_MIN := 60.0                    # grandeur minimum d'un champ, en mètres carrés
const IRON := 6                            # fer d'une grosse roche
const ROCK_DAYS := 3                       # jours avant qu'on retrouve du fer au même endroit
const FAR_X := {"sapin_a": 0.0, "sapin_b": 5.0, "sapin_c": 10.0, "sapin_d": 15.0}   # sapins décalés dans le fichier

var game: Node
var world: Node3D
var player: CharacterBody3D
var hud: Node
var bois: int = 0                          # planches de 2x4
var fer: int = 0
var tools: Array[String] = []              # "hache", "pioche"
var busy: bool = false                     # vrai pendant qu'on voit le héros travailler
var cut_count: int = 0                     # arbres abattus en tout
var today_planks: int = 0
var today_iron: int = 0
var grid: Dictionary = {}                  # sapins rangés par cases de 10 m
var marked: Dictionary = {}                # numéro du sapin -> anneau de peinture
var felled: Array = []                     # [x, z, "bas" ou "haut"]
var posts: Array[Dictionary] = []          # {"pos", "links"}
var fields: Array[PackedVector2Array] = [] # champs fermés
var rocks: Array[Dictionary] = []          # {"pos", "full", "empty", "day"}
var logs: Array[Dictionary] = []           # {"pos", "planks", "nodes", "age"} : bois à venir chercher
var truck: AnimatableBody3D
var truck_busy: bool = false
var on_board: int = 0                      # planches dans le camion, pas encore livrées
var hero: Node3D
var hero_anim: AnimationPlayer
var held: Dictionary = {}
var view: Camera3D
var sound: AudioStreamPlayer3D
var pile: Node3D
var pile_logs: Node3D

static var pieces: Dictionary = {}         # fichier -> morceaux déjà lus


static func piece(file: String, title: String) -> MeshInstance3D:
	# Un seul morceau d'un fichier, posé à zéro
	if not pieces.has(file):
		var all := (load("res://assets/travail/%s.glb" % file) as PackedScene).instantiate()
		var found := {}
		for n in all.find_children("*", "MeshInstance3D", true, false):
			var mesh := (n as MeshInstance3D).mesh
			for k in range(mesh.get_surface_count()):
				if mesh.surface_get_material(k).resource_name == "sapin":
					mesh.surface_set_material(k, Decor.vegetation())
			found[String(n.name)] = mesh
		all.free()
		pieces[file] = found
	var mi := MeshInstance3D.new()
	mi.mesh = pieces[file][title]
	return mi


func _ready() -> void:
	world = game.get("world")
	player = game.get("player")
	hud = game.get("hud")
	var trees: Array = world.get("trees")
	for i in range(trees.size()):
		var key := _cell(trees[i]["pos"])
		if not grid.has(key):
			grid[key] = []
		(grid[key] as Array).append(i)
	for at in (world.get("rock_spots") as Array):
		_place_rock(at)
	_build_depot()
	_build_hero()
	truck = Camion.new()
	truck.set("player", player)
	truck.position = PARKING
	truck.rotation.y = PI
	add_child(truck)
	sound = AudioStreamPlayer3D.new()
	sound.unit_size = 12.0
	add_child(sound)


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(int(floorf(p.x / 10.0)), int(floorf(p.z / 10.0)))


func _solid(parent: Node3D, shape: Shape3D, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = at
	body.add_child(cs)
	parent.add_child(body)
	return body


func _build_depot() -> void:
	# La table du chantier, son panneau, et la pile de bois qui grossit
	var g := Node3D.new()
	g.position = DEPOT
	add_child(g)
	var wood: Material = world.call("mat", Color(0.5, 0.36, 0.22), 0.9)
	world.call("box", g, Vector3(0, 0.85, 0), Vector3(2.4, 0.1, 1.0), wood)
	for x in [-1.05, 1.05]:
		for z in [-0.38, 0.38]:
			world.call("box", g, Vector3(float(x), 0.4, float(z)), Vector3(0.1, 0.8, 0.1), wood, false)
	for x2 in [-1.4, 1.4]:
		world.call("box", g, Vector3(float(x2), 1.3, 0.75), Vector3(0.12, 2.6, 0.12), wood, false)
	world.call("box", g, Vector3(0, 2.35, 0.75), Vector3(3.0, 0.6, 0.08), wood, false)
	world.call("sign_text", g, Vector3(0, 2.35, 0.69), "CHANTIER DU CAMP 54", 44, Color(1.0, 0.92, 0.7), PI)
	var axe := piece("outils_travail", "hache")
	axe.position = Vector3(-0.5, 0.93, 0.1)
	axe.rotation = Vector3(PI * 0.5, 0, 0.5)
	g.add_child(axe)
	var pick := piece("outils_travail", "pioche")
	pick.position = Vector3(0.8, 0.0, -0.62)
	pick.rotation = Vector3(-0.2, PI * 0.5, 0)
	g.add_child(pick)
	pile = piece("bois_coupe", "pile_2x4")
	pile.position = Vector3(-3.4, 0, 0)
	g.add_child(pile)
	pile_logs = piece("bois_coupe", "pile_billots")
	pile_logs.position = Vector3(-3.4, 0, 1.6)
	g.add_child(pile_logs)


func _build_hero() -> void:
	hero = HeroModel.instantiate() as Node3D
	hero.visible = false
	add_child(hero)
	hero_anim = hero.get_node("AnimationPlayer") as AnimationPlayer
	var bones := hero.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var hand := BoneAttachment3D.new()
	bones.add_child(hand)
	hand.bone_name = "arme"
	for t in ["hache", "pioche", "canne_peinture"]:
		held[t] = piece("outils_travail", t)
		hand.add_child(held[t])
	var back := BoneAttachment3D.new()
	bones.add_child(back)
	back.bone_name = "dos"
	var gun := BackGun.instantiate() as Node3D
	gun.rotation.x = PI * 0.5
	gun.position.y = 0.25
	back.add_child(gun)
	view = Camera3D.new()
	view.fov = 55.0
	view.far = 3000.0
	add_child(view)


func _place_rock(at: Vector3) -> void:
	var g := Node3D.new()
	g.position = at
	g.rotation.y = fmod(absf(at.x * 3.7 + at.z), TAU)
	add_child(g)
	var full := piece("roche_minerai", "grosse_roche")
	var empty := piece("roche_minerai", "roche_videe")
	g.add_child(full)
	g.add_child(empty)
	empty.visible = false
	var body := _solid(g, full.mesh.create_convex_shape(), Vector3.ZERO)
	rocks.append({"pos": at, "full": full, "empty": empty, "body": body, "day": -99})


# ---------------------------------------------------------------- outils et réserves

func has_tool(what: String) -> bool:
	return tools.has(what)


func add_tool(what: String) -> void:
	tools.append(what)
	if what == "hache":
		hud.call("show_message", "Va près d'un sapin, autour du Camp 54 ou d'un village repris.\nE : le marquer, puis choisis où couper.")
	else:
		hud.call("show_message", "Cherche une grosse roche avec des veines de fer : trois près du camp, deux par village.")


func spend(what: String, count: int) -> void:
	set(what, int(get(what)) - count)
	_refresh()


func stock_text() -> String:
	if tools.is_empty() and bois == 0 and fer == 0:
		return ""
	return "\nPlanches : %d   ·   Fer : %d" % [bois, fer]


func _refresh() -> void:
	pile.visible = bois > 0
	pile.scale.y = clampf(bois / 16.0, 0.3, 3.0)
	pile_logs.visible = not logs.is_empty()
	game.call("_refresh_campaign")


# ---------------------------------------------------------------- ce qu'on peut faire ici

func workable(p: Vector3) -> bool:
	# On travaille autour du Camp 54 et des villages repris
	return p.distance_to(Vector3(0, p.y, 40)) < 130.0 or bool(game.call("secured", p))


func tree_near(p: Vector3, reach: float) -> int:
	var trees: Array = world.get("trees")
	var best := -1
	var limit := reach
	var c := _cell(p)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for i in (grid.get(c + Vector2i(dx, dz), []) as Array):
				var at: Vector3 = trees[i]["pos"]
				var d := Vector2(at.x - p.x, at.z - p.z).length()
				if d < limit and not trees[i].has("cut"):
					limit = d
					best = i
	return best


func offer() -> bool:
	# Montre ce qu'on peut faire, et le fait. Vrai si une indication est affichée.
	var here := player.global_position
	var use := Input.is_action_just_pressed("interact")
	if Vector2(here.x - DEPOT.x, here.z - DEPOT.z).length() < 2.8:
		hud.call("set_hint", "E : chantier du Camp 54 (outils, ferme, défenses)")
		var shop := game.get("magasin") as Control
		if use and float(shop.get("cooldown")) <= 0.0:
			shop.call("open", -1)
		return true
	# En plein combat, E reste à la magie
	if tools.is_empty() or not bool(player.call("_is_safe")):
		return false
	if tools.has("pioche"):
		for r in rocks:
			if (r["pos"] as Vector3).distance_to(here) < 4.2 and workable(here):
				if not (r["full"] as Node3D).visible:
					return false
				hud.call("set_hint", "E : piocher le fer")
				if use:
					mine(r)
				return true
	if not tools.has("hache"):
		return false
	var i := tree_near(here, REACH)
	if i >= 0 and workable(here):
		if not marked.has(i):
			hud.call("set_hint", "E : marquer ce sapin à abattre")
			if use:
				mark(i)
		else:
			hud.call("set_hint", "E : couper au ras du sol   ·   B : couper à 4 pieds (piquet de clôture)")
			if use:
				fell(i, false)
			elif Input.is_action_just_pressed("role_build"):
				fell(i, true)
		return true
	# Un trou dans la clôture : on plante un piquet
	if bois > 0 and workable(here):
		var spot := here - player.global_transform.basis.z * 1.1
		spot.y = 0.0
		if _links_for(spot).size() > 0 and _nearest_post(spot) > WIRE_MIN:
			hud.call("set_hint", "B : planter un piquet ici (1 planche)")
			hud.set("hint_at", -1000)      # E reste à la magie
			if Input.is_action_just_pressed("role_build"):
				spend("bois", 1)
				_stake(spot)
				add_post(spot)
			return true
	return false


# ---------------------------------------------------------------- le héros au travail

func _physics_process(delta: float) -> void:
	tick.emit()
	for l in logs:
		l["age"] = float(l["age"]) + delta
	if not truck_busy and not logs.is_empty() and float(logs[-1]["age"]) > 10.0 and not busy and not bool(game.get("resting")):
		_fetch()


func _seconds(time: float) -> void:
	# Attend sans risque : si la partie recommence, rien ne se réveille
	var left := time
	while left > 0.0:
		await tick
		left -= get_physics_process_delta_time()


func _begin(at: Vector3, side: float, ahead: float, tool: String) -> void:
	# Le héros prend la place du joueur, face à son travail, et la vue recule
	busy = true
	player.set("frozen", true)
	player.velocity = Vector3.ZERO
	hud.call("set_hint", "")
	var dir := at - player.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	hero.rotation.y = atan2(dir.x, dir.z)
	hero.global_position = Vector3(at.x, 0, at.z) - hero.global_transform.basis.orthonormalized() * Vector3(side, 0, ahead)
	player.global_position = hero.global_position + Vector3(0, player.global_position.y, 0)
	player.rotation.y = hero.rotation.y + PI
	hero.visible = true
	(player.get("holder") as Node3D).visible = false
	for t in held:
		(held[t] as Node3D).visible = t == tool
	hero_anim.play("repos")
	var eye := player.get("camera") as Camera3D
	view.global_transform = eye.global_transform
	view.current = true
	var goal := _view_from([Vector3(-2.1, 0.95, 2.3), Vector3(-2.6, 1.2, -0.6), Vector3(2.6, 1.2, -0.8), Vector3(-1.2, 1.7, -3.0)], Vector3(0.15, 1.05, 0.45))
	create_tween().tween_property(view, "global_transform", goal, 0.7).set_trans(Tween.TRANS_SINE)
	await _seconds(0.75)


func _view_from(places: Array, toward: Vector3) -> Transform3D:
	# La première place d'où rien ne cache le héros
	var target := hero.to_global(toward)
	var space := get_world_3d().direct_space_state
	var chosen: Vector3 = hero.to_global(places[0])
	for p in places:
		var from := hero.to_global(p)
		var ray := PhysicsRayQueryParameters3D.create(from, hero.to_global(Vector3(0, 1.3, 0)))
		ray.exclude = [player.get_rid()]
		ray.hit_from_inside = true
		if space.intersect_ray(ray).is_empty():
			chosen = from
			break
	return Transform3D(Basis.IDENTITY, chosen).looking_at(target, Vector3.UP)


func _strike(clip: String, hits: int, at: float, chips: Color, where: Vector3) -> bool:
	# Des coups, l'un après l'autre. Faux si on se fait attaquer.
	var length := hero_anim.get_animation(clip).length
	hero_anim.play(clip)
	hero_anim.seek(0.0, true)
	for k in range(hits):
		await _seconds(at)
		if float(player.get("since_hit")) < 1.0:
			return false
		_noise(Sons.pick("pioche_roche" if clip == "piocher" else "hache_bois", 3), 2.0)
		_chips(where, chips)
		await _seconds(length - at)
	return true


func _finish() -> void:
	# La vue revient dans nos yeux
	var eye := player.get("camera") as Camera3D
	eye.rotation.x = 0.0
	hero_anim.play("repos")
	create_tween().tween_property(view, "global_transform", eye.global_transform, 0.5).set_trans(Tween.TRANS_SINE)
	await _seconds(0.5)
	eye.current = true
	hero.visible = false
	(player.get("holder") as Node3D).visible = true
	player.set("frozen", false)
	busy = false
	_refresh()


func _noise(stream: AudioStream, db: float) -> void:
	sound.global_position = hero.global_position + Vector3(0, 1, 0)
	sound.stream = stream
	sound.volume_db = db
	sound.play()


func _chips(at: Vector3, color: Color) -> void:
	# Éclats de bois ou de pierre
	for k in range(6):
		var chip := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.015, 0.03)
		bm.material = world.call("mat", color, 0.9)
		chip.mesh = bm
		add_child(chip)
		chip.global_position = at
		var a := randf() * TAU
		var land := at + Vector3(cos(a), 0, sin(a)) * randf_range(0.3, 0.9)
		land.y = 0.02
		var tw := chip.create_tween()
		tw.tween_property(chip, "global_position", at.lerp(land, 0.5) + Vector3(0, 0.25, 0), 0.14)
		tw.tween_property(chip, "global_position", land, 0.22)
		tw.tween_interval(2.0)
		tw.tween_callback(chip.queue_free)


# ---------------------------------------------------------------- bûcher

func mark(i: int) -> void:
	if busy:
		return
	var tree: Dictionary = (world.get("trees") as Array)[i]
	await _begin(tree["pos"], 0.35, 1.05, "canne_peinture")
	hero_anim.play("marquer")
	_noise(Sons.stream("canne_peinture"), 0.0)
	await _seconds(0.5)
	_ring(i)
	await _seconds(0.75)
	await _finish()


func _ring(i: int) -> void:
	var tree: Dictionary = (world.get("trees") as Array)[i]
	var ring := piece("bois_coupe", "marque_peinture")
	var r := 0.235 * float(tree["size"])
	ring.scale = Vector3(r, 1.0, r)
	ring.position = (tree["pos"] as Vector3) + Vector3(0, 1.45, 0)
	add_child(ring)
	marked[i] = ring


func fell(i: int, high: bool) -> void:
	if busy:
		return
	var tree: Dictionary = (world.get("trees") as Array)[i]
	var at: Vector3 = tree["pos"]
	var size := float(tree["size"])
	await _begin(at, 0.35, 1.05, "hache")
	var cut := HIGH if high else LOW
	if not await _strike("bucher_haut" if high else "bucher_bas", 5, 0.63, Color(0.8, 0.62, 0.38), at + Vector3(0, cut, 0)):
		hud.call("show_message", "On t'attaque ! Lâche la hache !")
		await _finish()
		return
	# Le sapin de la forêt laisse la place au modèle coupé, tourné et grossi pareil
	_remove_tree(i)
	var sort := String(tree["sort"])
	var way := "haut" if high else "bas"
	var fat := Basis(Vector3.UP, float(tree["yaw"])).scaled(Vector3(size, 1.0, size))
	var stump := piece("sapins_abattage", "%s_%s_souche" % [sort, way])
	stump.transform = Transform3D(fat, at + fat * Vector3(-float(FAR_X[sort]), 0, 0))
	add_child(stump)
	var pivot := Node3D.new()        # l'arbre bascule autour de la coupe, loin du héros
	pivot.position = at + Vector3(0, cut, 0)
	var falling := hero.rotation.y + PI
	pivot.rotation.y = falling
	add_child(pivot)
	var hinge := Node3D.new()
	pivot.add_child(hinge)
	var top := piece("sapins_abattage", "%s_%s_arbre" % [sort, way])
	var turned := Basis(Vector3.UP, float(tree["yaw"]) - falling).scaled(Vector3.ONE * size)
	top.transform = Transform3D(turned, turned * Vector3(-float(FAR_X[sort]), 0, 0))
	hinge.add_child(top)
	hero_anim.play("repos", 0.3)
	create_tween().tween_property(view, "global_transform", _view_from([Vector3(-3.6, 1.9, -4.2), Vector3(3.6, 1.9, -4.2), Vector3(-5.5, 2.0, -1.0)], Vector3(0.3, 2.4, 3.5)), 0.9).set_trans(Tween.TRANS_SINE)
	await _seconds(0.35)
	_noise(Sons.stream("arbre_tombe"), 4.0)      # le choc au sol arrive avec l'arbre
	var drop := create_tween()
	drop.tween_property(hinge, "rotation:x", -PI * 0.5 + 0.03, 1.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	drop.tween_property(hinge, "rotation:x", -PI * 0.5 + 0.09, 0.14).set_ease(Tween.EASE_OUT)
	drop.tween_property(hinge, "rotation:x", -PI * 0.5 + 0.02, 0.14).set_ease(Tween.EASE_IN)
	await _seconds(2.5)
	# Ébranché et débité : il reste des billots de 8 pieds
	pivot.queue_free()
	stump.queue_free()
	_stump(at, size, high)
	var dir := hero.global_transform.basis.z.normalized()
	var nodes: Array = []
	for k in range(3):
		var log_node := piece("bois_coupe", "billot_8_pieds")
		log_node.position = at + dir * (1.9 + k * 2.6)
		log_node.rotation.y = atan2(-dir.z, dir.x) + (k - 1) * 0.12
		add_child(log_node)
		nodes.append(log_node)
	var planks := 4 if size > 1.1 else 3
	logs.append({"pos": at + dir * 4.0, "planks": planks, "nodes": nodes, "age": 0.0})
	felled.append([at.x, at.z, "haut" if high else "bas", size])
	cut_count += 1
	var told := "%d planches à venir. Le camion passe chercher le bois." % planks
	if high:
		var before := fields.size()
		add_post(at)
		if fields.size() == before:
			told += "\nPiquet de 4 pieds planté : quand la clôture fait le tour, tu as un champ."
			hud.call("show_message", told)
	else:
		hud.call("show_message", told)
	await _finish()


func _remove_tree(i: int) -> void:
	var tree: Dictionary = (world.get("trees") as Array)[i]
	tree["cut"] = true
	(tree["mm"] as MultiMesh).set_instance_transform(int(tree["index"]), Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
	(tree["shape"] as CollisionShape3D).queue_free()
	if marked.has(i):
		(marked[i] as Node3D).queue_free()
		marked.erase(i)


func _stump(at: Vector3, size: float, high: bool) -> void:
	# La souche propre du sapin b, sans branches, pour tous les sapins
	var stump := piece("sapins_abattage", "sapin_b_%s_souche" % ("haut" if high else "bas"))
	stump.scale = Vector3(size * 0.93, 1.0, size * 0.93)
	stump.position = at - Vector3(float(FAR_X["sapin_b"]) * size * 0.93, 0, 0)
	stump.visibility_range_end = 160.0
	add_child(stump)
	if high:
		var shape := CylinderShape3D.new()
		shape.radius = 0.24 * size
		shape.height = HIGH
		_solid(self, shape, at + Vector3(0, HIGH * 0.5, 0))


# ---------------------------------------------------------------- piocher

func mine(rock: Dictionary) -> void:
	if busy or not (rock["full"] as Node3D).visible:
		return
	var at: Vector3 = rock["pos"]
	# La face de la roche doit être à 1,1 m du héros, de quelque côté qu'on arrive
	var from := player.global_position
	from.y = 0.6
	var ray := PhysicsRayQueryParameters3D.create(from, at + Vector3(0, 0.6, 0))
	ray.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var face := at if hit.is_empty() else Vector3((hit["position"] as Vector3).x, 0, (hit["position"] as Vector3).z)
	await _begin(face, 0.0, 1.1, "pioche")
	var done := await _strike("piocher", 5, 0.71, Color(0.45, 0.42, 0.4), face + Vector3(0, 0.6, 0))
	if done:
		_set_rock(rock, false)
		rock["day"] = int(game.get("day"))
		fer += IRON
		today_iron += IRON
		var bits: Array = []
		for k in range(3):
			var ore := piece("roche_minerai", "minerai_fer_%d" % (k + 1))
			ore.position = hero.to_global(Vector3(-0.5 + k * 0.45, 0, 0.75))
			add_child(ore)
			bits.append(ore)
		hud.call("show_message", "+%d de fer. Il sert à bâtir les défenses.\nCette roche en redonnera dans %d jours." % [IRON, ROCK_DAYS])
		await _seconds(1.2)
		for ore in bits:
			(ore as Node3D).queue_free()
	else:
		hud.call("show_message", "On t'attaque ! Lâche la pioche !")
	await _finish()


func _set_rock(rock: Dictionary, full: bool) -> void:
	(rock["full"] as Node3D).visible = full
	(rock["empty"] as Node3D).visible = not full
	var cs := (rock["body"] as StaticBody3D).get_child(0) as CollisionShape3D
	cs.shape = (rock["full" if full else "empty"] as MeshInstance3D).mesh.create_convex_shape()


# ---------------------------------------------------------------- clôtures et champs

func _stake(at: Vector3) -> void:
	# Un piquet planté à la main, là où il n'y a pas de souche
	var stake := piece("ferme", "piquet_champ")
	stake.position = at
	add_child(stake)
	felled.append([at.x, at.z, "piquet", 1.0])


func _nearest_post(at: Vector3) -> float:
	var best := INF
	for p in posts:
		best = minf(best, (p["pos"] as Vector3).distance_to(at))
	return best


func _links_for(at: Vector3) -> Array:
	# Les piquets libres (moins de deux fils) assez proches, du plus près au plus loin
	var out: Array = []
	for i in range(posts.size()):
		var d := (posts[i]["pos"] as Vector3).distance_to(at)
		if d >= WIRE_MIN and d <= WIRE_MAX and (posts[i]["links"] as Array).size() < 2:
			out.append([d, i])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return out


func add_post(at: Vector3, told: bool = true) -> void:
	# Chaque piquet se relie à ses deux voisins libres les plus proches
	at.y = 0.0
	var me := posts.size()
	var near := _links_for(at)
	posts.append({"pos": at, "links": []})
	for n in near:
		if (posts[me]["links"] as Array).size() >= 2:
			break
		_try_link(me, int(n[1]), told)


func _chain(a: int, b: int) -> Array:
	# Les piquets de a jusqu'à b en suivant les fils ; vide s'ils ne sont pas reliés
	for first in (posts[a]["links"] as Array):
		var path: Array = [a]
		var before := a
		var now := int(first)
		while true:
			path.append(now)
			if now == b:
				return path
			var next := -1
			for k in (posts[now]["links"] as Array):
				if int(k) != before:
					next = int(k)
			if next < 0 or next == a:
				break
			before = now
			now = next
	return []


func _try_link(a: int, b: int, told: bool) -> void:
	var pa: Vector3 = posts[a]["pos"]
	var pb: Vector3 = posts[b]["pos"]
	var a2 := Vector2(pa.x, pa.z)
	var b2 := Vector2(pb.x, pb.z)
	# Jamais deux fils croisés
	for i in range(posts.size()):
		for k in (posts[i]["links"] as Array):
			var j := int(k)
			if j < i or [a, b].has(i) or [a, b].has(j):
				continue
			var c: Vector3 = posts[i]["pos"]
			var d: Vector3 = posts[j]["pos"]
			if Geometry2D.segment_intersects_segment(a2, b2, Vector2(c.x, c.z), Vector2(d.x, d.z)) != null:
				return
	var path := _chain(a, b)
	var shape := PackedVector2Array()
	if not path.is_empty():
		for i in path:
			var p: Vector3 = posts[i]["pos"]
			shape.append(Vector2(p.x, p.z))
		if shape.size() < 4 or area(shape) < FIELD_MIN:
			return      # trop petit pour un champ : on attend d'autres piquets
	(posts[a]["links"] as Array).append(b)
	(posts[b]["links"] as Array).append(a)
	var wire := piece("ferme", "fil_cloture_1m")
	var dir := pb - pa
	wire.transform = Transform3D(Basis(dir, Vector3.UP, dir.normalized().cross(Vector3.UP)), pa)
	wire.visibility_range_end = 120.0
	add_child(wire)
	if not shape.is_empty():
		fields.append(shape)
		if told:
			hud.call("show_message", "Ton champ est fermé : %d mètres carrés !\nTu peux acheter des vaches au chantier du Camp 54." % int(area(shape)))


static func area(shape: PackedVector2Array) -> float:
	var sum := 0.0
	for i in range(shape.size()):
		sum += shape[i].cross(shape[(i + 1) % shape.size()])
	return absf(sum) * 0.5


func wires_on_map() -> Array:
	var out: Array = []
	for i in range(posts.size()):
		for k in (posts[i]["links"] as Array):
			if int(k) > i:
				out.append([posts[i]["pos"], posts[int(k)]["pos"]])
	return out


# ---------------------------------------------------------------- le camion

func _fetch() -> void:
	# Le camion vient chercher le bois. Au camp il part de sa place ; ailleurs il arrive par la route.
	truck_busy = true
	var at: Vector3 = logs[0]["pos"]
	var go: Array[Vector3] = []
	var home: Array[Vector3] = []
	var from_camp := at.distance_to(Vector3(0, 0, 40)) < 135.0
	if from_camp:
		var z := clampf(at.z, -12.0, 0.0)
		go = [Vector3(2.4, 0, 3), Vector3(2.4, 0, z - 1.0)]
		home = [Vector3(-2.4, 0, z - 4.0), Vector3(-2.4, 0, 10), Vector3(1.0, 0, 16), Vector3(5.0, 0, 14), PARKING]
	else:
		var i := int(world.call("village_index_at", at, 90.0))
		var c: Vector3 = (world.get("VILLAGES") as Array)[maxi(i, 0)]["center"]
		var side := 1.0 if at.z > c.z else -1.0
		var stop: Vector3 = world.call("nearest_road_point", c + Vector3(0, 0, side * 68.0))
		var far: Vector3 = world.call("nearest_road_point", c + Vector3(0, 0, side * 118.0))
		truck.global_position = far
		truck.rotation.y = atan2(stop.x - far.x, stop.z - far.z)
		go = [stop]
		home = [far]
	truck.call("drive", go)
	await truck.arrived
	# Deux personnes courent au bois et reviennent avec un billot sur l'épaule
	var team: Array = []
	if truck.global_position.distance_to(player.global_position) < 130.0:
		for k in range(2):
			var v := Villageois.new()
			v.set("player", player)
			v.set("woman", k == 1)
			v.set("trees", tree_near)
			add_child(v)
			v.global_position = Vector3(truck.global_position.x + (1.9 if at.x > truck.global_position.x else -1.9), 0, truck.global_position.z + 1.0 - k * 2.0)
			v.call("go", at + Vector3(k * 1.2 - 0.6, 0, 0.8), "course", 4.5)
			team.append(v)
	await _arrive(team, 16.0)
	# Tout le bois du coin est ramassé
	for l in logs.duplicate():
		if (l["pos"] as Vector3).distance_to(at) < 90.0:
			_take_log(l)
	for v in team:
		var load_node := piece("bois_coupe", "billot_8_pieds")
		load_node.scale = Vector3.ONE * 0.62
		load_node.rotation.z = PI * 0.5
		load_node.position = Vector3(0.10, 0.4, 0)
		v.call("hold", "epaule_droite", load_node)
		v.call("go", truck.global_position + truck.global_transform.basis.z * -4.2, "porter", 2.0)
	await _arrive(team, 24.0)
	for v in team:
		(v as Node).queue_free()
	truck.call("carry", "billots")
	pile_logs.visible = not logs.is_empty()
	await _seconds(1.0)
	if not from_camp:
		_deliver()
	truck.call("drive", home)
	await truck.arrived
	_deliver()
	truck.call("carry", "")
	truck.global_position = PARKING
	truck.rotation.y = PI
	truck.call("stop_engine")
	truck_busy = false


func _arrive(team: Array, limit: float) -> void:
	# Attend que tout le monde soit rendu (jamais plus que la limite)
	var left := limit
	while left > 0.0 and team.any(func(v: Node) -> bool: return bool(v.call("moving"))):
		await tick
		left -= get_physics_process_delta_time()


func _take_log(l: Dictionary) -> void:
	on_board += int(l["planks"])
	for n in (l["nodes"] as Array):
		(n as Node3D).queue_free()
	logs.erase(l)


func _deliver() -> void:
	if on_board == 0:
		return
	bois += on_board
	today_planks += on_board
	hud.call("show_message", "Les gens du village ont ramassé ton bois : +%d planches." % on_board)
	on_board = 0
	_refresh()


func collect_all() -> void:
	# Le soir, tout le bois abattu est rentré
	for l in logs.duplicate():
		_take_log(l)
	bois += on_board
	today_planks += on_board
	on_board = 0
	_refresh()


func morning() -> void:
	today_planks = 0
	today_iron = 0
	for r in rocks:
		if not (r["full"] as Node3D).visible and int(game.get("day")) - int(r["day"]) >= ROCK_DAYS:
			_set_rock(r, true)


# ---------------------------------------------------------------- sauvegarde

func state() -> Dictionary:
	var spent: Array = []
	for i in range(rocks.size()):
		if not (rocks[i]["full"] as Node3D).visible:
			spent.append([i, rocks[i]["day"]])
	var paint: Array = []
	for i in marked:
		var p: Vector3 = (world.get("trees") as Array)[i]["pos"]
		paint.append([p.x, p.z])
	# Le bois pas encore rentré est compté tout de suite
	var coming := on_board
	for l in logs:
		coming += int(l["planks"])
	return {"bois": bois + coming, "fer": fer, "tools": tools, "felled": felled, "rocks": spent, "marked": paint, "cut": cut_count, "today": [today_planks, today_iron]}


func restore(data: Dictionary) -> void:
	bois = int(data.get("bois", 0))
	fer = int(data.get("fer", 0))
	cut_count = int(data.get("cut", 0))
	if data.has("today") and (game.get("loaded") as Dictionary).has("now"):
		# Reprise en pleine journée : le journal du soir compte aussi le matin
		today_planks = int(data["today"][0])
		today_iron = int(data["today"][1])
	for t in data.get("tools", []):
		tools.append(String(t))
	# Dans le même ordre qu'à la coupe : les fils se reposent tout seuls, pareils
	for f in data.get("felled", []):
		var at := Vector3(float(f[0]), 0, float(f[1]))
		if String(f[2]) == "piquet":
			_stake(at)
			add_post(at, false)
			continue
		var i := tree_near(at, 0.5)
		if i >= 0:
			_remove_tree(i)
		_stump(at, float(f[3]), String(f[2]) == "haut")
		felled.append(f)
		if String(f[2]) == "haut":
			add_post(at, false)
	for m in data.get("marked", []):
		var i2 := tree_near(Vector3(float(m[0]), 0, float(m[1])), 0.5)
		if i2 >= 0:
			_ring(i2)
	for r in data.get("rocks", []):
		if int(r[0]) < rocks.size() and int(game.get("day")) - int(r[1]) < ROCK_DAYS:
			_set_rock(rocks[int(r[0])], false)
			rocks[int(r[0])]["day"] = int(r[1])
	_refresh()
