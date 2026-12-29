extends SceneTree
# Enregistre des images du jeu : début dans la tente, chaque arme en main et de profil, le sort.
# Lancer avec : godot --path . --script res://tests/preview.gd

func _initialize() -> void:
	_run()


func _run() -> void:
	root.set_meta("test_mode", true)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	for i in range(40):
		await physics_frame
	var player: Node3D = main.get("player")
	var weapons: Array = player.get("weapons")

	# Début de partie : dans la tente, face à la caisse
	await _save("res://tests/debut_tente.png")
	(player.get("camera") as Node3D).rotation.x = -0.75
	for f in range(5):
		await physics_frame
	await _save("res://tests/debut_caisse.png")
	(player.get("camera") as Node3D).rotation.x = 0.0
	main.call("_take_pickup", 0)

	# Chaque arme en main
	for i in range(weapons.size()):
		player.call("give_weapon", i)
		for f in range(40):
			await physics_frame
		await _save("res://tests/arme_%d_en_main.png" % (i + 1))

	# La mitraillette avec toutes ses pièces, puis le sort d'eau
	player.call("_select", 0)
	for kind in ["viseur", "poignee", "chargeur", "silencieux"]:
		player.call("apply_mod", kind)
	for f in range(40):
		await physics_frame
	await _save("res://tests/arme_1_avec_pieces.png")
	player.call("apply_mod", "sapin")
	for f in range(10):
		await physics_frame
	await _save("res://tests/arme_1_sapin.png")
	player.call("_apply_skin", (player.get("weapons") as Array)[0], 0)
	player.call("_start_cast", "water")
	for f in range(48):
		await physics_frame
	await _save("res://tests/sort_eau.png")
	for f in range(80):
		await physics_frame

	# Le sort de boule de feu
	player.call("_start_cast")
	for f in range(48):
		await physics_frame
	await _save("res://tests/sort_milieu.png")
	for f in range(80):
		await physics_frame

	# Un infecté et un soldat, vus de près
	var shots := [[false, "infecte"], [true, "soldat"]]
	var pcam := Camera3D.new()
	pcam.fov = 40.0
	main.add_child(pcam)
	pcam.look_at_from_position(Vector3(28.6, 1.3, 41.2), Vector3(30, 0.95, 44), Vector3.UP)
	for shot in shots:
		var e: CharacterBody3D = load("res://scripts/enemy.gd").new()
		e.set("ranged", bool(shot[0]))
		e.set_physics_process(false)
		main.add_child(e)
		e.global_position = Vector3(30, 0.9, 44)
		pcam.current = true
		for f in range(6):
			await physics_frame
		var at := e.global_position
		print("perso ", shot[1], " en ", at)
		pcam.look_at_from_position(at + Vector3(-1.2, 0.5, -2.6), at + Vector3(0, 0.1, 0), Vector3.UP)
		await physics_frame
		await _save("res://tests/perso_%s.png" % shot[1])
		e.queue_free()
		await physics_frame

	# Vue de profil : une caméra à part regarde l'arme de côté
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.02
	main.add_child(cam)
	cam.current = true
	var holder: Node3D = player.get("holder")
	for i in range(weapons.size()):
		player.call("_select", i)
		for f in range(40):
			await physics_frame
		var center := holder.to_global(Vector3(0, 0, -0.1))
		var side := holder.global_transform.basis.x
		var up := holder.global_transform.basis.y
		var back := holder.global_transform.basis.z
		cam.look_at_from_position(center - side * 1.9 + up * 0.35 - back * 0.5, center, Vector3.UP)
		await physics_frame
		await _save("res://tests/arme_%d_profil.png" % (i + 1))
	print("APERCUS TERMINES")
	quit()


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("image : ", path)
