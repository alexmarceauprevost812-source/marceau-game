extends SceneTree
# Mesure la fluidité (images par seconde) à deux endroits du monde.

func _initialize() -> void:
	root.set_meta("test_mode", true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)   # sinon la mesure bloque à 60
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in range(60):
		await process_frame
	var player: Node3D = main.get("player")
	for spot in [["village", Vector3(0, 1, -60)], ["forêt", Vector3(-200, 1, -600)]]:
		player.global_position = spot[1]
		for i in range(30):
			await process_frame
		var start := Time.get_ticks_msec()
		for i in range(300):
			await process_frame
		print("FPS ", spot[0], " : ", int(300000.0 / float(Time.get_ticks_msec() - start)))
	quit()
