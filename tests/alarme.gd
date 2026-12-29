extends SceneTree
# Alarme de village : le guetteur atteint le poste, entre dans la maison du téléphone, le blindé arrive, l'élite descend,
# une amélioration tombe et se monte sur l'arme. Puis : guetteur arrêté à temps.

func _check(what: String, ok: bool) -> void:
	print("OK      " if ok else "ERROR   ", what)


func _shot(cam: Camera3D, from: Vector3, to: Vector3, file: String) -> void:
	cam.current = true
	cam.look_at_from_position(from, to, Vector3.UP)
	for i in range(4):
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/alarme_%s.png" % file)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in range(30):
		await physics_frame
	var player: Node3D = main.get("player")
	main.call("_take_pickup", 0)
	for i in range(30):
		await physics_frame
	player.set("health", 100000.0)
	player.set("frozen", true)
	main.set("day", 3)
	player.global_position = Vector3(0, 1, -50)
	var cam := Camera3D.new()
	root.add_child(cam)
	var state: Array = main.get("alarm_state")
	# Le téléphone est dans une maison où on peut entrer
	var way: Array[Vector3] = ((main.get("world") as Node).get("alarms") as Array)[0]["way"]
	var open_doors := 0
	for a in ((main.get("world") as Node).get("alarms") as Array):
		var path: Array[Vector3] = a["way"]
		var side := (path[1] - path[0]).normalized().cross(Vector3.UP) * 0.42
		var free := true
		for off in [Vector3.ZERO, side, -side]:
			var up: Vector3 = (off as Vector3) + Vector3(0, 1, 0)
			free = free and (main as Node3D).get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(path[0] + up, path[1] + up, 1)).is_empty()
		open_doors += 1 if free else 0
	_check("porte et passage libres dans %d villages" % open_doors, open_doors == 8)
	var street := way[0] + (way[0] - way[1]).normalized() * 5.0
	await _shot(cam, street + Vector3(0, 2.0, 2.5), way[1] + Vector3(0, 1.6, 0), "maison")
	await _shot(cam, way[0].lerp(way[1], 0.5) + Vector3(0, 1.7, 0), way[1] + (way[1] - way[0]).normalized() + Vector3(0, 1.1, 0), "telephone")
	cam.current = false
	var frames := 0
	while int(state[0]) != 2 and frames < 3000:
		await physics_frame
		frames += 1
	_check("alarme sonnée après %.1f s" % (frames / 60.0), int(state[0]) == 2)
	var caller: Node3D = null
	for e in get_nodes_in_group("enemies"):
		if (e as Node).has_signal("errand_done") and int((e as Node).get_meta("camp", 0)) == -3:
			caller = e
	_check("le guetteur appelle depuis l'intérieur", caller != null and caller.global_position.distance_to(way[1]) < 2.0)
	# Le premier appel envoie le blindé
	var tank: Node3D = null
	for i in range(420):
		await physics_frame
		if tank == null and not get_nodes_in_group("vehicles").is_empty():
			tank = get_nodes_in_group("vehicles")[0]
			break
	_check("le blindé arrive", tank != null)
	for i in range(170):
		await physics_frame
	await _shot(cam, tank.to_global(Vector3(-5.5, 2.6, -8.5)), tank.to_global(Vector3(0, 1.3, 0)), "blinde")
	frames = 0
	while not bool(tank.get("parked")) and frames < 900:
		await physics_frame
		frames += 1
	_check("il s'arrête et ouvre ses portes", bool(tank.get("parked")))
	for i in range(50):
		await physics_frame
	var elites: Array = []
	for e in get_nodes_in_group("enemies"):
		if bool((e as Node).get("elite")):
			elites.append(e)
	_check("%d soldats d'élite descendent" % elites.size(), elites.size() == 4)
	await _shot(cam, tank.to_global(Vector3(6.0, 3.2, 10.5)), tank.to_global(Vector3(0, 1.0, 2.5)), "blinde_arriere")
	# La tourelle : elle touche le joueur en vue, jamais le joueur caché par le bouclier
	player.set("armor", 0.0)
	player.global_position = tank.to_global(Vector3(0, 0, -16)) * Vector3(1, 0, 1) + Vector3(0, 1, 0)
	for e in get_nodes_in_group("enemies"):
		(e as Node).set("blind", true)
	tank.set("blind", true)
	var life: float = player.get("health")
	for i in range(240):
		await physics_frame
	_check("bouclier : la tourelle ne tire pas", float(player.get("health")) >= life)
	tank.set("blind", false)
	life = player.get("health")
	for i in range(1500):      # six tirs sur dix portent : on laisse le temps
		await physics_frame
		if float(player.get("health")) < life:
			break
	_check("la tourelle touche le joueur en vue", float(player.get("health")) < life)
	# Blindage, moteur, boule de feu
	var hp: float = tank.get("health")
	tank.call("take_damage", 40, tank.to_global(Vector3(0, 1.4, -3.3)))
	var front := hp - float(tank.get("health"))
	hp = tank.get("health")
	tank.call("take_damage", 40, tank.to_global(Vector3(0, 0.9, 3.3)))
	var rear := hp - float(tank.get("health"))
	_check("balle : %.0f devant, %.0f dans le moteur" % [front, rear], front == 10.0 and rear == 80.0)
	hp = tank.get("health")
	var ball: Node3D = (load("res://scripts/fireball.gd") as GDScript).new()
	main.add_child(ball)
	ball.global_position = tank.to_global(Vector3(2.5, 1.4, 0))
	ball.call("_explode")
	_check("la boule de feu l'abîme", hp - float(tank.get("health")) == 70.0)
	var money := int(main.get("ferraille"))
	tank.call("burn", 1000)
	_check("blindé détruit : +60 ferraille", int(main.get("ferraille")) == money + 60)
	for i in range(70):
		await physics_frame
	await _shot(cam, tank.to_global(Vector3(-6.5, 3.0, -8.0)), tank.to_global(Vector3(0, 1.8, 0)), "blinde_detruit")
	player.global_position = Vector3(0, 1, -50)
	cam.current = true
	if not elites.is_empty():
		var at: Vector3 = (elites[0] as Node3D).global_position
		cam.look_at_from_position(at + Vector3(1.2, 0.5, -2.6), at + Vector3(0, 0.2, 0), Vector3.UP)
		for i in range(5):
			await physics_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tests/alarme_elite.png")
	cam.current = false
	for e in elites:
		(e as Node).call("take_damage", 5000)
	for i in range(10):
		await physics_frame
	var weapons: Array = player.get("weapons")
	var before := int(weapons[0]["damage"])
	var taken := 0
	var picks: Array = main.get("pickups")
	for i in range(picks.size() - 1, -1, -1):
		if String(picks[i]["mod"]).begins_with("elite_"):
			main.call("_take_pickup", i)
			taken += 1
	print("améliorations d'élite ramassées : ", taken, "  pièces : ", weapons[0]["mods"], "  dégâts : ", before, " -> ", weapons[0]["damage"], "  intervalle : ", weapons[0]["interval"])
	# Deuxième village : on élimine le guetteur à temps
	player.global_position = Vector3(40, 1, -400)
	for i in range(90):
		await physics_frame
	for e in get_nodes_in_group("enemies"):
		if bool((e as Node).get("on_errand")):
			(e as Node).call("take_damage", 5000)
	for i in range(10):
		await physics_frame
	_check("guetteur arrêté : alarme évitée", int(state[1]) == 3)
	# Le deuxième appel envoie le camion
	main.call("_send_help", 1, false)
	for i in range(330):
		await physics_frame
	var by_truck := 0
	for e in get_nodes_in_group("enemies"):
		if bool((e as Node).get("elite")) and int((e as Node).get("health")) > 0:
			by_truck += 1
	_check("le camion amène aussi %d soldats" % by_truck, by_truck == 4)
	print("ALARME TERMINEE")
	quit()
