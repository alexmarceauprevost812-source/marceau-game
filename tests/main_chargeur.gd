extends SceneTree
# Images de la main gauche sur le chargeur : trois chargeurs, tir, recharge, vue du joueur et de côté.

func _shot(name: String) -> void:
	for i in range(3):
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/main_%s.png" % name)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in range(30):
		await physics_frame
	var player: Node3D = main.get("player")
	main.call("_take_pickup", 0)
	(main.get("hud") as CanvasLayer).visible = false
	player.global_position = Vector3(0, 1, -40)
	var w: Dictionary = (player.get("weapons") as Array)[0]
	player.set("mag_stock", ["court", "normal", "tambour"])
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 45
	cam.near = 0.02
	var gun := w["glb"] as Node3D
	for type in ["normal", "court", "tambour"]:
		player.call("set_mag_type", 0, type)
		for i in range(40):
			await physics_frame
		(player.get("camera") as Camera3D).current = true
		await _shot(type)
		cam.current = true
		var at := gun.global_transform * Vector3(-0.12, -0.03, -0.24)
		cam.look_at_from_position(gun.global_transform * Vector3(-0.55, 0.3, -0.75), at, Vector3.UP)
		await _shot(type + "_cote")
	player.call("set_mag_type", 0, "normal")
	(player.get("camera") as Camera3D).current = true
	w["ammo"] = 5
	player.call("_start_reload", w)
	for i in range(75):
		await physics_frame
	await _shot("recharge")
	for i in range(170):
		await physics_frame
	await _shot("apres")
	print("MAIN TERMINEE  munitions ", w["ammo"])
	quit()
