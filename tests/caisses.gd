extends SceneTree
# Coffre et caisses en 3D : fermés, ouverts avec l'objet qui sort, refusés, et ouverts à la reprise d'une partie.

var main: Node
var player: CharacterBody3D
var cam: Camera3D


func _check(what: String, ok: bool) -> void:
	print(("OK      " if ok else "ERROR   ") + what)


func _wait(n: int) -> void:
	for i in range(n):
		await physics_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/caisses_%s.png" % name)


func _pickup(kind: String, id: int = -1) -> int:
	var picks: Array = main.get("pickups")
	for i in range(picks.size()):
		if String(picks[i]["mod"]) == kind and (id < 0 or int(picks[i]["id"]) == id):
			return i
	return -1


func _lid(model: Node3D) -> float:
	return (model.find_child("couvercle", true, false) as Node3D).rotation.x


func _look(model: Node3D) -> void:
	cam.look_at_from_position(model.to_global(Vector3(0.75, 1.15, 1.5)), model.to_global(Vector3(0, 0.45, 0)), Vector3.UP)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(30)
	player = main.get("player")
	main.call("_take_pickup", 0)
	(main.get("hud") as CanvasLayer).visible = false
	(player.get("holder") as Node3D).visible = false
	cam = Camera3D.new()
	cam.fov = 50
	root.add_child(cam)
	cam.current = true
	var world: Node3D = main.get("world")
	var opened: Array = []
	for kind in ["coffre", "ravitaillement", "munitions"]:
		var i := _pickup(kind)
		var pick: Dictionary = (main.get("pickups") as Array)[i]
		var id := int(pick["id"])
		var list := "chests" if kind == "coffre" else "crates"
		var number := int(pick["chest"] if kind == "coffre" else pick["crate"])
		var model: Node3D = (world.get(list) as Array)[number]["model"]
		player.global_position = (pick["pos"] as Vector3) + Vector3(-6, 0.2, 0)
		_look(model)
		var closed := _lid(model)
		await _wait(10)
		await _shot(kind + "_ferme")
		if kind != "coffre":
			# En pleine forme et chargeurs pleins : la caisse refuse et reste là
			player.set("health", 100.0)
			player.set("stamina", 100.0)
			player.set("mana", 100.0)
			player.call("fill_magazines")
			main.call("_take_pickup", i)
			await _wait(35)
			var ajar := absf(_lid(model) - closed) > 0.005
			await _wait(50)
			_check("%s : s'entrouvre puis se referme" % kind, ajar and absf(_lid(model) - closed) < 0.02 and _pickup(kind, id) >= 0)
			player.set("health", 40.0)
			((player.get("weapons") as Array)[0] as Dictionary)["ammo"] = 2
		main.call("_take_pickup", _pickup(kind, id))
		await _wait(100)
		await _shot(kind + "_ouvert")
		_check("%s : ouvert, objet sorti" % kind, absf(_lid(model) - closed) > 0.8 and _pickup(kind, id) < 0)
		opened.append([list, number, closed])
		player.set("health", 100000.0)   # les soldats du jour 1 tirent sur le joueur immobile
	await _wait(150)
	for o in opened:
		var inside := ((world.get(o[0]) as Array)[o[1]]["model"] as Node3D).find_child("contenu", true, false)
		_check("%s : l'objet et la lumière ont disparu" % o[0], inside.get_child_count() == 0)
	# Tous les objets possibles existent et ont une forme
	var ok := true
	for loot in ["chargeur_vide", "viseur", "poignee", "chargeur", "silencieux", "peinture_2", "peinture_3", "peinture_4", "sapin", "mag_court", "piece_ressort_4", "piece_culasse_4", "piece_canon_4", "piece_detente_4", "piece_crosse_4", "munitions", "ravitaillement"]:
		var node: Node3D = main.call("_loot_node", loot)
		if node.find_children("*", "MeshInstance3D", true, false).is_empty():
			ok = false
			print("ERROR sans forme : ", loot)
		node.free()
	_check("tous les objets ont une forme", ok)
	main.call("save_game", 2)
	main.queue_free()
	await _wait(10)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(10)
	for o in opened:
		var again: Node3D = ((main.get("world") as Node).get(o[0]) as Array)[o[1]]["model"]
		_check("reprise : %s déjà ouvert" % o[0], absf(_lid(again) - float(o[2])) > 0.8)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	print("CAISSES TERMINE")
	quit()
