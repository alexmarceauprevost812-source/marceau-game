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
	var D := preload("res://scripts/decor.gd")
	var w: Node3D = main.get("world")
	D.touffes(w, Vector3(-62, 0, -196), 26.0, 1100, 3)
	D.touffes(w, Vector3(-140, 0, -170), 30.0, 1400, 4)
	for k in range(5):
		var r := MeshInstance3D.new()
		r.mesh = D.forme(["roche_a", "roche_b", "roche_c"][k % 3])
		r.position = [Vector3(-131, 0, -161), Vector3(-128, 0, -164), Vector3(-146, 0, -168), Vector3(-60, 0, -188), Vector3(-58.6, 0, -189)][k]
		r.rotation.y = k * 1.3
		w.add_child(r)
	var views := [
		["1_village_haut", Vector3(-60, 55, -10), Vector3(0, 0, -85)],
		["2_chalet", Vector3(-52, 2.0, -192), Vector3(-70, 1.6, -200)],
		["3_rue", Vector3(-9, 1.7, -52), Vector3(6, 2.2, -92)],
		["4_foret", Vector3(-120, 1.7, -150), Vector3(-160, 3.0, -190)],
		["5_horizon", Vector3(0, 1.7, -40), Vector3(-300, 40, -500)],
		["6_ensemble", Vector3(-900, 700, -100), Vector3(0, 0, -560)],
		["7_nord", Vector3(40, 9, -700), Vector3(60, 60, -1500)],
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
