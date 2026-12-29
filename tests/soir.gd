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
	player.call("give_weapon", 5)
	player.call("give_weapon", 1)
	player.call("_select", 0)
	player.call("apply_mod", "piece_ressort_3")
	for kind in ["viseur", "poignee", "silencieux"]:
		player.call("apply_mod", kind)
	# Des trouvailles : un coffre, un soldat, une peinture sur le chemin
	var picks: Array = main.get("pickups")
	main.call("_add_mod_pickup", "plaque", "Plaque d'armure", Vector3.ZERO, Color.WHITE, "soldats")
	main.call("_take_pickup", picks.size() - 1)
	main.call("_add_mod_pickup", "piece_culasse_3", "Culasse niveau rouge", Vector3.ZERO, Color.WHITE, "soldats")
	main.call("_take_pickup", picks.size() - 1)
	main.call("_add_mod_pickup", "peinture_6", "Camouflage neige", Vector3.ZERO, Color.WHITE)
	main.call("_take_pickup", picks.size() - 1)
	for i in range(picks.size()):
		if String(picks[i]["mod"]) == "coffre" and int(picks[i]["chest"]) == 0:
			main.call("_take_pickup", i)
			break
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
	await create_timer(6.0).timeout      # le livre, l'incantation et le bouclier

	_check("1 : le journal s'ouvre", await _until_step(0) and soir.visible)
	var journal: Control = soir.get("journal")
	await _wait(150)
	await _shot("journal_ecrit")
	var left: Label = (journal.get("labels") as Array)[1]
	_check("il s'écrit lettre par lettre", left.visible_ratio > 0.0 and left.visible_ratio < 1.0)
	await _press("jump")
	_check("une touche montre tout, sans tourner la page", left.visible_ratio == 1.0 and int(soir.get("step")) == 0)
	var found: String = ((journal.get("labels") as Array)[3] as Label).text
	print(found)
	_check("coffre, soldat et chemin notés", found.contains("Dans les coffres :\n   - chargeur vide") and found.contains("Sur les soldats :\n   - plaque d'armure\n   - culasse rouge") and found.contains("Sur mon chemin :"))
	for l in (journal.get("labels") as Array):
		_check("texte dans la page", (l as Label).size.x <= 399.0 and (l as Label).position.y + (l as Label).size.y < 768.0 - 100.0)
	await _shot("journal")
	await _press("jump")
	_check("2 : l'atelier", await _until_step(1))
	var bench: Control = soir.get("atelier")
	await _wait(70)
	_check("l'arme est démontée sur le tapis", bool(bench.get("apart")) and (bench.get("homes") as Dictionary).size() >= 8)
	bench.call("change", 1)
	await _wait(50)
	_check("ressort rouge monté", int(smg["levels"]["ressort"]) == 3)
	bench.call("move", 1)
	bench.call("change", 1)
	bench.call("move", 4)
	await _wait(50)
	await _shot("atelier")
	bench.call("paint")
	var ev := InputEventAction.new()
	ev.action = "reload"
	ev.pressed = true
	bench.call("_input", ev)
	await _wait(60)
	_check("R : l'arme est remontée", not bool(bench.get("apart")))
	await _shot("atelier_montee")
	bench.call("choose_weapon", 4)
	await _wait(60)
	_check("autre arme sur le tapis", int(player.get("current")) == 4 and bool(bench.get("apart")))
	await _shot("atelier_pistolet")
	bench.call("choose_weapon", 5)
	await _wait(60)
	await _shot("atelier_revolver")
	bench.call("next_weapon")
	_check("E : arme suivante", int(player.get("current")) == 0)
	bench.call("choose_weapon", 1)
	await _wait(10)
	await _shot("atelier_carabine")
	bench.call("choose_weapon", 0)
	_check("le joueur reste au camp", bool(player.get("frozen")))
	await _press("jump")
	_check("3 : les chargeurs", await _until_step(2))
	await _shot("chargeurs")
	await _wait(60)
	var full := int(smg["ammo"]) == int(smg["mag"])
	for n in (smg["mags"] as Array):
		full = full and int(n) == int(smg["mag"])
	_check("tous les chargeurs sont pleins", full and int(soir.get("filled")) == 4)
	var before := cam.transform
	await _press("jump")
	_check("4 : la carte sur parchemin", await _until_step(3))
	var paper: Control = soir.get("paper")
	await _wait(60)
	var here_places: Array = (main.get("world") as Node).get("places")
	_check("destination proposée : un village ennemi", String(here_places[int(paper.get("aim"))]["type"]) == "village" and paper.visible)
	await _shot("parchemin")
	var first_aim := int(paper.get("aim"))
	await _press("move_right")
	_check("D : autre destination", int(paper.get("aim")) != first_aim)
	await _press("move_left")
	_check("A : retour à la première", int(paper.get("aim")) == first_aim)
	soir.set("go", 1)
	soir.call("_leave")
	_check("en partant, la destination devient le plan", (main.get("plan") as Array) == [first_aim])
	(main.get("plan") as Array).clear()
	soir.set("go", 0)
	soir.call("_enter")
	await _press("interact")
	_check("E : étape ajoutée", (main.get("plan") as Array) == [first_aim])
	await _press("interact")
	_check("E encore : étape enlevée", (main.get("plan") as Array).is_empty())
	var key := InputEventKey.new()
	key.physical_keycode = KEY_L
	key.pressed = true
	soir.call("_input", key)
	_check("L : la carte au laser", bool(soir.get("laser")) and not paper.visible and soir.get("table") != null)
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
	soir.call("_input", key)
	await _wait(60)
	await _shot("parchemin_etapes")
	soir.call("_input", key)
	await _wait(5)
	table = soir.get("table")
	var last_stop: Vector3 = places[stops[2]]["pos"]
	table.call("move_cursor", Vector2(last_stop.x, last_stop.z) - (table.get("cursor") as Vector2))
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
	for i in range(places.size()):
		if i % 2 == 0 and not (main.get("discovered") as Array).has(i):
			(main.get("discovered") as Array).append(i)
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
