extends SceneTree
# Images de la mitraillette 3D en main : nue, en train de tirer, en recharge, avec pièces, avec pièces d'élite.

var main: Node
var player: Node3D

func _shot(name: String) -> void:
	for i in range(3):
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/%s.png" % name)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in range(30):
		await physics_frame
	player = main.get("player")
	main.call("_take_pickup", 0)
	player.global_position = Vector3(0, 1, -40)
	player.rotation.y = 0.0
	for i in range(60):
		await physics_frame
	var weapons: Array = player.get("weapons")
	var w: Dictionary = weapons[0]
	print("arme 3D chargée : ", w.has("glb"), "  animations : ", (w["anim"] as AnimationPlayer).get_animation_list() if w.has("anim") else [])
	await _shot("arme3d_repos")
	player.call("_fire", w)
	for i in range(3):
		await physics_frame
	await _shot("arme3d_tir")
	for i in range(30):
		await physics_frame
	w["ammo"] = 5
	player.call("_start_reload", w)
	for i in range(70):
		await physics_frame
	await _shot("arme3d_recharge")
	for i in range(160):
		await physics_frame
	print("après recharge -> munitions : ", w["ammo"])
	for kind in ["viseur", "poignee", "silencieux", "chargeur"]:
		print("pièce ", kind, " : '", player.call("apply_mod", kind), "'")
	await _shot("arme3d_pieces")
	for kind in ["elite_canon", "elite_lunette", "elite_detente", "elite_crosse"]:
		main.call("_apply_elite", 0, kind)
	await _shot("arme3d_elite")
	player.call("_apply_skin", w, 3)
	await _shot("arme3d_peinture")
	print("pièces : ", w["mods"])
	# Vue de côté de l'arme avec tout dessus
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	cam.fov = 40
	var gun := w["glb"] as Node3D
	var at := gun.global_position + gun.global_transform.basis * Vector3(0, 0, -0.15)
	cam.look_at_from_position(at + gun.global_transform.basis * Vector3(0.9, 0.15, 0), at, Vector3.UP)
	await _shot("arme3d_profil")
	print("ARME 3D TERMINEE")
	quit()
