extends SceneTree
# Bûcher, piocher, clôtures, camion, maisons, défenses, ferme : règles, sauvegarde et images.

var main: Node
var player: CharacterBody3D
var world: Node3D
var work: Node3D
var town: Node3D
var cam: Camera3D


func _check(what: String, ok: bool) -> void:
	print(("OK      " if ok else "ERROR   ") + what)


func _wait(n: int) -> void:
	for i in range(n):
		await physics_frame


func _until(test: Callable, frames: int) -> bool:
	for i in range(frames):
		if bool(test.call()):
			return true
		await physics_frame
	return false


func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(2)
	Input.action_release(action)
	await _wait(2)


func _shot(title: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/travail_%s.png" % title)


func _look(from: Vector3, to: Vector3) -> void:
	cam.current = true
	cam.look_at_from_position(from, to, Vector3.UP)


func _calm() -> void:
	# Personne autour : le test parle du travail, pas du combat
	for e in get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	player.set("since_hit", 99.0)


func _start() -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	await _wait(30)
	player = main.get("player")
	world = main.get("world")
	work = main.get("travail")
	town = main.get("batir")


func _go_to_tree(i: int) -> void:
	var at: Vector3 = (world.get("trees") as Array)[i]["pos"]
	player.global_position = at + Vector3(0, 1.0, 1.5)
	player.velocity = Vector3.ZERO
	_calm()
	await _wait(12)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	await _start()
	main.call("_take_pickup", 0)
	main.set("day_length", 100000.0)
	(main.get("site_state") as Array).fill(2)      # aucun survivant attaqué autour
	cam = Camera3D.new()
	cam.fov = 65.0
	cam.far = 3000.0
	root.add_child(cam)
	var trees: Array = world.get("trees")
	print("sapins : ", trees.size(), "   maisons : ", (world.get("houses") as Array).size())
	# Rien ne traverse les roches ni la ferme
	var space := player.get_world_3d().direct_space_state
	for r in work.get("rocks"):
		var q := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 1.6
		q.shape = ball
		q.transform.origin = (r["pos"] as Vector3) + Vector3(0, 1.8, 0)
		q.exclude = [(r["body"] as StaticBody3D).get_rid()]
		var hits := space.intersect_shape(q, 4)
		_check("roche libre à %s, route à %d m" % [r["pos"], int(world.call("road_distance", r["pos"]))], hits.is_empty() and float(world.call("road_distance", r["pos"])) > 5.0)
	# Le chantier : acheter la hache et la pioche avec E
	main.set("ferraille", 500)
	_calm()
	player.global_position = Vector3(-8, 1, 24)
	await _wait(20)
	await _tap("interact")
	var shop: Control = main.get("magasin")
	_check("le chantier s'ouvre avec E", shop.visible and int(shop.get("village")) == -1)
	_check("achat de la hache", bool(shop.call("buy")) and bool(work.call("has_tool", "hache")))
	shop.call("move", 1)
	_check("achat de la pioche", bool(shop.call("buy")) and int(main.get("ferraille")) == 455)
	shop.call("change", 1)
	_check("la grange refusée sans bois", not bool(shop.call("buy")))
	await _shot("01_chantier")
	shop.call("close")
	await _wait(30)
	_look(Vector3(-13, 2.4, 19), Vector3(-7, 1.0, 26))
	await _shot("02_table")
	var part := OS.get_environment("PARTIE")
	if part != "batir":
		await _trees_part(trees)
	if part != "arbres":
		await _build_part(shop)
	print("TRAVAIL TERMINE")
	quit()


func _trees_part(trees: Array) -> void:
	# Marquer, puis couper à 4 pieds
	var near: Array = []
	for i in range(trees.size()):
		var p: Vector3 = trees[i]["pos"]
		if p.z > -16.0 and p.z < 16.0 and p.x < -9.0 and p.x > -48.0:
			near.append(i)
	print("sapins à l'ouest du chemin : ", near.size())
	await _go_to_tree(near[0])
	(main.get("player") as Node3D).get("camera").current = true
	await _tap("interact")
	_check("E montre le héros qui marque", bool(work.get("busy")) and (work.get("hero") as Node3D).visible)
	await _wait(75)
	await _shot("03_marquer")
	await _until(func() -> bool: return not work.get("busy"), 300)
	_check("le sapin est marqué", (work.get("marked") as Dictionary).size() == 1)
	_check("la vue est revenue", ((player.get("camera") as Camera3D).current) and not bool(player.get("frozen")))
	_calm()
	await _tap("role_build")
	await _wait(82)
	await _shot("04_bucher_haut")
	await _until(func() -> bool: return bool((trees[near[0]] as Dictionary).has("cut")), 700)
	await _wait(85)
	await _shot("05_tombe")
	await _until(func() -> bool: return not work.get("busy"), 400)
	_check("un piquet, un tas de billots", (work.get("posts") as Array).size() == 1 and (work.get("logs") as Array).size() == 1)
	var stump: Vector3 = trees[near[0]]["pos"]
	_look(stump + Vector3(3.5, 1.9, 4.0), stump + Vector3(0, 0.6, -1.0))
	await _shot("06_souche")
	# Le camion vient
	_calm()
	player.global_position = Vector3(-6, 1, 20)
	var truck: Node3D = work.get("truck")
	_check("le camion part chercher le bois", await _until(func() -> bool: return bool(work.get("truck_busy")), 900))
	await _wait(150)
	_look(truck.global_position + Vector3(6, 2.5, -7), truck.global_position + Vector3(0, 1, 0))
	await _shot("07_camion")
	var before := int(work.get("bois"))
	_check("le bois arrive au camp", await _until(func() -> bool: return int(work.get("bois")) > before and not bool(work.get("truck_busy")), 2400))
	print("planches : ", work.get("bois"), "   camion : ", truck.global_position)
	# Couper au ras du sol
	await _go_to_tree(near[1])
	(player.get("camera") as Camera3D).current = true
	work.call("_ring", near[1])
	await _tap("interact")
	await _wait(82)
	await _shot("08_bucher_bas")
	await _until(func() -> bool: return not work.get("busy"), 900)
	_check("au ras du sol : pas de piquet", (work.get("posts") as Array).size() == 1 and (trees[near[1]] as Dictionary).has("cut"))
	# Une attaque arrête le travail
	await _go_to_tree(near[2])
	work.call("_ring", near[2])
	await _tap("interact")
	await _wait(60)
	player.call("take_damage", 1)
	await _until(func() -> bool: return not work.get("busy"), 300)
	_check("un coup reçu arrête le bûcheron", not (trees[near[2]] as Dictionary).has("cut") and not bool(player.get("frozen")))
	# Piocher
	var rock: Dictionary = (work.get("rocks") as Array)[0]
	player.global_position = (rock["pos"] as Vector3) + Vector3(0, 1, 3.2)
	_calm()
	await _wait(12)
	await _tap("interact")
	await _wait(88)
	await _shot("09_piocher")
	await _until(func() -> bool: return not work.get("busy"), 900)
	_check("le fer est gagné, la roche est vide", int(work.get("fer")) == 6 and not (rock["full"] as Node3D).visible)


func _build_part(shop: Control) -> void:
	# Un champ : quatre piquets de plus, au clair, à l'ouest de la ferme
	for q in [Vector3(-14, 0, -30), Vector3(-24, 0, -30), Vector3(-24, 0, -40), Vector3(-14, 0, -40)]:
		work.call("_stake", q)
		work.call("add_post", q)
	_check("quatre piquets ferment un champ", (work.get("fields") as Array).size() == 1)
	_check("chaque piquet a deux fils au plus", (work.get("posts") as Array).all(func(p: Dictionary) -> bool: return (p["links"] as Array).size() <= 2))
	# La ferme et les défenses, achetées au chantier
	work.set("bois", 400)
	work.set("fer", 60)
	main.set("ferraille", 1000)
	shop.call("open", -1)
	shop.set("rayon", 1)
	for k in range(4):
		shop.set("selected", k)
		_check("ferme : article %d" % k, bool(shop.call("buy")))
	shop.call("buy")
	shop.set("rayon", 2)
	for k in range(4):
		shop.set("selected", k)
		_check("défense du camp : article %d" % k, bool(shop.call("buy")))
	_check("pas deux fois la même défense", not bool(shop.call("buy")))
	shop.call("close")
	_calm()
	player.global_position = Vector3(-36, 1, 40)
	await _wait(110)
	_check("la grange s'ouvre devant nous", bool((town.get("gates") as Array)[0]["open"]))
	_look(Vector3(-24, 5.5, 30), Vector3(-43, 1.2, 41))
	await _shot("10_ferme")
	_look(Vector3(-37, 1.6, 27.5), Vector3(-44.3, 0.4, 31))
	await _shot("11_poules")
	_look(Vector3(-37, 1.8, 45), Vector3(-42, 0.4, 49))
	await _shot("12_cochons")
	_look(Vector3(-12, 2.2, -26), Vector3(-19, 0.6, -35))
	await _shot("13_vaches")
	_look(Vector3(-9, 5.0, 4), Vector3(2, 1.6, 21))
	await _shot("14_palissade_camp")
	# On traverse la porte à pied
	player.global_position = Vector3(0, 1, 26)
	player.rotation.y = 0.0
	await _wait(80)
	Input.action_press("move_forward")
	await _wait(130)
	Input.action_release("move_forward")
	_check("la porte de la palissade laisse passer (z = %.1f)" % player.global_position.z, player.global_position.z < 17.0)
	# Un village repris : réparer une maison
	(main.get("village_state") as Array)[0] = 2
	world.call("village_freed", 0)
	_calm()
	var house: Dictionary = (world.get("houses") as Array)[0]
	var door: Vector3 = house["pos"]
	_look(door + Vector3(-5.5, 2.2, 3.5), door + Vector3(2, 1.6, 0))
	await _shot("15_maison_avant")
	player.global_position = door + Vector3(0, 1.2, 0)
	await _wait(15)
	await _tap("interact")
	await _wait(14)
	await _shot("15b_marteau")
	await _until(func() -> bool: return not bool(town.get("busy")), 500)
	_check("la maison est réparée", (town.get("repaired") as Array) == [0])
	await _shot("16_maison_apres")
	shop.call("open", 0)
	shop.set("rayon", (shop.call("names") as Array).find("DÉFENSES"))
	for k in range(4):
		shop.set("selected", k)
		shop.call("buy")
	_check("le village a ses quatre défenses (force %d)" % int(town.call("strength", 0)), int(town.call("strength", 0)) == 13)
	shop.call("close")
	var gate: Vector3 = town.call("entrance", 0)
	_look(gate + Vector3(-9, 4.5, -16), gate + Vector3(2, 1.5, 2))
	await _shot("17_defenses_village")
	# La nuit : le journal raconte
	var iron := int(main.get("ferraille"))
	town.call("night", true)
	print("journal : ", town.call("report"))
	_check("la ferme rapporte", int(main.get("ferraille")) == iron + int(town.call("income")) and int(town.call("income")) == 37)
	_check("moins d'ennemis dans un secteur repris", bool(main.call("secured", Vector3(-20, 1, 0))) and int(main.call("_enemy_target")) <= 1)
	(main.get("discovered") as Array).append(1)
	(main.get("map_view") as Control).visible = true
	await _wait(3)
	await _shot("18_carte")
	# Sauvegarder, puis tout retrouver
	main.call("save_game", 2)
	var old_work: Dictionary = JSON.parse_string(JSON.stringify(work.call("state")))
	var old_town: Dictionary = JSON.parse_string(JSON.stringify(town.call("state")))
	main.free()
	await _wait(2)
	await _start()
	await _wait(10)
	_check("le travail est retrouvé", JSON.parse_string(JSON.stringify(work.call("state"))) == old_work)
	_check("les bâtiments sont retrouvés", JSON.parse_string(JSON.stringify(town.call("state"))) == old_town)
	_check("le champ et les vaches aussi", (work.get("fields") as Array).size() == 1 and (town.get("animals") as Array).size() == 7)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
