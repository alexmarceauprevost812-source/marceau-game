extends SceneTree
# Images du décor (lancer avec --fixed-fps 60). Le rendu est coupé pendant l'attente : à retirer si le jeu reçoit des particules GPU.
func _initialize() -> void:
	_run()

func _run() -> void:
	root.set_meta("test_mode", true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	RenderingServer.render_loop_enabled = false
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	for i in range(20):
		await physics_frame
	(main.get("hud") as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 3000.0
	main.add_child(cam)
	cam.current = true
	var views := [
		["1_village_haut", Vector3(-60, 55, -10), Vector3(0, 0, -85)],
		["2_chalet", Vector3(-52, 2.0, -192), Vector3(-70, 1.6, -200)],
		["3_rue", Vector3(-9, 1.7, -52), Vector3(6, 2.2, -92)],
		["4_foret", Vector3(-120, 1.7, -150), Vector3(-160, 3.0, -190)],
		["5_mont_nord", Vector3(0, 1.7, -60), Vector3(0, 14, -200)],
		["6_mont_haut", Vector3(0, 90, 60), Vector3(0, 40, -600)],
		["7_mont_ouest", Vector3(-540, 1.7, -600), Vector3(-800, 40, -600)],
		["8_mont_est", Vector3(540, 1.7, -600), Vector3(800, 40, -600)],
		["9_mont_sud", Vector3(0, 1.7, 60), Vector3(0, 14, 200)],
		["10_mont_dessus", Vector3(0, 700, 700), Vector3(0, 0, -500)],
	]
	for v in views:
		cam.look_at_from_position(v[1], v[2], Vector3.UP)
		RenderingServer.render_loop_enabled = true
		for f in range(5):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tests/decor_%s.png" % v[0])
		RenderingServer.render_loop_enabled = false
	print("VUES TERMINEES")
	quit()
