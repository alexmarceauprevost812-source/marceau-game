extends SceneTree
# Essai local : les deux villageois, au repos, qui portent un billot, qui martèlent, qui saluent.
# Lancer avec --fixed-fps 60. Le rendu est coupé pendant l'attente : à retirer si le jeu reçoit des particules GPU.
const OU := Vector3(-250, 0, -650)
var world: Node3D

func _piece(file: String, node: String) -> Node3D:
	var all := (load("res://assets/heros/%s.glb" % file) as PackedScene).instantiate()
	var n := all.get_child(0).get_node(node) as Node3D
	n.get_parent().remove_child(n)
	n.owner = null
	all.free()
	n.position = Vector3.ZERO
	return n

func _person(file: String, at: Vector3, turn: float, anim_name: String, t: float, bone: String = "", thing: Node3D = null) -> Node3D:
	var n := (load("res://assets/villageois/%s.glb" % file) as PackedScene).instantiate() as Node3D
	world.add_child(n)
	n.position = OU + at
	n.rotation.y = turn
	var a := n.get_node("AnimationPlayer") as AnimationPlayer
	a.play(anim_name)
	a.seek(t, true)
	a.pause()
	if thing != null:
		var sk := n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var att := BoneAttachment3D.new()
		sk.add_child(att)
		att.bone_name = bone
		att.add_child(thing)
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
	world = main.get("world") as Node3D
	for node in world.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (node as MultiMeshInstance3D).multimesh
		var base := (node as Node3D).global_transform
		for i in range(mm.instance_count):
			var t := mm.get_instance_transform(i)
			var at := base * t.origin
			if Vector2(at.x - OU.x, at.z - OU.z).length() < 22.0:
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), t.origin))
	var barn := (load("res://assets/village/ferme.glb") as PackedScene).instantiate() as Node3D
	world.add_child(barn)
	barn.position = OU + Vector3(0, 0, -12)
	var a0 := (load("res://assets/villageois/villageois.glb") as PackedScene).instantiate()
	var list := []
	var ap := a0.get_node("AnimationPlayer") as AnimationPlayer
	for k in ap.get_animation_list():
		list.append("%s %.2f s" % [k, ap.get_animation(k).length])
	print("ANIMS ", list, " os ", (a0.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).get_bone_count())
	a0.free()
	_person("villageois", Vector3(-1.2, 0, 0), 0.0, "repos", 0.0)
	_person("villageoise", Vector3(0.2, 0, 0), 0.0, "repos", 1.0)
	var log_ := _piece("bois_coupe", "billot_8_pieds")
	log_.scale = Vector3(0.62, 0.62, 0.62)
	log_.rotation.z = deg_to_rad(float(OS.get_environment("RZ") if OS.get_environment("RZ") != "" else "90"))
	log_.position = Vector3(0.10, 0.4, 0)
	_person("villageois", Vector3(3.0, 0, 0.5), 0.9, "porter", 0.3, "epaule_droite", log_)
	_person("villageoise", Vector3(5.6, 0, 0), -0.5, "marteler", 0.21, "arme", _piece("outils_travail", "marteau"))
	_person("villageois", Vector3(-3.6, 0, 0.4), 0.3, "saluer", 0.55)
	_person("villageoise", Vector3(-6.0, 0, 0.2), 1.2, "marche", 0.25)
	var cam := Camera3D.new()
	cam.fov = 45.0
	cam.far = 3000.0
	main.add_child(cam)
	cam.current = true
	var views := [
		["1_deux_de_face", Vector3(-0.3, 1.2, 3.6), Vector3(-0.5, 0.95, 0)],
		["2_de_dos", Vector3(-0.8, 1.3, -3.2), Vector3(-0.5, 1.0, 0)],
		["3_porte_un_billot", Vector3(4.6, 1.3, 3.6), Vector3(3.0, 1.05, 0.5)],
		["4_martele", Vector3(4.2, 1.3, 3.0), Vector3(5.6, 1.05, 0)],
		["5_salue", Vector3(-3.0, 1.3, 3.8), Vector3(-3.6, 1.05, 0.4)],
		["6_marche", Vector3(-4.0, 1.2, 3.2), Vector3(-6.0, 0.95, 0.2)],
	]
	for v in views:
		cam.look_at_from_position(OU + v[1], OU + v[2], Vector3.UP)
		RenderingServer.render_loop_enabled = true
		for f in range(4):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://tests/villageois_%s.png" % v[0])
		RenderingServer.render_loop_enabled = false
	print("VUES TERMINEES")
	quit()
