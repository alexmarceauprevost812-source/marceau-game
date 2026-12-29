extends SceneTree
# Visée au clic droit avec chaque arme : images, tir groupé, vitesse, croix cachée.

var main: Node
var player: Node3D


func _check(what: String, ok: bool) -> void:
	print(("OK      " if ok else "ERROR   ") + what)


func _wait(n: int) -> void:
	for i in range(n):
		await physics_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/viser_%s.png" % name)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(30)
	player = main.get("player")
	main.call("_take_pickup", 0)
	player.set("health", 100000.0)
	player.global_position = Vector3(0, 1, -40)
	var cam := player.get("camera") as Camera3D
	var hud: Node = main.get("hud")
	var weapons: Array = player.get("weapons")
	for i in range(weapons.size() - 1):
		player.call("give_weapon", i)
		player.set("hold_aim", true)
		await _wait(45)
		await _shot("%d" % i)
		if i == 0:
			_check("vue rapprochée, croix cachée", absf(cam.fov - 52.0) < 0.5 and not ((hud.get("cross_parts") as Array)[0] as Control).visible)
			_check("l'arme reste visible (pas de lunette)", (player.get("holder") as Node3D).visible and not bool(player.get("scoped")))
		player.call("apply_mod", "viseur")
		await _wait(8)
		await _shot("%d_viseur" % i)
		player.set("hold_aim", false)
		await _wait(20)
	_check("on relâche : vue normale", absf(cam.fov - 75.0) < 0.5 and float(player.get("aim")) == 0.0)
	print("VISER TERMINE")
	quit()
