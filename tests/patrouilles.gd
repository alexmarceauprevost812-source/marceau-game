extends "res://tests/partie.gd"
# Patrouilles : tournée sur la route, repérage, appel radio, renforts, village signalé, pigeon, carte, sauvegarde.

var watch: Node


func _only(road: int, at: float, way: int) -> Dictionary:
	watch.call("clear")
	var p: Dictionary = watch.call("_make", road, 0.5, way, 3)
	p["at"] = at
	(watch.get("patrols") as Array).append(p)
	return p


func _place(at: Vector3, toward: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.rotation.y = atan2(-(toward.x - at.x), -(toward.z - at.z))
	player.set("since_shot", 9.0)
	player.set("health", 100.0)
	for e in get_nodes_in_group("enemies"):
		if int(e.get_meta("camp", 0)) != -4:
			e.remove_from_group("enemies")
			e.queue_free()


func _message() -> String:
	return String(((main.get("hud") as Node).get("message_label") as Label).text)


func _kill(m: Node) -> void:
	main.set("by_player", true)
	m.call("take_damage", 999)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_meta("patrouilles", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	await _start()
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.far = 3000.0
	root.add_child(cam)
	watch = main.get("patrouilles")
	_check("jour 1 : une patrouille, au centre", (watch.get("patrols") as Array).size() == 1 and int((watch.get("patrols") as Array)[0]["road"]) in [0, 3, 4])
	var camp: Vector3 = main.get("CAMP_POS")
	for day in [2, 4, 6, 12]:
		main.set("day", day)
		watch.call("new_day")
		var ok := true
		for p in (watch.get("patrols") as Array):
			for k in range(41):
				ok = ok and (watch.call("point", p["road"], lerpf(p["lo"], p["hi"], k / 40.0)) as Vector3).distance_to(camp) >= 145.0
		_check("jour %d : %d patrouilles, jamais près du Camp 54" % [day, (watch.get("patrols") as Array).size()], ok and (watch.get("patrols") as Array).size() == mini(1 + day / 2, 4))
	main.set("day", 1)
	main.call("_take_pickup", 0)
	(main.get("site_state") as Array).fill(2)
	(main.get("camp_state") as Array).fill(2)
	(main.get("village_state") as Array).fill(2)
	main.set("won", true)

	# 1. La tournée, vue de loin
	var p := _only(3, 60.0, 1)
	var a: Vector3 = watch.call("position_of", p)
	_place(a + Vector3(20, 1, 100), a)
	await _until(func() -> bool: return not (p["men"] as Array).is_empty(), 60)
	_check("les soldats apparaissent quand on approche", (p["men"] as Array).size() == 3)
	var from := float(p["at"])
	await _wait(480)
	var here: Vector3 = watch.call("position_of", p)
	var gap := 0.0
	for m in p["men"]:
		gap = maxf(gap, Vector2(m.global_position.x - here.x, m.global_position.z - here.z).length())
	print("tournée : ", float(p["at"]) - from, " m en 8 s, le plus loin à ", gap, " m")
	_check("ils marchent ensemble le long de la route", float(p["at"]) - from > 6.0 and gap < 9.0 and int(p["state"]) == 0)
	(main.get("hud") as CanvasLayer).visible = false
	var ahead: Vector3 = ((watch.call("point", 3, float(p["at"]) + 5.0) as Vector3) - here).normalized()
	await _photo("50_patrouille", here + ahead * 7.0 + Vector3(0, 1.7, 3.5), here + Vector3(0, 1.0, 0))
	(main.get("hud") as CanvasLayer).visible = true
	(player.get("camera") as Camera3D).current = true

	# 2. Repérés de face, puis radio abattue à temps
	_place(here + ahead * 26.0 + Vector3(0, 1, 0), here)
	await _until(func() -> bool: return int(p["state"]) == 1, 240)
	_check("de face, ils nous repèrent", int(p["state"]) == 1 and _message().contains("repéré"))
	await _wait(40)
	await _shot("51_radio")
	var money := int(main.get("ferraille"))
	_kill(watch.call("_radioman", p))
	_check("radio détruite", _message().contains("Radio") and not bool(p["radio"]))
	for m in (watch.call("_men", p) as Array):
		_kill(m)
	_check("patrouille éliminée avant l'appel", _message().contains("avant l'appel") and int(watch.get("beaten")) == 1 and int(main.get("ferraille")) >= money + 25)
	await _wait(800)
	_check("aucun camion", get_nodes_in_group("vehicles_patrouille").is_empty())

	# 3. De dos et sans bruit, on passe ; un tir les alerte ; l'appel amène un camion
	p = _only(4, 60.0, 1)
	here = watch.call("position_of", p)
	ahead = ((watch.call("point", 4, 65.0) as Vector3) - here).normalized()
	_place(here - ahead * 30.0 + Vector3(0, 1, 0), here)
	await _until(func() -> bool: return not (p["men"] as Array).is_empty(), 60)
	await _wait(200)
	_check("de dos, ils ne nous voient pas", int(p["state"]) == 0)
	player.set("since_shot", 0.0)
	await _until(func() -> bool: return int(p["state"]) == 1, 40)
	_check("un tir les alerte", int(p["state"]) == 1)
	player.global_position += -ahead * 45.0
	player.set("health", 100.0)
	for m in (watch.call("_men", p) as Array):
		if not m.has_meta("radio"):
			m.set("blind", true)
	await _until(func() -> bool: return int(p["state"]) == 2, 900)
	_check("l'appel passe après 12 s", int(p["state"]) == 2 and _message().contains("camion"))
	await _wait(300)
	var trucks := get_nodes_in_group("vehicles_patrouille")
	if trucks.size() == 1:
		var t: Vector3 = (trucks[0] as Node3D).global_position
		await _photo("52_camion", t - ahead * 14.0 + Vector3(5, 3, 5), t + Vector3(0, 1, 0))
		(player.get("camera") as Camera3D).current = true
	await _until(func() -> bool: return get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return int(e.get_meta("camp", 0)) == -3).size() > 0, 400)
	_check("le camion dépose 2 soldats d'élite", trucks.size() == 1 and get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return int(e.get_meta("camp", 0)) == -3).size() == 2)
	_calm()

	# 4. Loin du joueur : elle traverse un village repris et le signale
	watch.call("clear")
	(watch.get("spotted") as Array).clear()
	p = _only(3, 3.0, 1)
	_place(Vector3(0, 1, 40), Vector3.ZERO)
	await _wait(40)
	_check("village repris signalé : %s" % [watch.get("spotted")], (watch.get("spotted") as Array).has(1) and (p["men"] as Array).is_empty())
	(main.get("today_villages") as Array).clear()
	town.call("night")
	_check("il est attaqué la nuit : %s" % [town.get("night_lines")], "\n".join(PackedStringArray(town.get("night_lines"))).contains("Pont-des-Sapins"))

	# 5. Le pigeon et la carte
	(main.get("taches") as Node).call("add", "homme", "pigeon")
	watch.call("_guess")
	watch.set("rumor_in", 0.05)
	await _wait(10)
	_check("le pigeon parle : %s" % _message().replace("\n", " / "), _message().contains("pigeon") and (watch.call("marks") as Array).size() == 1)
	var map: Control = main.get("map_view")
	map.visible = true
	await _wait(5)
	await _shot("53_carte")
	map.visible = false
	var right := 0
	for k in range(400):
		watch.call("_guess")
		if ((watch.get("rumor") as Dictionary)["pos"] as Vector3).distance_to(watch.call("position_of", p)) < 1.0:
			right += 1
	_check("il se trompe des fois (%d justes sur 400)" % right, right > 270 and right < 370)

	# 6. Sauvegarde
	p["count"] = 2
	p["radio"] = false
	var saved: Dictionary = JSON.parse_string(JSON.stringify(watch.call("state")))
	var at := float(p["at"])
	watch.call("restore", saved)
	var q: Dictionary = (watch.get("patrols") as Array)[0]
	_check("sauvegarde : même place, mêmes soldats", absf(float(q["at"]) - at) < 0.1 and int(q["count"]) == 2 and not bool(q["radio"]) and int(watch.get("beaten")) == 1 and (watch.get("spotted") as Array).has(1))
	_check("journal : %s" % (main.call("_day_report") as Dictionary).values()[0][3], str(main.call("_day_report")).contains("(1 patrouille)"))
	player.global_position = Vector3(300, 1, 38)
	player.rotation.y = -PI / 2
	await _wait(70)
	var compass := String(((main.get("hud") as Node).get("compass_label") as Label).text)
	_check("boussole : " + compass, compass.contains("vers l'est ") and compass.contains("m à l'ouest"))
	print("PATROUILLES TERMINE")
	quit()
