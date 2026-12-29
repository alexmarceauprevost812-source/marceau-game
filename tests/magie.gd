extends SceneTree
# Touches de magie (E, X), camp de base, sprint en double appui, zombies plus durs,
# soldats dès le jour 1, et camp de survie automatique à 20 h.

var main: Node
var player: CharacterBody3D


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
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/magie_%s.png" % name)


func _clear() -> void:
	for e in get_nodes_in_group("enemies"):
		(e as Node).remove_from_group("enemies")
		(e as Node).queue_free()


func _message() -> String:
	return String(((main.get("hud") as Node).get("message_label") as Label).text)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(30)
	player = main.get("player")
	main.call("_take_pickup", 0)
	player.set("health", 100000.0)
	var out := Vector3(-120, 1, -150)      # en forêt, loin de tout
	player.global_position = out
	await _wait(20)
	# --- E et X
	_clear()
	player.set("mana", 100.0)
	await _tap("interact")
	_check("E lance le feu", float(player.get("cast_time")) >= 0.0 and String(player.get("cast_kind")) == "fire" and float(player.get("mana")) <= 71.0)
	await _wait(150)
	var seen: Array[String] = []
	for i in range(4):
		await _tap("magic_next")
		seen.append(String(player.get("magic")))
	_check("X passe par les 4 magies %s" % [seen], seen == (["water", "heart", "camp", "fire"] as Array[String]))
	(main.get("hud") as Node).call("set_hint", "E : test")
	player.set("mana", 100.0)
	var spot: Vector3 = (main.get("pickups") as Array)[0]["pos"]
	player.global_position = spot + Vector3(0.6, 0, 0.6)
	await _wait(10)
	Input.action_press("interact")
	await _wait(2)
	Input.action_release("interact")
	_check("près d'un objet, E ne lance pas de magie", float(player.get("cast_time")) < 0.0)
	player.global_position = out
	await _wait(30)
	# --- Camp de base
	_clear()
	player.set("magic", "camp")
	player.set("since_hit", 99.0)
	player.set("mana", 100.0)
	var foe: Node3D = main.call("_make_enemy", out + Vector3(8, 0, 0), true, player)
	foe.set("blind", true)
	await _tap("interact")
	_check("ennemi trop près : camp refusé", float(player.get("cast_time")) < 0.0 and _message().begins_with("Pas à l'abri"))
	_clear()
	await _wait(2)
	await _tap("interact")
	_check("à l'abri : le sort commence", String(player.get("cast_kind")) == "camp" and float(player.get("cast_time")) >= 0.0)
	await _wait(360)
	_clear()
	var base: Node3D = main.get("base")
	_check("camp bâti, 50 de magie payés", is_instance_valid(base) and float(player.get("mana")) < 90.0)
	await _wait(60)
	await _shot("camp")
	player.set("health", 40.0)
	player.set("since_hit", 0.0)     # sans la guérison lente habituelle
	player.global_position = base.global_position + Vector3(0, 1, 2.6)
	player.set("since_shot", 99.0)
	await _wait(5)
	foe = main.call("_make_enemy", base.global_position + Vector3(14, 1, 0), true, player)
	await _wait(120)
	_check("dans le camp : caché et soigné (%d)" % int(player.get("health")), bool(main.get("sheltered")) and bool(foe.get("blind")) and float(player.get("health")) > 48.0)
	_check("la barre de vie suit la guérison", absf(((main.get("hud") as Node).get("health_bar") as ProgressBar).value - float(player.get("health"))) < 2.0)
	player.call("_fire", (player.get("weapons") as Array)[0])
	await _wait(4)
	_check("un tir trahit la place", not bool(main.get("sheltered")) and not bool(foe.get("blind")))
	_clear()
	# --- Course et sprint
	player.set("health", 100000.0)
	player.global_position = Vector3(0, 1, 40)
	player.set("stamina", 100.0)
	Input.action_press("move_forward")
	await _wait(10)
	var speeds: Array[float] = [Vector2(player.velocity.x, player.velocity.z).length()]
	await _wait(30)
	Input.action_press("sprint")
	await _wait(8)
	speeds.append(Vector2(player.velocity.x, player.velocity.z).length())
	Input.action_release("sprint")
	await _wait(4)
	Input.action_press("sprint")
	await _wait(8)
	speeds.append(Vector2(player.velocity.x, player.velocity.z).length())
	await _shot("sprint")
	_check("marche, course, sprint : %.1f, %.1f, %.1f" % speeds, speeds[1] > speeds[0] + 1.0 and speeds[2] > speeds[1] + 1.0)
	Input.action_release("sprint")
	Input.action_release("move_forward")
	# --- Ennemis
	var z: Node = main.call("_make_enemy", Vector3(0, 1, 30), false, player)
	_check("zombie du jour 1 : 110 points", int(z.get("health")) == 110)
	main.set("day", 5)
	z = main.call("_make_enemy", Vector3(4, 1, 30), false, player)
	_check("zombie du jour 5 : 158 points", int(z.get("health")) == 158)
	main.set("day", 1)
	_clear()
	main.call("_activate_village", 0)
	var soldiers := 0
	for e in get_nodes_in_group("enemies"):
		soldiers += 1 if bool((e as Node).get("ranged")) else 0
	_check("jour 1 : %d soldats au village" % soldiers, soldiers == 4)
	_clear()
	# --- 20 h
	player.global_position = out
	player.set("health", 100.0)
	player.set("magic", "fire")
	main.set("evening_auto", true)
	main.set("summary_time", 1.0)
	foe = main.call("_make_enemy", out + Vector3(10, 0, 0), true, player)
	foe.set("blind", true)
	main.set("clock", float(main.get("day_length")) * 14.0 / 12.0 + 1.0)
	await _wait(30)
	_check("20 h en plein combat : on attend", not bool(main.get("resting")) and _message().begins_with("20 h"))
	_clear()
	player.set("since_hit", 99.0)
	await _wait(10)
	_check("combat fini : le camp se fait tout seul", bool(main.get("resting")))
	for i in range(1500):
		await physics_frame
		if not bool(main.get("resting")):
			break
	_check("matin du jour 2", int(main.get("day")) == 2)
	main.queue_free()
	await _wait(10)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(40)
	_check("sauvegarde : le camp de base est encore là", is_instance_valid(main.get("base")))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	print("MAGIE TERMINE")
	quit()
