extends SceneTree
# Essai local : le livre de magie en main et le bouclier du camp, à la tombée du jour.
# Lancer avec --fixed-fps 60. Le rendu est coupé pendant l'attente : à retirer si le jeu reçoit des particules GPU.
func _initialize() -> void:
	_run()

func _run() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	RenderingServer.render_loop_enabled = false
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	for i in range(30):
		await physics_frame
	(main.get("hud") as CanvasLayer).visible = false
	var player := main.get("player") as Node3D
	(player.get("holder") as Node3D).visible = false
	player.set("health", 100000.0)
	for e in get_nodes_in_group("enemies"):
		(e as Node).queue_free()
	var ou := Vector3(70, 0, -230)
	player.global_position = ou + Vector3(0, 1, 0)
	player.rotation.y = 0.0
	var pcam := player.get("camera") as Camera3D
	main.set("clock", float(main.get("day_length")) * float(OS.get_environment("HEURE") if OS.get_environment("HEURE") != "" else "0.9"))
	for i in range(40):
		await physics_frame
	# --- Ce que Claude Code aurait à faire
	var book := (load("res://assets/magie/livre_magie_fps.glb") as PackedScene).instantiate() as Node3D
	pcam.add_child(book)
	var banim := book.get_node("AnimationPlayer") as AnimationPlayer
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.75, 0.35)
	glow.omni_range = 1.2
	glow.position = Vector3(-0.1, -0.12, -0.36)
	book.add_child(glow)
	var dome := (load("res://assets/magie/bouclier_camp.glb") as PackedScene).instantiate() as Node3D
	main.add_child(dome)
	dome.global_position = ou + Vector3(0, 0, -2.0)   # deux mètres devant le joueur : la colonne de lumière monte devant lui
	dome.scale = Vector3.ONE * 9.0
	var danim := dome.get_node("AnimationPlayer") as AnimationPlayer
	print("LIVRE ", banim.get_animation_list(), " boucle tenir=", banim.get_animation("tenir_livre").loop_mode)
	print("DOME ", danim.get_animation_list(), " boucle tenir=", danim.get_animation("tenir").loop_mode)
	var ext := Camera3D.new()
	ext.fov = 60.0
	ext.far = 3000.0
	main.add_child(ext)
	# nom, animation du livre, temps, lumière du livre, animation du dôme, temps, caméra (0 = joueur, 1 = dehors), regard vers le haut
	if OS.get_environment("SANS").contains("livre"):
		book.visible = false
	if OS.get_environment("SANS").contains("dome"):
		dome.visible = false
	if OS.get_environment("SANS").contains("horloge"):
		main.set("clock", 10.0)
	var shots := [
		["1_livre_sorti", "sortir_livre", 1.2, 0.0, "", 0.0, 0, 0.0],
		["2_incantation_pages", "incantation", 0.55, 0.3, "", 0.0, 0, 0.0],
		["3_incantation_runes", "incantation", 2.25, 1.0, "", 0.0, 0, 0.0],
		["4_main_levee", "incantation", 2.9, 1.6, "ouvrir", 0.5, 0, 0.12],
		["5_dome_monte", "incantation", 3.4, 1.0, "ouvrir", 1.6, 0, 0.3],
		["6_sous_le_dome", "tenir_livre", 0.5, 1.0, "tenir", 3.0, 0, 0.2],
		["7_dehors_ouverture", "tenir_livre", 0.5, 1.0, "ouvrir", 1.5, 1, 0.0],
		["8_dehors_ferme", "tenir_livre", 0.5, 1.0, "tenir", 3.0, 1, 0.0],
		["9_dehors_fermeture", "tenir_livre", 0.5, 1.0, "fermer", 1.0, 1, 0.0],
	]
	if OS.get_environment("UNE") != "":
		shots = [shots[int(OS.get_environment("UNE"))]]
	for s in shots:
		banim.play(s[1])
		banim.seek(s[2], true)
		banim.pause()
		glow.light_energy = float(s[3]) * 1.5
		if s[4] != "":
			danim.play(s[4])
			danim.seek(s[5], true)
			danim.pause()
		pcam.rotation.x = s[7]
		if s[6] == 1:
			ext.look_at_from_position(ou + Vector3(6, 2.2, 24), ou + Vector3(0, 3.5, 0), Vector3.UP)
			ext.current = true
		else:
			pcam.current = true
		RenderingServer.render_loop_enabled = true
		for f in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tests/magie_%s.png" % s[0])
		RenderingServer.render_loop_enabled = false
	print("VUES TERMINEES")
	quit()
