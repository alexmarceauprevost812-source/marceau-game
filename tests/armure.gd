extends SceneTree
# Le gilet à 3 plaques d'armure : mise en place, coups reçus, magasin, butin, sauvegarde.

var main: Node
var player: CharacterBody3D


func _check(what: String, ok: bool) -> void:
	print(("OK      " if ok else "ERROR   ") + what)


func _wait(frames: int) -> void:
	for i in range(frames):
		await physics_frame
	await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/armure_%s.png" % name)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	await _wait(30)
	player = main.get("player")
	_check("au départ : pas d'armure", float(player.get("armor")) == 0.0)
	main.call("_take_pickup", 0)
	await _wait(5)
	_check("avec la première arme : 3 plaques", int(player.get("plates")) == 3)
	for e in get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	player.global_position = Vector3(0, 1, 14)
	player.rotation.y = 0.0
	# Touche X gardée enfoncée : les trois plaques à la suite
	Input.action_press("plate")
	await _wait(30)
	await _shot("plaque_1")
	await _wait(24)
	await _shot("plaque_2")
	_check("pas encore mise à mi-chemin", float(player.get("armor")) == 0.0 and float(player.get("plate_time")) > 0.0)
	await _wait(270)
	Input.action_release("plate")
	_check("3 couches en gardant X enfoncé", float(player.get("armor")) == 150.0 and int(player.get("plates")) == 0 and int(player.call("layers")) == 3)
	_check("pas de quatrième couche", int(player.call("add_plates", 1)) == 1 and not bool(player.call("start_plate")))
	player.call("take_damage", 70)
	_check("70 de dégâts : une plaque casse, santé intacte", float(player.get("armor")) == 80.0 and int(player.call("layers")) == 2 and float(player.get("health")) == 100.0)
	await _wait(3)
	await _shot("deux_couches")
	player.call("take_damage", 100)
	_check("100 de plus : armure finie, 20 sur la santé", float(player.get("armor")) == 0.0 and float(player.get("health")) == 80.0)
	_check("une plaque de rechange", bool(player.call("start_plate")))
	await _wait(100)
	_check("remise : une couche", float(player.get("armor")) == 50.0 and int(player.get("plates")) == 0)
	_check("plus de plaque : refusé", not bool(player.call("start_plate")))
	# Magasin
	var shop: Control = main.get("magasin")
	main.set("ferraille", 100)
	shop.call("open")
	shop.call("change", (shop.call("names") as Array).find("PROTECTION"))
	await _wait(3)
	await _shot("magasin")
	_check("achat d'une plaque : 20", bool(shop.call("buy")) and int(main.get("ferraille")) == 80 and int(player.get("plates")) == 1)
	shop.call("move", 1)
	_check("achat de trois plaques : 50", bool(shop.call("buy")) and int(main.get("ferraille")) == 30 and int(player.get("plates")) == 4)
	_check("trois de plus : pas assez de place, rien payé", not bool(shop.call("buy")) and int(main.get("ferraille")) == 30)
	player.call("add_plates", 9)
	shop.call("move", 1)
	_check("5 au maximum, rien de payé en trop", int(player.get("plates")) == 5 and not bool(shop.call("buy")) and int(main.get("ferraille")) == 30)
	shop.call("close")
	# Un soldat d'élite en laisse toujours une
	player.set("plates", 2)
	var elite: CharacterBody3D = main.call("_make_enemy", Vector3(0, 1, 8), true, player, true)
	main.call("_on_soldier_down", elite, true)
	elite.queue_free()
	var found := -1
	var pickups: Array = main.get("pickups")
	for i in range(pickups.size()):
		if String(pickups[i]["mod"]) == "plaque":
			found = i
	_check("le soldat d'élite laisse une plaque", found >= 0)
	if found >= 0:
		var spot: Vector3 = pickups[found]["pos"]
		player.global_position = Vector3(spot.x, 1.0, spot.z + 1.8)
		player.rotation.y = 0.0
		await _wait(4)
		await _shot("au_sol")
		main.call("_take_pickup", found)
	_check("plaque ramassée", int(player.get("plates")) == 3)
	main.call("save_game", 2)
	main.queue_free()
	await _wait(3)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	await _wait(20)
	player = main.get("player")
	_check("sauvegarde : armure et plaques gardées", float(player.get("armor")) == 50.0 and int(player.get("plates")) == 3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	print("ARMURE TERMINE")
	quit()
