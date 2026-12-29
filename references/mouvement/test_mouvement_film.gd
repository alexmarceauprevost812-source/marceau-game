extends SceneTree
# Petit film d'essai : course et sprint (mouvement_fps.glb) avec trois armes, dans le vrai jeu.
# Lancer avec --fixed-fps 30 : une image = 1/30 s. Le rendu est coupé pendant les attentes : à retirer si le jeu reçoit des particules GPU.
func _wait(n: int) -> void:
	for i in range(n):
		await physics_frame

func _initialize() -> void:
	_run()

func _run() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	RenderingServer.render_loop_enabled = false
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(30)
	var player: Node3D = main.get("player")
	main.call("_take_pickup", 0)
	player.set("health", 100000.0)
	(main.get("hud") as CanvasLayer).visible = false
	for w in player.get("weapons"):
		w["owned"] = true
	var cam := player.get("camera") as Camera3D
	var scene := (load("res://assets/armes/mouvement_fps.glb") as PackedScene).instantiate()
	cam.add_child(scene)
	var mouv := scene.get_node("mouvement") as Node3D
	var anim := scene.get_node("AnimationPlayer") as AnimationPlayer
	(player.get("holder") as Node3D).reparent(mouv, false)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var label := Label.new()
	label.position = Vector2(24, 16)
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	layer.add_child(label)
	var frame := 0
	var plan := [
		[0, "Mitraillette", [["repos", 0.6, 0.0], ["course", 2.2, 5.5], ["sprint", 2.6, 8.5], ["course", 0.9, 5.5]]],
		[6, "Fusil à pompe", [["course", 0.8, 5.5], ["sprint", 2.1, 8.5]]],
		[4, "Pistolet", [["course", 0.8, 5.5], ["sprint_poing", 2.1, 8.5]]],
	]
	var z := -40.0
	for part in plan:
		for e in get_nodes_in_group("enemies"):
			(e as Node).queue_free()
		player.call("_select", part[0])
		z = -40.0
		player.global_position = Vector3(0.6, 1, z)
		player.rotation.y = 0.0
		cam.rotation.x = 0.0
		anim.play("repos")
		await _wait(40)
		RenderingServer.render_loop_enabled = true
		for step in part[2]:
			anim.play(step[0], 0.25)
			label.text = "%s : %s" % [part[1], {"repos": "au repos", "course": "COURSE", "sprint": "SPRINT", "sprint_poing": "SPRINT"}[step[0]]]
			for i in range(int(float(step[1]) * 30.0)):
				z -= float(step[2]) / 30.0
				player.global_position.x = 0.6
				player.global_position.z = z
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("res://tests/film/f_%04d.jpg" % frame, 0.9)
				frame += 1
		RenderingServer.render_loop_enabled = false
	print("FILM TERMINE ", frame)
	quit()
