extends SceneTree
# Enregistre des images de la campagne : Camp 54, bouclier de nuit, résumé sous la lune.
# Lancer avec : godot --path . --script res://tests/campagne.gd

func _initialize() -> void:
	_run()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/%s.png" % name)


func _run() -> void:
	root.set_meta("test_mode", true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	for i in range(20):
		await physics_frame
	var player: CharacterBody3D = main.get("player")
	player.call("give_weapon", 0)
	# Trois bâtisseurs et un garde déjà au camp
	for i in range(4):
		main.call("_add_fortification")
	main.call("_spawn_member", "garde", Vector3(-5, 1, 34.5))
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	player.global_position = Vector3(1.5, 1.0, 24.0)
	player.rotation.y = PI
	for i in range(30):
		await physics_frame
	await _shot("camp_54_jour")

	# La nuit tombe, on ouvre le livre
	main.set("day_length", 1.0)
	main.set("summary_time", 3.0)
	player.rotation.y = 0.0
	for i in range(90):
		await physics_frame
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	await _shot("nuit")
	main.call("open_book")
	for i in range(80):
		await physics_frame
	await _shot("livre_bouclier")
	for i in range(210):
		await physics_frame
	await _shot("resume_lune")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	print("CAMPAGNE TERMINEE")
	quit()
