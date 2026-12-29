extends SceneTree
# Essai des animations de course et de sprint (mouvement_fps.glb) avec les armes du jeu.
# Lancer avec --fixed-fps 60. Le rendu est coupé pendant l'attente : à retirer si le jeu reçoit des particules GPU.
var main: Node
var player: Node3D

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
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(30)
	player = main.get("player")
	main.call("_take_pickup", 0)
	player.set("health", 100000.0)
	(main.get("hud") as CanvasLayer).visible = false
	var weapons: Array = player.get("weapons")
	for w in weapons:
		w["owned"] = true
	for e in get_nodes_in_group("enemies"):
		(e as Node).queue_free()
	player.global_position = Vector3(0, 1, -40)
	player.rotation.y = 0.0
	var cam := player.get("camera") as Camera3D
	cam.rotation.x = 0.0
	# --- Ce que Claude Code aurait à faire : le noeud « mouvement » entre la caméra et le porte-arme
	var scene := (load("res://assets/armes/mouvement_fps.glb") as PackedScene).instantiate()
	cam.add_child(scene)
	var mouv := scene.get_node("mouvement") as Node3D
	var anim := scene.get_node("AnimationPlayer") as AnimationPlayer
	print("ANIMS ", anim.get_animation_list())
	for n in anim.get_animation_list():
		print("  ", n, " ", snappedf(anim.get_animation(n).length, 0.001), " s boucle=", anim.get_animation(n).loop_mode)
	(player.get("holder") as Node3D).reparent(mouv, false)
	var only := OS.get_environment("ARMES")
	for index in [0, 6, 7, 4, 5, 2]:
		if only != "" and not only.split(",").has(str(index)):
			continue
		player.call("_select", index)
		await _wait(45)
		var handgun: bool = index == 4 or index == 5
		for clip in ["repos", "course", "sprint_poing" if handgun else "sprint"]:
			var steps := 1 if clip == "repos" else (2 if clip == "course" else 4)
			for k in range(steps):
				anim.play(clip)
				anim.seek(anim.get_animation(clip).length * (float(k) / steps + (0.25 if clip == "course" else 0.0)), true)
				anim.pause()
				await _wait(2)
				RenderingServer.render_loop_enabled = true
				for f in range(3):
					await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://tests/mouv_%d_%s_%d.png" % [index, clip, k])
				RenderingServer.render_loop_enabled = false
	print("VUES TERMINEES")
	quit()
