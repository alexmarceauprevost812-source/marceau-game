extends SceneTree
# Établi : pièces trouvées, montage par niveau, chargeurs, images de l'écran, sauvegarde.

func _shot(name: String) -> void:
	for i in range(3):
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/%s.png" % name)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)   # le clavier et la souris du PC ne doivent pas fausser le test
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in range(30):
		await physics_frame
	var player: Node3D = main.get("player")
	main.call("_take_pickup", 0)
	var bench: Vector3 = ((main.get("world") as Node).get("cabin_benches") as Array)[0]
	player.global_position = Vector3(bench.x, 1.0, bench.z) + Vector3(1.6, 0, 0)
	main.call("open_bench")
	print("OK chalet : établi fermé" if not (main.get("etabli") as Control).visible else "ERROR établi ouvert dans un chalet")
	# Le jour, l'établi est au magasin d'un village repris
	(main.get("village_state") as Array)[0] = 2
	player.global_position = ((main.get("world") as Node).get("shop_spots") as Array)[0] + Vector3(0, 0.5, 0)
	for i in range(90):
		await physics_frame
	var w: Dictionary = (player.get("weapons") as Array)[0]
	print("départ -> dégâts ", w["damage"], "  intervalle ", snappedf(w["interval"], 0.001), "  portée ", w["range"], "  chargeur ", w["mag"])
	print("magasin proche : ", main.call("shop_near"))
	for mod in ["piece_ressort_2", "piece_ressort_3", "piece_ressort_4", "piece_culasse_3", "piece_canon_2", "piece_crosse_4", "mag_court"]:
		player.call("apply_mod", mod)
	print("pièce en double refusée : ", player.call("apply_mod", "piece_ressort_3"))
	main.call("open_bench")
	var bench_ui: Control = main.get("etabli")
	print("écran ouvert : ", bench_ui.visible, "  joueur figé : ", player.get("frozen"))
	for i in range(90):
		await physics_frame
	await _shot("etabli_montage")
	# Ressort jusqu'à l'or
	for i in range(3):
		bench_ui.call("change", 1)
	print("ressort or -> dégâts ", w["damage"], "  intervalle ", snappedf(w["interval"], 0.001), "  portée ", snappedf(w["range"], 0.1), "  niveau ", w["levels"]["ressort"])
	bench_ui.call("move", 1)
	bench_ui.call("change", 1)
	bench_ui.call("move", 3)
	bench_ui.call("change", 1)
	print("culasse rouge, crosse or -> intervalle ", snappedf(w["interval"], 0.001), "  recul ", snappedf(w["recoil"], 0.0001))
	bench_ui.call("move", 1)
	bench_ui.call("change", -1)
	print("chargeur court -> ", w["mag"], " balles, recharge ", snappedf(w["reload"], 0.01), " s")
	var ap: AnimationPlayer = bench_ui.get("display_anim")
	var waited := 0
	while ap.is_playing() and waited < 600:
		await process_frame
		waited += 1
	var shown := (bench_ui.get("display") as Node3D).get_child(0).get_node("chargeur") as MeshInstance3D
	print("montage fini : ", not ap.is_playing(), "  chargeur en place : ", shown.position, "  visible : ", shown.is_visible_in_tree(), "  modèle court : ", shown.mesh.get_aabb().size)
	await _shot("etabli_fini")
	player.call("apply_mod", "chargeur")
	print("tambour -> ", w["mag"], " balles, recharge ", snappedf(w["reload"], 0.01), " s")
	# Retour du ressort au niveau 1 : on retombe sur les chiffres d'origine
	player.call("set_piece_level", 0, "ressort", 1)
	player.call("set_piece_level", 0, "culasse", 1)
	player.call("set_piece_level", 0, "crosse", 1)
	print("retour à l'origine -> dégâts ", w["damage"], "  intervalle ", snappedf(w["interval"], 0.001), "  portée ", snappedf(w["range"], 0.1))
	player.call("set_piece_level", 0, "ressort", 3)
	bench_ui.call("close")
	print("fermé, joueur libre : ", not bool(player.get("frozen")), "  textes revenus : ", (main.get("hud") as CanvasLayer).get_child(0).visible)
	await _shot("etabli_en_main")
	# Sauvegarde et reprise
	main.call("save_game", 2)
	main.queue_free()
	for i in range(10):
		await physics_frame
	var again: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(again)
	for i in range(60):
		await physics_frame
	var p2: Node = again.get("player")
	var w2: Dictionary = (p2.get("weapons") as Array)[0]
	print("reprise -> ressort niveau ", w2["levels"]["ressort"], "  dégâts ", w2["damage"], "  chargeur ", w2["mag_type"], " ", w2["mag"], "  pièces ressort trouvées ", (p2.get("piece_stock") as Dictionary)["ressort"])
	DirAccess.remove_absolute("user://sauvegarde_test.json")
	print("ETABLI TERMINE")
	quit()
