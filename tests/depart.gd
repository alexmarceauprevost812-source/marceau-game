extends SceneTree
# Début de partie : réveil dans la tente, sortie à pied, cage d'armes, 10 tentes. Enregistre des images.

var main: Node
var player: CharacterBody3D


func _shot(name: String) -> void:
	for i in range(3):
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/depart_%s.png" % name)


func _check(what: String, ok: bool) -> void:
	print(("OK      " if ok else "ERROR   ") + what)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	root.set_meta("show_story", true)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in range(30):
		await physics_frame
	player = main.get("player")
	# L'histoire de la bombe, avant le réveil
	var story: Control = null
	for c in (main.get("hud") as Node).get_children():
		if c.has_method("skip"):
			story = c
	_check("nouvelle partie : l'histoire commence, le joueur attend", story != null and bool(player.get("frozen")))
	for at in [4.0, 9.8, 12.5, 15.5, 21.5, 26.0, 33.5]:
		story.set("time", at)
		await _shot("histoire_%d" % int(at))
	story.set("time", 35.95)
	for i in range(100):
		await physics_frame
	_check("histoire finie : on se réveille, la sirène sonne", not is_instance_valid(story) and not bool(player.get("frozen")) and (main.get("siren") as AudioStreamPlayer).playing)
	await _shot("reveil")
	var gun: Vector3 = (main.get("pickups") as Array)[0]["pos"]
	_check("l'arme est trop loin pour la prendre depuis la tente", player.global_position.distance_to(gun) > 5.0)
	# On marche vraiment : droit devant, puis vers la cage
	Input.action_press("move_forward")
	var frames := 0
	var outside := false
	while player.global_position.distance_to(gun) > 1.9 and frames < 600:
		frames += 1
		if player.global_position.z < 38.5:
			if not outside:
				outside = true
				Input.action_release("move_forward")
				await _shot("dehors")
				Input.action_press("move_forward")
			var to := gun - player.global_position
			player.rotation.y = atan2(-to.x, -to.z)
		await physics_frame
	Input.action_release("move_forward")
	_check("on sort de la tente et on arrive à la cage (%.1f s)" % (frames / 60.0), outside and frames < 600)
	_check("pas encore commencé", not bool(main.get("started")))
	(player.get("camera") as Node3D).rotation.x = -0.3
	await _shot("cage")
	main.call("_take_pickup", 0)
	_check("arme prise : la partie commence", bool(main.get("started")) and bool(player.get("has_weapon")))
	(player.get("camera") as Node3D).rotation.x = 0.0
	# Vue d'ensemble du camp
	(main.get("hud") as CanvasLayer).visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(15, 10, 24), Vector3(0, 0, 44), Vector3.UP)
	cam.current = true
	await _shot("camp")
	print("DEPART TERMINE")
	quit()
