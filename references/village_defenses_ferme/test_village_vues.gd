extends SceneTree
# Essai local : défenses, ferme, animaux et camion du village, posés dans un champ dégagé.
# Lancer avec --fixed-fps 60. Le rendu est coupé pendant l'attente : à retirer si le jeu reçoit des particules GPU.
const OU := Vector3(-250, 0, -650)
var world: Node3D

func _pose(file: String, at: Vector3, turn: float = 0.0, anim_name: String = "", t: float = 0.0, size: float = 1.0) -> Node3D:
	var n := (load("res://assets/village/%s.glb" % file) as PackedScene).instantiate() as Node3D
	world.add_child(n)
	n.position = OU + at
	n.rotation.y = turn
	n.scale = Vector3.ONE * size
	var a := n.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if a != null:
		var names := []
		for k in a.get_animation_list():
			names.append("%s %.2f s%s" % [k, a.get_animation(k).length, " (boucle)" if a.get_animation(k).loop_mode == 1 else ""])
		print("ANIMS ", file, " ", names)
		if anim_name != "":
			a.play(anim_name)
			a.seek(t, true)
			a.pause()
	return n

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
	world = main.get("world") as Node3D
	for node in world.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (node as MultiMeshInstance3D).multimesh
		var base := (node as Node3D).global_transform
		for i in range(mm.instance_count):
			var t := mm.get_instance_transform(i)
			var at := base * t.origin
			if Vector2(at.x - OU.x, at.z - OU.z).length() < 46.0:
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), t.origin))
	var def := _pose("defenses_village", Vector3(0, 0, 20), 0.0, "ouvrir_porte", 0.6)
	# une vraie palissade : la travée de 4 m répétée
	var seg := def.get_child(0).get_node("palissade_4m") as Node3D
	for k in [-3, -2, -1, 1]:
		var copy := seg.duplicate() as Node3D
		def.get_child(0).add_child(copy)
		copy.position = seg.position + Vector3(4.0 * k if k < 0 else 10.0, 0, 0)
	_pose("ferme", Vector3(0, 0, -12), 0.0, "ouvrir_grange", 0.9)
	_pose("vache", Vector3(4, 0, -2), 0.6, "brouter", 1.6)
	_pose("vache", Vector3(6.6, 0, -3.2), -2.2, "marcher", 0.3)
	_pose("vache", Vector3(1.2, 0, -4.4), 2.6, "brouter", 0.2)
	_pose("cochon", Vector3(-9, 0, -10), 0.8, "fouiller", 0.9)
	_pose("cochon", Vector3(-10.2, 0, -8.8), -1.9, "marcher", 0.2, 0.85)
	_pose("poule", Vector3(8.6, 0, -11.2), 0.4, "picorer", 0.6)
	_pose("poule", Vector3(9.5, 0, -10.6), -2.0, "marcher", 0.1)
	_pose("poule", Vector3(9.9, 0, -11.6), 2.4, "picorer", 0.2)
	var truck := _pose("camion_village", Vector3(-11, 0, 8), 2.3)
	for c in truck.get_child(0).get_children():
		if (c.name as String).begins_with("chargement"):
			(c as Node3D).visible = c.name == "chargement_billots"
	# six tours de tireur autour, le balcon tourné vers dehors
	if OS.get_environment("TOURS") != "":
		for k in range(6):
			var ang := TAU * k / 6.0
			_pose("tour_sniper", Vector3(sin(ang), 0, cos(ang)) * 34.0 + Vector3(0, 0, 2), ang)
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 3000.0
	main.add_child(cam)
	cam.current = true
	var views := [
		["10_tours_autour", Vector3(30, 34, 62), Vector3(0, 1, 2)],
		["11_tour_de_pres", Vector3(7.5, 3.2, 47.5), Vector3(0.3, 4.6, 36)],
		["12_tour_dessous", Vector3(-6.5, 1.7, 41), Vector3(0, 5.2, 36)],
		["13_dans_la_cabane", Vector3(-0.6, 6.35, 35.4), Vector3(-0.2, 5.6, 60)],
		["1_ensemble", Vector3(14, 16, 42), Vector3(0, 1, 2)],
		["2_palissade", Vector3(9, 2.2, 31), Vector3(1, 1.8, 20)],
		["3_tour", Vector3(-1, 3.0, 29), Vector3(-7, 4.0, 20)],
		["4_barricade_sacs", Vector3(3, 1.7, 30.5), Vector3(3.5, 0.8, 25)],
		["5_grange", Vector3(7, 2.4, 3), Vector3(0, 2.6, -10)],
		["6_vaches", Vector3(7.5, 1.3, 1.2), Vector3(3.8, 0.9, -3)],
		["7_cochons", Vector3(-5.5, 1.6, -5.5), Vector3(-9.3, 0.4, -9.8)],
		["8_poules", Vector3(11.6, 1.2, -7.2), Vector3(9.1, 0.5, -11.6)],
		["9_camion", Vector3(-4.5, 2.2, 13.5), Vector3(-11, 1.2, 8)],
	]
	if OS.get_environment("TOURS") != "":
		views = views.slice(0, 4)
	for v in views:
		cam.look_at_from_position(OU + v[1], OU + v[2], Vector3.UP)
		RenderingServer.render_loop_enabled = true
		for f in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tests/village_%s.png" % v[0])
		RenderingServer.render_loop_enabled = false
	print("VUES TERMINEES")
	quit()
