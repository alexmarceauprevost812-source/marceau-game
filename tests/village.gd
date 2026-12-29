extends SceneTree
# Mode démo, reprise d'un village, base, magasin, sauvegarde et victoire. Enregistre des images.

var main: Node
var player: CharacterBody3D


func _shot(name: String) -> void:
	for i in range(3):
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/village_%s.png" % name)


func _wait(n: int) -> void:
	for i in range(n):
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("OK      " if ok else "ERROR   ") + what)


func _garrison(i: int) -> Array:
	return get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return int(e.get_meta("village", -1)) == i)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(20)
	player = main.get("player")
	main.call("_take_pickup", 0)
	_check("journée de 10 minutes", float(main.get("day_length")) == 600.0)
	var center := Vector3(0, 0, -80)
	player.global_position = center + Vector3(9.0, 1.0, 4.0)
	player.rotation.y = 0.0
	await _wait(70)
	var state: Array = main.get("village_state")
	var left: Array = main.get("village_left")
	_check("en entrant, la garnison défend (4 ennemis au jour 1)", state[0] == 1 and left[0] == 4 and _garrison(0).size() == 4)
	await _shot("ennemi")
	main.call("shop_near")
	_check("pas de magasin avant la reprise", not bool(main.call("shop_near")))
	# On fuit puis on revient avec un ennemi de moins : la garnison garde ce nombre
	player.set("health", 100.0)
	_garrison(0)[0].call("take_damage", 9999)
	await _wait(5)
	_check("un ennemi de moins", left[0] == 3)
	player.global_position = Vector3(200, 1, -400)
	await _wait(130)
	_check("on fuit : la garnison attend", state[0] == 0 and _garrison(0).is_empty() and left[0] == 3)
	player.global_position = center + Vector3(9.0, 1.0, 4.0)
	await _wait(70)
	_check("on revient : 3 ennemis", state[0] == 1 and _garrison(0).size() == 3)
	for e in _garrison(0):
		e.call("take_damage", 9999)
	await _wait(5)
	_check("sans les survivants, pas encore repris", state[0] == 1 and left[0] == 0)
	var sites: Array = main.get("site_state")
	for k in range(3):
		sites[k] = 2
	var before := int(main.get("ferraille"))
	await _wait(70)
	_check("village repris, +120 de ferraille", state[0] == 2 and int(main.get("ferraille")) >= before + 120)
	for e in get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	main.call("_fill_enemies")
	_check("personne ne rôde dans la base", get_nodes_in_group("enemies").is_empty())
	await _shot("base")
	player.global_position = center + Vector3(10.0, 1.0, -3.4)
	await _wait(5)
	_check("magasin et établi dans la base", bool(main.call("shop_near")))
	(main.get("hud") as CanvasLayer).visible = false
	(player.get("holder") as Node3D).visible = false
	await _shot("comptoir")
	player.global_position = center + Vector3(10.6, 1.0, -3.9)
	player.rotation.y = 0.85
	await _shot("vitrine")
	player.global_position = center + Vector3(8.2, 1.0, 0.0)
	player.rotation.y = -0.3
	await _shot("armurerie")
	player.global_position = center + Vector3(10.0, 1.0, -3.4)
	player.rotation.y = 0.0
	(player.get("holder") as Node3D).visible = true
	(main.get("hud") as CanvasLayer).visible = true
	await _wait(5)
	# Achats
	var shop: Control = main.get("magasin")
	main.set("ferraille", 250)
	shop.call("open")
	_check("achat du pistolet", bool(shop.call("buy")) and int(main.get("ferraille")) == 190 and bool((player.get("weapons") as Array)[4]["owned"]))
	_check("pas deux fois la même arme", not bool(shop.call("buy")) and int(main.get("ferraille")) == 190)
	await _shot("magasin")
	shop.call("move", 4)
	_check("trop cher : refusé, rien de payé", not bool(shop.call("buy")) and int(main.get("ferraille")) == 190)
	shop.call("change", 1)
	_check("chargeurs pleins : refusé, rien de payé", not bool(shop.call("buy")) and int(main.get("ferraille")) == 190)
	shop.call("move", 1)
	_check("chargeur de plus", bool(shop.call("buy")) and int(main.get("ferraille")) == 165)
	shop.call("change", 1)
	_check("viseur", bool(shop.call("buy")) and int(main.get("ferraille")) == 125)
	shop.call("move", 7)
	_check("canon bleu", bool(shop.call("buy")) and int(main.get("ferraille")) == 55 and (player.get("piece_stock")["canon"] as Array).has(2))
	await _shot("modifications")
	shop.call("change", 1)
	_check("peinture désert", bool(shop.call("buy")) and int(main.get("ferraille")) == 25)
	var ev := InputEventAction.new()
	ev.action = "workbench"
	ev.pressed = true
	shop.call("_input", ev)
	var bench: Control = main.get("etabli")
	_check("T au magasin : on passe à l'établi", not shop.visible and bench.visible and bool(player.get("frozen")))
	bench.call("close")
	_check("établi fermé, joueur libre", not bench.visible and not bool(player.get("frozen")))
	# La carte montre la base
	var map: Control = main.get("map_view")
	map.visible = true
	map.queue_redraw()
	await _shot("carte")
	map.visible = false
	# Sauvegarde et reprise
	main.call("save_game", 2)
	main.queue_free()
	await _wait(10)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(80)
	state = main.get("village_state")
	_check("reprise : village et ferraille gardés", state[0] == 2 and int(main.get("ferraille")) == 25)
	_check("reprise : on est dans la base, magasin ouvert", bool(main.call("shop_near")))
	_check("jour 2 : pas d'alarme dans la base", (main.get("alarm_state") as Array)[0] == 0)
	# Victoire : tous les villages
	for i in range(1, 8):
		state[i] = 2
	main.call("_refresh_goals")
	_check("victoire quand tous les villages sont repris", bool(main.get("won")))
	await _shot("victoire")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	print("VILLAGE TERMINE")
	quit()
