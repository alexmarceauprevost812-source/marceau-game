extends SceneTree
# Enregistre une image de chaque sorte d'ennemi, vue de près.
# Lancer avec : godot --path . --script res://tests/perso.gd

func _initialize() -> void:
	_run()


func _run() -> void:
	root.set_meta("test_mode", true)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	for i in range(20):
		await physics_frame
	(main.get("hud") as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 38.0
	main.add_child(cam)
	cam.current = true
	var spots := [[false, "infecte", Vector3(30, 0.9, 40)], [true, "soldat", Vector3(36, 0.9, 40)]]
	for spot in spots:
		var e: CharacterBody3D = load("res://scripts/enemy.gd").new()
		e.set("ranged", bool(spot[0]))
		e.set_physics_process(false)
		main.add_child(e)
		e.global_position = spot[2]
		var at: Vector3 = spot[2]
		for view in [["face", Vector3(-0.9, 0.35, -2.7)], ["profil", Vector3(-2.7, 0.3, -0.5)]]:
			cam.look_at_from_position(at + (view[1] as Vector3), at + Vector3(0, 0.05, 0), Vector3.UP)
			for f in range(4):
				await physics_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://tests/perso_%s_%s.png" % [spot[1], view[0]])
	print("PERSOS TERMINES")
	quit()
