extends SceneTree
# Chalet caché (porte, cachette, collisions en marchant), hameau des Buttes-Vertes, course et sprint.

var main: Node
var player: CharacterBody3D
var cam: Camera3D


func _check(what: String, ok: bool) -> void:
	print(("OK      " if ok else "ERROR   ") + what)


func _wait(n: int) -> void:
	for i in range(n):
		await physics_frame


func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(2)
	Input.action_release(action)
	await _wait(2)


func _shot(name: String) -> void:
	await _wait(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/lieux_%s.png" % name)


func _look(from: Vector3, to: Vector3) -> void:
	cam.current = true
	cam.look_at_from_position(from, to, Vector3.UP)


func _walk(from: Vector3, yaw: float, frames: int) -> void:
	player.global_position = from
	player.rotation.y = yaw
	await _wait(5)
	Input.action_press("move_forward")
	await _wait(frames)
	Input.action_release("move_forward")
	await _wait(5)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(30)
	player = main.get("player")
	main.call("_take_pickup", 0)
	player.set("health", 1000000.0)
	var world: Node3D = main.get("world")
	var hud := main.get("hud") as CanvasLayer
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.far = 3000.0
	root.add_child(cam)
	# Rien n'est posé trop près d'un autre lieu, d'une route ou de la rivière
	var spots: Array = [world.get("HIDDEN_CABIN"), world.get("HAMLET")]
	for i in range(2):
		var near := 9999.0
		for p in world.get("places"):
			var d := (p["pos"] as Vector3).distance_to(spots[i])
			if d > 1.0:
				near = minf(near, d)
		_check("lieu %d libre : autre lieu à %d m, route à %d m" % [i, int(near), int(world.call("road_distance", spots[i]))], near > 60.0 and float(world.call("road_distance", spots[i])) > [20.0, 48.0][i])
	# --- Chalet
	var cabin := world.get("hidden_cabin") as Node3D
	var o := cabin.global_position
	await _walk(o + Vector3(0, 1, 5), 0.0, 90)
	_check("porte fermée : on reste dehors", player.global_position.z > o.z)
	_check("indice : %s" % (hud.get("hint_label") as Label).text, (hud.get("hint_label") as Label).text == "E : ouvrir la porte")
	hud.visible = false
	_look(o + Vector3(9, 2.6, 12), o + Vector3(0, 2.4, -3))
	await _shot("chalet")
	await _tap("interact")
	await _wait(60)
	_check("la porte ne lance pas de magie", float(player.get("cast_time")) < 0.0)
	await _walk(o + Vector3(0, 1, 2), 0.0, 40)
	_check("porte ouverte : on entre", player.global_position.z < o.z - 0.6)
	# Vers la bibliothèque de gauche
	await _walk(o + Vector3(-2.7, 1, -3.3), 0.0, 40)
	_check("la bibliothèque bloque", player.global_position.z > o.z - 4.6)
	_look(o + Vector3(0.5, 1.7, -1.2), o + Vector3(-1.6, 1.2, -4.9))
	await _shot("salon")
	_check("indice de la cachette", (hud.get("hint_label") as Label).text.begins_with("E : tirer le livre"))
	await _tap("interact")
	await _wait(100)
	await _walk(o + Vector3(-2.7, 1, -3.6), 0.0, 35)
	_check("on entre dans la cachette", player.global_position.z < o.z - 5.2)
	_look(o + Vector3(-2.3, 1.7, -5.55), o + Vector3(0.3, 0.95, -6.35))
	await _shot("outils")
	# --- Hameau
	var h := world.get("HAMLET") as Vector3
	await _walk(h + Vector3(0, 1, -16), 0.0, 110)
	_check("on ne traverse pas une maison-butte", player.global_position.z > h.z - 26.6)
	player.global_position = h + Vector3(0, 1, 34)
	_look(h + Vector3(3, 1.7, 40), h + Vector3(0, 2.0, 0))
	await _shot("hameau")
	_look(h + Vector3(4.5, 1.7, -8.5), h + Vector3(0, 1.6, -24))
	await _shot("maison")
	# --- Course et sprint
	(player.get("camera") as Camera3D).current = true
	var anim := player.get("move_anim") as AnimationPlayer
	player.call("give_weapon", 4)
	player.call("give_weapon", 0)
	player.global_position = Vector3(0, 1, -30)
	player.rotation.y = 0.0
	await _wait(10)
	_check("immobile : repos", anim.current_animation == "repos")
	for i in [0, 4]:
		player.call("give_weapon", i)
		player.global_position = Vector3(0, 1, -30)
		player.set("stamina", 100.0)
		Input.action_press("move_forward")
		await _wait(30)
		_check("on avance : course", anim.current_animation == "course")
		await _shot("course_%d" % i)
		await _tap("sprint")
		Input.action_press("sprint")
		await _wait(35)
		_check("double appui : %s" % anim.current_animation, anim.current_animation == ("sprint" if i == 0 else "sprint_poing"))
		await _shot("sprint_%d" % i)
		player.set("since_shot", 0.0)
		await _wait(3)
		_check("tirer relève l'arme", anim.current_animation == "course")
		Input.action_release("sprint")
		Input.action_release("move_forward")
		await _wait(20)
	print("LIEUX TERMINE")
	quit()
