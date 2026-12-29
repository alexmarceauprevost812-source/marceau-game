extends SceneTree
# Image des caisses de ravitaillement et de munitions, avec l'horloge à l'écran.

func _initialize() -> void:
	root.set_meta("test_mode", true)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in range(30):
		await physics_frame
	main.call("_on_weapon_taken", 0)
	main.set("clock", float(main.get("day_length")) * 0.354)
	var player: Node3D = main.get("player")
	player.global_position = Vector3(0, 1, -60)
	for i in range(70):
		await physics_frame
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	var shots := [["caisse_ravitaillement", Vector3(5.6, 0, -73)], ["caisse_munitions", Vector3(-5.6, 0, -89)]]
	for s in shots:
		var at: Vector3 = s[1]
		cam.look_at_from_position(at + Vector3(2.6, 1.7, 3.2), at + Vector3(0, 0.4, 0), Vector3.UP)
		for f in range(4):
			await physics_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tests/%s.png" % s[0])
	print("CAISSES TERMINEES")
	quit()
