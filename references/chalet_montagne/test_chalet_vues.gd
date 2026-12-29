extends SceneTree
# Essai local : le chalet caché posé au pied des montagnes du nord-ouest, vu de dehors et de dedans.
# Lancer avec --fixed-fps 60. Le rendu est coupé pendant l'attente : à retirer si le jeu reçoit des particules GPU.
const OU := Vector3(-470, 0, -1055)

func _initialize() -> void:
	_run()

func _run() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	RenderingServer.render_loop_enabled = false
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	for i in range(20):
		await physics_frame
	(main.get("hud") as CanvasLayer).visible = false
	((main.get("player") as Node3D).get("holder") as Node3D).visible = false
	var world := main.get("world") as Node3D
	# --- Ce que Claude Code aurait à faire
	var chalet := (load("res://assets/lieux/chalet_montagne.glb") as PackedScene).instantiate() as Node3D
	world.add_child(chalet)
	chalet.position = OU
	var gone := 0
	for node in world.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (node as MultiMeshInstance3D).multimesh
		var base := (node as Node3D).global_transform
		for i in range(mm.instance_count):
			var t := mm.get_instance_transform(i)
			var at := base * t.origin
			if Vector2(at.x - OU.x, at.z - (OU.z - 3.2)).length() < 13.0:
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), t.origin))
				gone += 1
	print("ARBRES ET TOUFFES ENLEVES ", gone)
	var spots := {"lumiere_feu": [Vector3(3.4, 0.6, -2.7), Color(1.0, 0.55, 0.25), 2.2, 7.0], "lumiere_salon": [Vector3(-0.6, 2.1, -2.0), Color(1.0, 0.85, 0.65), 1.6, 8.0], "lumiere_cachette": [Vector3(0, 2.1, -5.7), Color(1.0, 0.8, 0.55), 1.6, 6.0]}
	for k in spots:
		var l := OmniLight3D.new()
		l.position = spots[k][0]
		l.light_color = spots[k][1]
		l.light_energy = spots[k][2]
		l.omni_range = spots[k][3]
		chalet.add_child(l)
	var anim := chalet.get_node("AnimationPlayer") as AnimationPlayer
	print("ANIMS ", anim.get_animation_list())
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 3000.0
	main.add_child(cam)
	cam.current = true
	var views := [
		["1_dehors", Vector3(9, 2.6, 12), Vector3(0, 2.4, -3), "", 0.0],
		["2_dehors_cote", Vector3(-10, 3.2, 7.5), Vector3(0, 2.2, -3.5), "", 0.0],
		["3_loin", Vector3(4, 1.7, 30), Vector3(0, 5, -3), "", 0.0],
		["4_porte_ouverte", Vector3(1.2, 1.7, 3.6), Vector3(0, 1.4, -2), "ouvrir_porte", 1.0],
		["5_salon", Vector3(-3.4, 1.7, -0.8), Vector3(2.0, 1.2, -3.6), "", 0.0],
		["6_bibliotheques", Vector3(0.5, 1.7, -1.2), Vector3(-1.6, 1.2, -4.9), "", 0.0],
		["7_cachette_ouverte", Vector3(0.2, 1.7, -2.4), Vector3(-2.7, 1.1, -5.4), "ouvrir_cachette", 1.5],
		["8_etabli_special", Vector3(-2.5, 1.7, -5.55), Vector3(0.3, 0.95, -6.35), "ouvrir_cachette", 1.5],
		["9_outils", Vector3(0.0, 1.45, -5.45), Vector3(0.0, 0.95, -6.35), "ouvrir_cachette", 1.5],
	]
	var only := OS.get_environment("VUES")
	for v in views:
		if only != "" and not only.split(",").has((v[0] as String).substr(0, 1)):
			continue
		if v[3] != "":
			anim.play(v[3])
			anim.seek(v[4], true)
			anim.pause()
		cam.look_at_from_position(OU + v[1], OU + v[2], Vector3.UP)
		RenderingServer.render_loop_enabled = true
		for f in range(5):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tests/chalet_%s.png" % v[0])
		RenderingServer.render_loop_enabled = false
	print("VUES TERMINEES")
	quit()
