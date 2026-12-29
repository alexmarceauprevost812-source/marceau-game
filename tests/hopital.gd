extends SceneTree
# L'hôpital du Camp 54 : images dehors et dedans, et on y entre vraiment à pied.

var player: CharacterBody3D


func _check(what: String, ok: bool) -> void:
	print(("OK      " if ok else "ERROR   ") + what)


func _shot(name: String) -> void:
	for i in range(3):
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/hopital_%s.png" % name)


func _walk(to: Vector3) -> bool:
	Input.action_press("move_forward")
	var frames := 0
	while Vector2(player.global_position.x - to.x, player.global_position.z - to.z).length() > 0.5 and frames < 400:
		frames += 1
		var d := to - player.global_position
		player.rotation.y = atan2(-d.x, -d.z)
		await physics_frame
	Input.action_release("move_forward")
	return frames < 400


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in range(30):
		await physics_frame
	player = main.get("player")
	(main.get("hud") as CanvasLayer).visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(4, 13, 22), Vector3(24, 0, 44), Vector3.UP)
	cam.current = true
	await _shot("dehors")
	(player.get("camera") as Camera3D).current = true
	player.global_position = Vector3(24, 1, 25)
	player.rotation.y = PI
	await _shot("entree")
	_check("on entre dans le couloir", await _walk(Vector3(24, 1, 36)))
	player.rotation.y = PI
	await _shot("couloir")
	_check("on entre dans la salle de soins", await _walk(Vector3(20.9, 1, 36)))
	player.rotation.y = PI * 0.5
	await _shot("soins")
	_check("on revient et on entre dans la salle des lits", await _walk(Vector3(24, 1, 36)) and await _walk(Vector3(27.0, 1, 36)))
	player.rotation.y = -PI * 0.5
	await _shot("lits")
	player.global_position = Vector3(24, 1, 44)
	await _walk(Vector3(30, 1, 44))
	_check("les murs arrêtent le joueur", player.global_position.x < 25.8)
	print("HOPITAL TERMINE")
	quit()
