extends SceneTree
# Vrai combat : les ennemis bougent, frappent, tirent, tombent. Vérifie dégâts et corps, puis la fluidité.

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/combat_%s.png" % name)


func _fps() -> int:
	var start := Time.get_ticks_msec()
	for i in range(150):
		await process_frame
	return int(150000.0 / float(Time.get_ticks_msec() - start))


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in range(30):
		await physics_frame
	var player: Node3D = main.get("player")
	player.global_position = Vector3(0, 1, -60)
	for i in range(20):
		await physics_frame
	print("fps sans ennemis : ", await _fps())
	# Un zombie : a-t-il fait mal, au bon moment ?
	player.set("health", 100.0)
	var z: CharacterBody3D = main.call("_make_enemy", Vector3(0.5, 1, -66), false, player)
	var seen := {}
	var strike := -1
	for i in range(300):
		await physics_frame
		seen[(z.get("anim") as AnimationPlayer).current_animation] = true
		if strike < 0 and float(z.get("hit_in")) > 0.0 and float(z.get("hit_in")) < 0.2:
			strike = i
			await _shot("zombie")
		if float(player.get("health")) < 100.0:
			break
	print("zombie -> animations ", seen.keys(), "  vie du joueur ", player.get("health"))
	z.call("take_damage", 500)
	# Un soldat malin : il vise, tire, et se déplace de côté
	player.set("health", 100.0)
	var s: CharacterBody3D = main.call("_make_enemy", Vector3(-1.5, 1, -80), true, player)
	s.set("smart", 1)
	seen = {}
	var worst := 0.0
	var shot_done := false
	for i in range(420):
		await physics_frame
		seen[(s.get("anim") as AnimationPlayer).current_animation] = true
		if float(s.get("aim")) >= 1.0:
			var gun: Node3D = s.get("gun")
			var to := player.global_position - gun.global_position
			var line := -gun.global_basis.z
			to.y = 0.0
			line.y = 0.0
			worst = maxf(worst, rad_to_deg(line.angle_to(to)))
			if not shot_done and (s.get("gun_flash") as Node3D).visible:
				shot_done = true
				await _shot("soldat")
	print("soldat -> animations ", seen.keys(), "  vie du joueur ", player.get("health"), "  écart du canon au pire ", int(worst), " degrés")
	var parent := s.get_parent()
	var corpse: Node = s.get("model")
	s.call("take_damage", 500)
	for i in range(110):
		await physics_frame
	print("corps au sol : ", is_instance_valid(corpse) and corpse.get_parent() == parent, "  ennemi retiré : ", not is_instance_valid(s))
	await _shot("corps")
	# Un soldat débutant tire sans bouger : on doit voir l'animation de tir
	var s0: CharacterBody3D = main.call("_make_enemy", Vector3(1.5, 1, -72), true, player)
	seen = {}
	for i in range(150):
		await physics_frame
		seen[(s0.get("anim") as AnimationPlayer).current_animation] = true
	print("soldat immobile -> animations ", seen.keys())
	await _shot("soldat")
	s0.call("take_damage", 500)
	# Pire cas : 24 ennemis devant le joueur
	player.set("health", 100000.0)
	for i in range(24):
		main.call("_make_enemy", Vector3(-8 + (i % 8) * 2.2, 1, -78 - int(i / 8.0) * 3), i % 2 == 0, player)
	for i in range(20):
		await physics_frame
	await _shot("foule")
	print("fps avec 24 ennemis : ", await _fps())
	for i in range(320):
		await physics_frame
	print("corps disparus : ", not is_instance_valid(corpse))
	print("COMBAT TERMINE")
	quit()
