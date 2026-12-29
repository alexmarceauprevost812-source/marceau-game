extends "res://tests/travail.gd"
# Sauvegarder quand on veut (menu Échap et F5), sons, tour de tireur, villageois.


func _press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	root.push_input(e)
	await process_frame


func _photo(title: String, from: Vector3, to: Vector3) -> void:
	_look(from, to)
	await _wait(12)
	await _shot(title)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	for n in ["arbre_tombe", "canne_peinture", "vache_meugle", "cochon_grogne", "poule_glousse", "bouclier_ouvre", "bouclier_ferme", "bouclier_bourdonne_boucle", "camion_moteur_boucle"]:
		var st: AudioStreamWAV = load("res://scripts/sons.gd").stream(n)
		if st == null or st.get_length() < 0.2 or (String(n).ends_with("_boucle") and (st.loop_mode != AudioStreamWAV.LOOP_FORWARD or st.loop_end < 1000)):
			_check("son " + n, false)
	await _start()
	cam = Camera3D.new()
	cam.fov = 65.0
	cam.far = 3000.0
	root.add_child(cam)
	_check("avant de prendre l'arme : pas de sauvegarde", String(main.call("save_now")) != "" and not FileAccess.file_exists("user://sauvegarde_test.json"))
	main.call("_take_pickup", 0)
	(main.get("site_state") as Array).fill(2)
	_calm()
	await _wait(20)
	# Menu Échap
	var pause: Control = main.get("pause")
	main.call("open_pause")
	await process_frame
	_check("Échap ouvre le menu et arrête la partie", pause.visible and paused)
	await _shot("20_menu")
	await _press("ui_cancel")
	_check("Échap referme le menu", not pause.visible and not paused)
	# Une journée bien entamée
	main.set("clock", float(main.get("day_length")) * 0.5)
	main.set("today_kills", 7)
	main.set("found_today", {"coffres": ["viseur"]})
	main.set("ferraille", 77)
	for who in [["femme", "refugie"], ["homme", "bucheron"], ["femme", "mineur"], ["homme", "batisseur"], ["homme", "tireur"]]:
		(main.get("taches") as Node).call("add", who[0], who[1])
	work.set("today_planks", 9)
	(main.get("village_state") as Array)[0] = 2
	(town.get("built") as Dictionary)[0] = []
	town.call("_raise", "tireur", 0)
	var i := 0
	while int((world.get("houses") as Array)[i]["village"]) != 0:
		i += 1
	player.global_position = Vector3(12, 1, 30)
	player.rotation.y = 1.2
	player.set("health", 60)
	player.set("magic", "water")
	(player.get("weapons") as Array)[0]["ammo"] = 11
	_calm()
	await _wait(5)
	var at: Vector3 = player.global_position
	await _tap("save_now")
	_check("F5 sauvegarde", FileAccess.file_exists("user://sauvegarde_test.json"))
	var hour := String(main.call("game_time"))
	cam.reparent(root)
	main.queue_free()
	await _wait(5)
	await _start()
	_calm()
	print("reprise : ", main.call("game_time"), " ", player.global_position, " avant ", hour, " ", at)
	_check("même heure", absf(float(main.get("clock")) / float(main.get("day_length")) - 0.5) < 0.02)
	_check("même place, même regard", player.global_position.distance_to(at) < 1.0 and absf(player.rotation.y - 1.2) < 0.05)
	_check("même santé, même magie, mêmes balles", absf(float(player.get("health")) - 60.0) < 3.0 and String(player.get("magic")) == "water" and int((player.get("weapons") as Array)[0]["ammo"]) == 11)
	_check("la journée continue (journal, planches, ferraille)", int(main.get("today_kills")) == 7 and (main.get("found_today") as Dictionary).has("coffres") and int(work.get("today_planks")) == 9 and int(main.get("ferraille")) == 77)
	_check("la sirène du matin ne sonne pas", not (main.get("siren") as AudioStreamPlayer).playing)
	(main.get("site_state") as Array).fill(2)
	# La tour et son tireur
	var towers: Array = town.get("towers")
	_check("la tour est encore là", towers.size() == 1)
	var tower: Node3D = towers[0]["node"]
	var foot: Vector3 = towers[0]["foot"]
	player.global_position = foot + Vector3(0, 1.0, 0)
	player.velocity = Vector3.ZERO
	_calm()
	await _wait(5)
	var free := PhysicsRayQueryParameters3D.create(foot + Vector3(0, 6, 0), foot + Vector3(0, 0.3, 0), 1, [player.get_rid()])
	_check("pied de l'échelle libre", player.get_world_3d().direct_space_state.intersect_ray(free).is_empty())
	await _tap("interact")
	await _wait(25)
	_check("E monte dans la tour, on tient debout (%.1f m)" % player.global_position.y, player.global_position.y > 4.9)
	var out := tower.global_transform.basis.z
	await _photo("21_tour", tower.global_position + out * 13 + out.cross(Vector3.UP) * 7 + Vector3(0, 4, 0), tower.global_position + Vector3(0, 4, 0))
	await _photo("22_tireur", tower.global_position + out * 6 + out.cross(Vector3.UP) * 3 + Vector3(0, 7, 0), tower.global_position + Vector3(0, 5.6, 0))
	await _tap("interact")
	await _wait(15)
	_check("E redescend", player.global_position.y < 2.5)
	main.call("_spawn_enemy")
	await _wait(3)
	var list := get_nodes_in_group("enemies")
	_check("un ennemi pour le tireur", not list.is_empty())
	if not list.is_empty():
		var target := list[0] as CharacterBody3D
		target.set_physics_process(false)
		target.global_position = tower.global_position + out * 26 + Vector3(0, 1.0, 0)
		var id := target.get_instance_id()
		var before := int(target.get("health"))
		var shot := await _until(func() -> bool: return not is_instance_id_valid(id) or int((instance_from_id(id) as Node).get("health")) < before, 500)
		_check("le tireur touche l'ennemi", shot)
	_calm()
	# Les villageois
	town.call("_settle", i)
	var v: Node3D = (town.get("people") as Array).back()
	player.global_position = v.global_position + Vector3(2.5, 1.0, 1.0)
	var hello := await _until(func() -> bool: return String((v.get("anim") as AnimationPlayer).current_animation) == "saluer", 90)
	_check("la personne du village salue", hello)
	await _photo("23_salue", v.global_position + (player.global_position - v.global_position).normalized() * 3.2 + Vector3(0.8, 0.9, 0.8), v.global_position + Vector3(0, 1.0, 0))
	var begin := v.global_position
	var walked := await _until(func() -> bool: return v.global_position.distance_to(begin) > 0.8, 2400)
	print("promenade : attente ", v.get("wait"), " but ", v.get("goal"), " maison ", v.get("home"), " place ", v.global_position, " cachée ", v.get("hiding"))
	_check("elle se promène", walked)
	main.call("_spawn_enemy")
	await _wait(2)
	for e in get_nodes_in_group("enemies"):
		(e as Node).set_physics_process(false)
		(e as Node3D).global_position = v.global_position + Vector3(9, 1, 0)
	var hid := await _until(func() -> bool: return not v.visible, 400)
	_check("elle se cache quand un ennemi approche", hid)
	_calm()
	_check("elle ressort après", await _until(func() -> bool: return v.visible, 200))
	# Réfugiés au Camp 54
	player.global_position = Vector3(-10, 1, 34)
	await _until(func() -> bool: return (town.get("camp_people") as Array).size() == 4, 200)
	_check("4 réfugiés se promènent au camp", (town.get("camp_people") as Array).size() == 4)
	await _photo("24_camp", Vector3(-9, 2.2, 35), Vector3(-15, 1, 28))
	print("PARTIE TERMINE")
	quit()
