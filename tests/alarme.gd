extends SceneTree
# Alarme de village : le guetteur atteint le poste, le camion arrive, l'élite descend,
# une amélioration tombe et se monte sur l'arme. Puis : guetteur arrêté à temps.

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
	var frames := 0
	while int(state[0]) != 2 and frames < 3000:
		await physics_frame
		frames += 1
	print("alarme sonnée : ", int(state[0]) == 2, "  après ", snappedf(frames / 60.0, 0.1), " s")
	for i in range(620):
		await physics_frame
	var elites: Array = []
	for e in get_nodes_in_group("enemies"):
		if bool((e as Node).get("elite")):
			elites.append(e)
	print("soldats d'élite descendus du camion : ", elites.size())
	cam.current = true
	cam.look_at_from_position(Vector3(12, 5, -52), Vector3(1.7, 1.5, -100), Vector3.UP)
	for i in range(5):
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/alarme_camion.png")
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
	print("guetteur arrêté -> alarme évitée : ", int(state[1]) == 3)
	print("ALARME TERMINEE")
	quit()
