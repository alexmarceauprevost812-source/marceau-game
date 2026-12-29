extends SceneTree
# Essai local : le hameau de maisons-buttes posé dans la forêt, d'après hameau_buttes.json.
# Lancer avec --fixed-fps 60. Le rendu est coupé pendant l'attente : à retirer si le jeu reçoit des particules GPU.
const OU := Vector3(-250, 0, -650)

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
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/lieux/hameau_buttes.json"))
	var house := load("res://assets/lieux/maison_butte.glb") as PackedScene
	for m in plan["maisons"]:
		var h := house.instantiate() as Node3D
		world.add_child(h)
		h.position = OU + Vector3(m["position"][0], 0, m["position"][2])
		h.rotation.y = deg_to_rad(float(m["rotation_y_degres"]))
		h.scale = Vector3.ONE * float(m["grosseur"])
	var well := (load("res://assets/lieux/puits_hameau.glb") as PackedScene).instantiate() as Node3D
	world.add_child(well)
	well.position = OU
	var gone := 0
	for node in world.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (node as MultiMeshInstance3D).multimesh
		var base := (node as Node3D).global_transform
		for i in range(mm.instance_count):
			var t := mm.get_instance_transform(i)
			var at := base * t.origin
			if Vector2(at.x - OU.x, at.z - OU.z).length() < float(plan["degager_les_arbres_dans_un_rayon_de"]):
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), t.origin))
				gone += 1
	print("ARBRES ET TOUFFES ENLEVES ", gone)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 3000.0
	main.add_child(cam)
	cam.current = true
	var views := [
		["1_arrivee", Vector3(3, 1.7, 40), Vector3(0, 2.0, 0)],
		["2_une_maison", Vector3(4.5, 1.7, -8.5), Vector3(0, 1.6, -24)],
		["3_du_puits", Vector3(-3, 1.7, 5), Vector3(14, 1.8, -14)],
		["4_de_haut", Vector3(0, 48, 52), Vector3(0, 0, -6)],
		["5_de_cote", Vector3(-13, 2.2, -2), Vector3(-26, 1.6, -9)],
	]
	for v in views:
		cam.look_at_from_position(OU + v[1], OU + v[2], Vector3.UP)
		RenderingServer.render_loop_enabled = true
		for f in range(5):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tests/hameau_%s.png" % v[0])
		RenderingServer.render_loop_enabled = false
	print("VUES TERMINEES")
	quit()
