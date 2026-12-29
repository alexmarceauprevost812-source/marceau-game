extends SceneTree
# Enregistre des images de la grande carte : villages, chalets, pont, vue d'ensemble.
# Lancer avec : godot --path . --script res://tests/carte.gd

func _initialize() -> void:
	_run()


func _run() -> void:
	root.set_meta("test_mode", true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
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
	var world: Node = main.get("world")
	var views := [
		["carte_village1_haut", Vector3(-60, 55, -10), Vector3(0, 0, -85)],
		["carte_chalet_dehors", Vector3(-52, 2.0, -192), Vector3(-70, 1.6, -200)],
		["carte_ensemble", Vector3(-900, 700, -100), Vector3(0, 0, -560)],
	]
	var seen := {}
	var counts := {}
	for place in (world.get("places") as Array):
		var kind := String(place["type"])
		counts[kind] = int(counts.get(kind, 0)) + 1
		if kind in ["camp", "coffre", "lac", "repere"] and not seen.has(String(place["name"])) and (kind == "repere" or not seen.has(kind)):
			seen[kind] = true
			seen[String(place["name"])] = true
			var at: Vector3 = place["pos"]
			var back := 60.0 if String(place["name"]).begins_with("Tour") else 26.0
			views.append(["lieu_" + String(place["name"]).to_lower().replace(" ", "_").replace("é", "e").replace("è", "e").replace("à", "a"), at + Vector3(back, back * 0.35, back * 0.6), at + Vector3(0, back * 0.2, 0)])
	print("lieux par sorte : ", counts)
	for v in views:
		cam.look_at_from_position(v[1], v[2], Vector3.UP)
		for f in range(4):
			await physics_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tests/%s.png" % v[0])
	# La carte à l'écran (touche M), avec tous les lieux découverts pour l'image
	var hud: CanvasLayer = main.get("hud")
	hud.visible = true
	var all: Array[int] = []
	for i in range((world.get("places") as Array).size()):
		all.append(i)
	main.set("discovered", all)
	var view: Control = main.get("map_view")
	view.visible = true
	view.queue_redraw()
	for f in range(6):
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/carte_touche_m.png")
	print("FPS : ", Engine.get_frames_per_second())
	print("CARTE TERMINEE")
	quit()
