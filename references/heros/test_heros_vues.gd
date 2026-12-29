extends SceneTree
# Essai local : le héros vu de dehors, qui bûche et qui pioche. Lancer avec --fixed-fps 60.
# Le rendu est coupé pendant l'attente : à retirer si le jeu reçoit des particules GPU.
const OU := Vector3(-250, 0, -650)
const Decor := preload("res://scripts/decor.gd")

func _piece(file: String, node: String) -> Node3D:
	var all := (load("res://assets/heros/%s.glb" % file) as PackedScene).instantiate()
	var n := all.get_child(0).get_node(node) as Node3D
	n.get_parent().remove_child(n)
	n.owner = null
	all.free()
	n.position = Vector3.ZERO
	return n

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
	for i in range(20):
		await physics_frame
	(main.get("hud") as CanvasLayer).visible = false
	((main.get("player") as Node3D).get("holder") as Node3D).visible = false
	var world := main.get("world") as Node3D
	for node in world.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (node as MultiMeshInstance3D).multimesh
		var base := (node as Node3D).global_transform
		for i in range(mm.instance_count):
			var t := mm.get_instance_transform(i)
			var at := base * t.origin
			if Vector2(at.x - OU.x, at.z - OU.z).length() < 9.0:
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), t.origin))
	# --- Ce que Claude Code aurait à faire
	var hero := (load("res://assets/heros/heros.glb") as PackedScene).instantiate() as Node3D
	world.add_child(hero)
	hero.position = OU
	var anim := hero.get_node("AnimationPlayer") as AnimationPlayer
	var sk := hero.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var names := []
	for n in anim.get_animation_list():
		names.append("%s %.2f s" % [n, anim.get_animation(n).length])
	print("ANIMS ", names)
	var hand := BoneAttachment3D.new()
	sk.add_child(hand)
	hand.bone_name = "arme"
	var axe := _piece("outils_travail", "hache")
	var pick := _piece("outils_travail", "pioche")
	var can := _piece("outils_travail", "canne_peinture")
	for t in [axe, pick, can]:
		hand.add_child(t)
	var back := BoneAttachment3D.new()
	sk.add_child(back)
	back.bone_name = "dos"
	var gun := (load("res://assets/armes/arme_1970_fusil_pompe.glb") as PackedScene).instantiate() as Node3D
	back.add_child(gun)
	gun.rotation = Vector3(deg_to_rad(float(OS.get_environment("RX") if OS.get_environment("RX") != "" else "90")), deg_to_rad(float(OS.get_environment("RY") if OS.get_environment("RY") != "" else "0")), 0)
	gun.position = Vector3(0, 0.25, 0)
	var trees := (load("res://assets/heros/sapins_abattage.glb") as PackedScene).instantiate() as Node3D
	world.add_child(trees)
	var tanim := trees.get_node("AnimationPlayer") as AnimationPlayer
	for c in trees.get_child(0).get_children():
		var mesh := (c as MeshInstance3D).mesh
		for k in range(mesh.get_surface_count()):
			if mesh.surface_get_material(k).resource_name == "sapin":
				mesh.surface_set_material(k, Decor.vegetation())   # la texture des sapins du décor
	var rock := (load("res://assets/heros/roche_minerai.glb") as PackedScene).instantiate() as Node3D
	world.add_child(rock)
	rock.position = OU + Vector3(0.3, 0, 2.25)
	for c in rock.get_child(0).get_children():
		(c as Node3D).visible = c.name == "grosse_roche"
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.far = 3000.0
	main.add_child(cam)
	cam.current = true
	# nom, animation, temps, outil, arbre montré, temps de chute, roche, caméra, regard
	var shots := [
		["1_face", "repos", 0.0, "", "", 0.0, false, Vector3(0.5, 1.25, 2.7), Vector3(0, 0.95, 0)],
		["2_dos", "repos", 0.0, "", "", 0.0, false, Vector3(-0.8, 1.4, -2.6), Vector3(0, 1.0, 0)],
		["3_course", "course", 0.17, "", "", 0.0, false, Vector3(2.7, 1.1, 1.3), Vector3(0, 0.95, 0)],
		["4_buche_haut_elan", "bucher_haut", 0.375, "hache", "sapin_a_haut", 0.0, false, Vector3(-2.1, 0.9, 2.3), Vector3(0.15, 1.1, 0.45)],
		["5_buche_haut_frappe", "bucher_haut", 0.64, "hache", "sapin_a_haut", 0.0, false, Vector3(-2.1, 0.9, 2.3), Vector3(0.15, 1.1, 0.45)],
		["6_buche_bas_frappe", "bucher_bas", 0.64, "hache", "sapin_a_bas", 0.0, false, Vector3(-2.1, 0.8, 2.4), Vector3(0.15, 0.75, 0.45)],
		["7_arbre_tombe", "repos", 0.0, "hache", "sapin_a_haut", 1.25, false, Vector3(-13.0, 2.4, 3.0), Vector3(0.3, 3.2, -2.5)],
		["8_pioche_elan", "piocher", 0.42, "pioche", "", 0.0, true, Vector3(-3.2, 1.5, 2.6), Vector3(0.1, 1.1, 0.9)],
		["9_pioche_frappe", "piocher", 0.72, "pioche", "", 0.0, true, Vector3(-3.2, 1.5, 2.6), Vector3(0.1, 0.9, 0.9)],
		["10_marquer", "marquer", 0.45, "canne_peinture", "sapin_a_haut", 0.0, false, Vector3(-1.9, 0.9, 2.1), Vector3(0.15, 1.15, 0.45)],
	]
	var only := OS.get_environment("VUES")
	for s in shots:
		if only != "" and not only.split(",").has((s[0] as String).split("_")[0]):
			continue
		anim.play(s[1])
		anim.seek(s[2], true)
		anim.pause()
		axe.visible = s[3] == "hache"
		pick.visible = s[3] == "pioche"
		can.visible = s[3] == "canne_peinture"
		trees.position = OU + Vector3(0.35, 0, 1.05)
		trees.rotation.y = PI
		for c in trees.get_child(0).get_children():
			(c as Node3D).visible = s[4] != "" and (c.name as String).begins_with(s[4])
		tanim.play("tomber")
		tanim.seek(s[5], true)
		tanim.pause()
		rock.visible = s[6]
		cam.look_at_from_position(OU + s[7], OU + s[8], Vector3.UP)
		RenderingServer.render_loop_enabled = true
		for f in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tests/heros_%s.png" % s[0])
		RenderingServer.render_loop_enabled = false
	print("VUES TERMINEES")
	quit()
