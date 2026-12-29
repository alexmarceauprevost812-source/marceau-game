extends SceneTree
# Le menu du soir : rapport, armes, chargeurs, carte au laser et plan de marche. Images et règles.

var main: Node
var soir: Control


func _check(what: String, ok: bool) -> void:
	print(("OK      " if ok else "ERROR   ") + what)


func _wait(frames: int) -> void:
	for i in range(frames):
		await physics_frame
	await process_frame


func _shot(name: String) -> void:
	await _wait(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/soir_%s.png" % name)


func _press(action: String) -> void:
	# Une vraie touche, qui passe par le même chemin que le clavier du joueur
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	soir.call("_input", ev)
	await _wait(3)


func _until_step(step: int) -> bool:
	var frames := 0
	while int(soir.get("step")) != step and frames < 500:
		frames += 1
		await physics_frame
	return int(soir.get("step")) == step


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(30)
	var player: CharacterBody3D = main.get("player")
	soir = main.get("soir")
	main.set("evening_auto", false)
	main.call("_take_pickup", 0)
	player.call("give_weapon", 4)
	player.call("_select", 0)
	player.call("apply_mod", "piece_ressort_3")
	player.call("_select", 0)
	var smg: Dictionary = (player.get("weapons") as Array)[0]
	smg["ammo"] = 3
	(smg["mags"] as Array)[0] = 0
	(smg["mags"] as Array)[1] = 11
	player.global_position = Vector3(0, 1.0, 14.0)
	player.rotation.y = 0.4
	for e in get_nodes_in_group("enemies"):
		(e as Node).queue_free()
	main.set("clock", float(main.get("day_length")) + 1.0)
	await _wait(10)
	var cam: Camera3D = player.get("camera")
	main.call("open_book")

	_check("1 : le rapport s'ouvre", await _until_step(0) and soir.visible)
	await _shot("rapport")
	await _press("jump")
	_check("2 : les armes", await _until_step(1))
	await _shot("armes")
	await _press("interact")
	var bench: Control = main.get("etabli")
	_check("E ouvre l'établi", bench.visible)
	await _wait(60)
	await _shot("etabli")
	bench.call("change", 1)
	bench.call("close")
	await _wait(5)
	_check("établi fermé : pièce montée, retour au menu, joueur figé", not bench.visible and soir.visible and int(smg["levels"]["ressort"]) == 3 and bool(player.get("frozen")))
	await _press("jump")
	_check("3 : les chargeurs", await _until_step(2))
	await _shot("chargeurs")
	await _wait(60)
	var full := int(smg["ammo"]) == int(smg["mag"])
	for n in (smg["mags"] as Array):
		full = full and int(n) == int(smg["mag"])
	_check("tous les chargeurs sont pleins", full and int(soir.get("filled")) == 3)
	var before := cam.transform
	await _press("jump")
	_check("4 : la carte au laser", await _until_step(3))
	await _wait(75)
	await _shot("laser_dessine")
	await _wait(80)
	# Choisir deux étapes en visant les lieux sur la carte
	var table: Node3D = soir.get("table")
	var places: Array = (main.get("world") as Node).get("places")
	var stops: Array[int] = []
	for title in ["Sainte-Aurore", "Pont-des-Sapins", "Val-Lunaire"]:
		for i in range(places.size()):
			if String(places[i]["name"]) == title:
				stops.append(i)
	for i in stops:
		var p: Vector3 = places[i]["pos"]
		table.call("move_cursor", Vector2(p.x, p.z) - (table.get("cursor") as Vector2))
		await _press("interact")
	_check("trois étapes dans le plan", (main.get("plan") as Array) == stops)
	await _shot("carte")
	await _press("interact")
	_check("E encore : l'étape est enlevée", (main.get("plan") as Array).size() == 2)
	await _press("jump")
	await _wait(120)
	_check("matin du jour 2", int(main.get("day")) == 2 and not bool(main.get("resting")) and not soir.visible)
	_check("la vue et les commandes sont revenues", cam.transform.origin.is_equal_approx(before.origin) and not bool(player.get("frozen")))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://sauvegarde_test.json"))
	_check("plan et arme modifiée sauvegardés", (data["plan"] as Array).size() == 2 and int(data["weapons"][0]["levels"]["ressort"]) == 3)
	await _wait(70)
	await _shot("matin")
	(main.get("map_view") as Control).visible = true
	await _shot("carte_m")
	(main.get("map_view") as Control).visible = false
	player.global_position = (places[stops[0]]["pos"] as Vector3) + Vector3(0, 1, 0)
	await _wait(75)
	_check("étape atteinte : on passe à la suivante", (main.get("plan") as Array) == [stops[1]])
	# Reprise de la sauvegarde
	main.queue_free()
	await _wait(5)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(20)
	_check("partie reprise : le plan est là", (main.get("plan") as Array).size() == 2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	print("SOIR TERMINE")
	quit()
