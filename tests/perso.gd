extends SceneTree
# Images des ennemis dans chaque animation : infecté, soldat, soldat d'élite.
# Lancer avec : godot --path . --script res://tests/perso.gd

var main: Node
var cam: Camera3D


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/perso_%s.png" % name)


func _make(kind: String, at: Vector3) -> CharacterBody3D:
	var e: CharacterBody3D = load("res://scripts/enemy.gd").new()
	e.set("ranged", kind != "infecte")
	e.set("elite", kind == "elite")
	e.position = at
	main.add_child(e)
	e.set_physics_process(false)
	e.set_process(false)
	return e


func _aim(e: Node, amount: float) -> void:
	var m: Node3D = e.get("model")
	m.rotation.y = PI - 1.06 * amount
	if e.get("aim_head") != null:
		(e.get("aim_head") as Node).set("turn", 1.06 * amount)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in range(20):
		await physics_frame
	(main.get("hud") as CanvasLayer).visible = false
	cam = Camera3D.new()
	cam.fov = 38.0
	main.add_child(cam)
	cam.current = true
	var at := Vector3(30, 0.9, 40)
	var poses := {
		"infecte": [["repos", 0.5], ["marche", 0.3], ["attaque", 0.2], ["attaque", 0.45], ["mort", 1.6]],
		"soldat": [["repos", 0.5], ["marche", 0.3], ["course", 0.2], ["marche_vise", 0.3], ["mort", 1.6]],
		"elite": [["vise", 0.3], ["dos", 0.5]],
	}
	for kind in poses:
		var e := _make(kind, at)
		print(kind, " santé ", e.get("health"))
		var ap: AnimationPlayer = e.get("anim")
		var n := 0
		for pose in poses[kind]:
			var what: String = pose[0]
			ap.play("repos" if what == "dos" else what)
			ap.seek(float(pose[1]), true)
			ap.pause()
			_aim(e, 1.0 if what.contains("vise") else 0.0)
			var from := Vector3(-1.3, 0.35, 3.4) if what == "dos" else Vector3(-1.3, 0.35, -3.4)
			cam.look_at_from_position(at + from, at, Vector3.UP)
			for f in range(3):
				await physics_frame
			await _shot("%s_%d" % [kind, n])
			n += 1
		if kind == "soldat":
			# Vu par sa cible, en train de viser
			ap.play("vise")
			ap.seek(0.3, true)
			_aim(e, 1.0)
			cam.look_at_from_position(at + Vector3(0, 0.6, -3.4), at + Vector3(0, 0.1, 0), Vector3.UP)
			for f in range(3):
				await physics_frame
			await _shot("soldat_vise_face")
		e.free()
	print("PERSOS TERMINES")
	quit()
