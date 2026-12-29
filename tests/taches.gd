extends "res://tests/partie.gd"
# E pour parler, tâche cliquée à la souris, liste du soir dans le journal, effet des tâches, Caps Lock.

var folk: Node


func _caps(down: bool) -> void:
	# La vraie touche, comme le clavier l'envoie
	var e := InputEventKey.new()
	e.physical_keycode = KEY_CAPSLOCK
	e.keycode = KEY_CAPSLOCK
	e.pressed = down
	Input.parse_input_event(e)
	await _wait(3)


func _click(b: Button) -> void:
	# Un vrai clic au milieu du bouton
	var at := b.get_global_transform_with_canvas() * (b.size * 0.5)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = root.get_final_transform() * at
		e.global_position = e.position
		root.push_input(e)
		await process_frame


func _button(sheet: Control, text: String, n: int) -> Button:
	var found: Array = sheet.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion() and (c as Button).text == text)
	return found[n]


func _survivor(kind: String) -> CharacterBody3D:
	var a: CharacterBody3D = (load("res://scripts/ally.gd") as GDScript).new()
	a.set("player", player)
	a.set("kind", kind)
	a.position = player.global_position + Vector3(0, 0.1, -2.4)
	main.add_child(a)
	main.call("_connect_ally", a)
	return a


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	await _start()
	folk = main.get("taches")
	main.call("_take_pickup", 0)
	main.set("day_length", 100000.0)
	(main.get("site_state") as Array).fill(2)
	player.global_position = Vector3(8, 1, 48)
	player.rotation.y = 0.0
	_calm()
	await _wait(20)
	# Caps Lock : tenu = courir, deux appuis = sprinter
	Input.action_press("move_forward")
	await _caps(true)
	await _wait(25)
	var run := Vector2(player.velocity.x, player.velocity.z).length()
	await _caps(false)
	await _wait(25)
	var still_on := Vector2(player.velocity.x, player.velocity.z).length()
	_check("un appui sur Caps Lock : on court, même relâché (%.1f m/s)" % still_on, run > 6.0 and still_on > 6.0)
	# Viser : pause, puis la course reprend
	player.set("hold_aim", true)
	await _wait(35)
	var aimed := Vector2(player.velocity.x, player.velocity.z).length()
	player.set("hold_aim", false)
	await _wait(35)
	var after := Vector2(player.velocity.x, player.velocity.z).length()
	_check("viser ralentit (%.1f), puis la course reprend (%.1f)" % [aimed, after], aimed < run - 1.0 and after > 6.0)
	await _caps(true)
	await _caps(false)
	await _wait(25)
	var walk := Vector2(player.velocity.x, player.velocity.z).length()
	_check("un autre appui : on marche (%.1f m/s)" % walk, walk < run - 1.0)
	await _caps(true)
	await _caps(false)
	await _caps(true)
	await _wait(25)
	var fast := Vector2(player.velocity.x, player.velocity.z).length()
	_check("deux appuis : sprint (%.1f m/s)" % fast, fast > run + 1.0)
	await _caps(false)
	await _wait(25)
	_check("le sprint continue, touche relâchée", int(player.get("pace")) == 2 and Vector2(player.velocity.x, player.velocity.z).length() > run + 1.0)
	player.set("stamina", 0.5)
	await _wait(10)
	_check("plus de souffle : on marche", int(player.get("pace")) == 0)
	player.set("stamina", 100.0)
	await _wait(5)
	await _caps(true)
	await _caps(false)
	Input.action_release("move_forward")
	await _wait(50)
	_check("arrêté : la course se coupe", int(player.get("pace")) == 0)
	# Un homme, une femme, un enfant
	player.global_position = Vector3(8, 1, 48)
	player.rotation.y = 0.0
	await _wait(15)
	var menu: Control = main.get("task_menu")
	var man := _survivor("homme")
	await _wait(10)
	await _tap("interact")
	_check("E ouvre le menu et arrête la partie", menu.visible and paused)
	for i in range(40):
		await process_frame
	await _shot("30_menu_taches")
	await _press("ui_cancel")
	_check("Échap : plus tard", not menu.visible and not paused and String(man.get("role")) == "")
	await _wait(20)
	await _tap("interact")
	await _click((menu.get("buttons") as Dictionary)["bucheron"])
	_check("un clic donne la tâche", String(man.get("role")) == "bucheron" and int(folk.call("count", "bucheron")) == 1 and not paused)
	_check("la voix répond", (menu.get("voice") as AudioStreamPlayer).playing)
	await _wait(30)
	man.queue_free()
	var woman := _survivor("femme")
	await _wait(10)
	await _tap("interact")
	await _click((menu.get("buttons") as Dictionary)["equipe"])
	_check("une femme peut rejoindre l'équipe", int(main.get("team")) == 1 and (woman.get("gun") as Node3D).visible)
	await _wait(40)
	await _shot("31_equipe")
	var child := _survivor("enfant")
	await _wait(10)
	await _tap("interact")
	_check("un enfant va à l'abri, sans menu", not menu.visible and String(child.get("role")) == "refugie")
	child.queue_free()
	for v in ["merci", "equipe", "refugie", "batisseur", "garde", "bucheron", "mineur", "fermier", "tireur", "pigeon", "camion"]:
		for k in ["homme", "femme"]:
			if not ResourceLoader.exists("res://assets/voix/villageois/%s_%s.wav" % [k, v]):
				_check("voix %s %s" % [k, v], false)
	# Du monde pour chaque tâche
	for job in ["mineur", "batisseur", "batisseur", "batisseur", "fermier", "tireur", "pigeon", "camion", "garde", "refugie", "refugie"]:
		folk.call("add", "homme" if int(folk.get("next_id")) % 2 == 0 else "femme", job)
	(main.get("village_state") as Array)[0] = 2
	world.call("village_freed", 0)
	town.call("_raise", "tireur", 0)
	town.call("_raise", "tireur", 0)
	(town.get("farm_built") as Array).append("poulailler")
	main.call("sync_people")
	await _wait(80)
	_check("une tour sur deux a son tireur", int(town.get("manned")) == 1 and (town.get("towers")[0]["guard"] as Node3D).visible and not (town.get("towers")[1]["guard"] as Node3D).visible)
	_check("la force compte la tour vide et le garde (%d)" % int(town.call("strength", 0)), int(town.call("strength", 0)) == 2 + 2 - 1 + 1)
	# Le pigeon avertit
	var foe: Node3D = main.call("_make_enemy", player.global_position + Vector3(50, 0, 0), true, player)
	foe.set_physics_process(false)
	foe.global_position = player.global_position + Vector3(50, 0, 0)
	folk.set("watch", 0.0)
	await _wait(3)
	_check("le pigeon avertit", foe.has_meta("signaled"))
	await _shot("32_pigeon")
	_calm()
	# Le travail d'une journée
	work.set("bois", 30)
	work.set("fer", 0)
	main.set("ferraille", 0)
	folk.call("work_day")
	print(folk.get("lines"), " bois ", work.get("bois"), " fer ", work.get("fer"), " ferraille ", main.get("ferraille"))
	_check("bois, fer, ferraille et une maison réparée", int(work.get("bois")) == 15 and int(work.get("fer")) == 2 and int(main.get("ferraille")) == 10 and (town.get("repaired") as Array).size() == 1)
	# Le soir : la liste dans le journal
	var soir: Control = main.get("soir")
	soir.call("run", main.call("_day_report"), 0.0)
	await _until(func() -> bool: return int(soir.get("step")) == 0, 100)
	var journal: Control = soir.get("journal")
	await _press("jump")
	_check("premier Espace : tout est écrit", int(soir.get("step")) == 0 and not (journal.get("sheet") as Control).visible)
	await _wait(60)
	await _shot("33_journal")
	await _press("jump")
	var sheet: Control = journal.get("sheet")
	var written := sheet.get_children().filter(func(c: Node) -> bool: return c is Label and (c as Label).text != "").map(func(c: Node) -> String: return (c as Label).text)
	_check("les noms et les tâches sont écrits", written.has(String((folk.get("people") as Array)[0]["name"])) and written.has("Piocher") and written.has("Tireur d'élite"))
	_check("deuxième Espace : les gens", sheet.visible and int(soir.get("step")) == 0)
	await _wait(5)
	await _shot("34_gens")
	var before := int(folk.call("count", "bucheron"))
	await _click(_button(sheet, "+", 3))
	await _wait(2)
	_check("+ : une personne de plus au bois", int(folk.call("count", "bucheron")) == before + 1)
	var team := int(folk.call("count", "equipe"))
	await _click(_button(sheet, "-", 0))
	await _wait(2)
	_check("- : une personne de moins dans l'équipe", int(folk.call("count", "equipe")) == team - 1)
	var one: Dictionary = (folk.get("people") as Array)[0]
	var old := String(one["job"])
	await _click(_button(sheet, ">", 0))
	await _wait(2)
	_check("> change la tâche de %s : %s puis %s" % [one["name"], old, one["job"]], String(one["job"]) != old)
	await _shot("35_gens_apres")
	await _press("jump")
	_check("ensuite l'atelier", await _until(func() -> bool: return int(soir.get("step")) == 1, 100))
	for i in range(3):
		await _press("jump")
		await _wait(20)
	await _until(func() -> bool: return not soir.visible, 100)
	main.call("sync_people")
	await _wait(3)
	_check("l'équipière est repartie au camp", int(main.get("team")) == 0 and not is_instance_valid(woman))
	var guards := get_nodes_in_group("allies").filter(func(a: Node) -> bool: return String(a.get("role")) == "garde")
	_check("le garde est au camp", guards.size() == 1)
	# Tout est gardé
	main.call("save_now")
	var list := JSON.stringify(folk.get("people"))
	main.queue_free()
	await _wait(5)
	await _start()
	folk = main.get("taches")
	_check("la liste est gardée", JSON.stringify(folk.get("people")) == list)
	await _wait(10)
	_check("les gardes reviennent une seule fois", get_nodes_in_group("allies").filter(func(a: Node) -> bool: return String(a.get("role")) == "garde").size() == 1)
	print("TACHES TERMINE")
	quit()
