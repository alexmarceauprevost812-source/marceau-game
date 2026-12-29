extends SceneTree
# Images du ciel dans les quatre directions, le jour, au coucher du soleil et la nuit.


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in range(20):
		await physics_frame
	(main.get("hud") as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 80.0
	main.add_child(cam)
	cam.position = Vector3(0, 40, -300)
	cam.current = true
	main.set("started", false)      # l'horloge ne bouge plus
	for time in [["jour", 0.2], ["soir", 0.86], ["nuit", 1.0]]:
		main.set("clock", float(main.get("day_length")) * float(time[1]))
		for i in range(4):
			cam.rotation = Vector3(0.3, -i * PI * 0.5, 0)
			for f in range(12):
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://tests/ciel_%s_%s.png" % [time[0], ["nord", "est", "sud", "ouest"][i]])
	print("CIEL TERMINE")
	quit()
