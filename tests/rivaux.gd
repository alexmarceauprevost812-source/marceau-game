extends SceneTree
# Zombies contre soldats : ils se battent entre eux, sans récompense pour le joueur.

var main: Node
var player: CharacterBody3D


func _wait(n: int) -> void:
	for i in range(n):
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("OK      " if ok else "ERROR   ") + what)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(20)
	player = main.get("player")
	player.global_position = Vector3(0, 1, -40)
	player.set("health", 100000.0)
	# Le joueur regarde de loin : le zombie et le soldat sont plus proches l'un de l'autre
	var soldier: CharacterBody3D = main.call("_make_enemy", Vector3(-3, 1, -66), true, player)
	var zombie: CharacterBody3D = main.call("_make_enemy", Vector3(3, 1, -66), false, player)
	soldier.set("health", 400)
	zombie.set("health", 400)
	await _wait(40)
	_check("ils se visent l'un l'autre", soldier.get("rival") == zombie and zombie.get("rival") == soldier)
	# Le soldat rate parfois ses premiers tirs : on lui laisse jusqu'à 12 secondes
	await _wait(300)
	for i in range(420):
		if int(soldier.get("health")) < 400 and int(zombie.get("health")) < 400:
			break
		await _wait(1)
	_check("les deux sont blessés (soldat %d, zombie %d)" % [soldier.get("health"), zombie.get("health")], int(soldier.get("health")) < 400 and int(zombie.get("health")) < 400)
	_check("le joueur n'a rien reçu", float(player.get("health")) >= 100000.0)
	# Image prise de côté, juste à côté du combat
	var cam := Camera3D.new()
	root.add_child(cam)
	var mid := (soldier.global_position + zombie.global_position) * 0.5
	var line := (zombie.global_position - soldier.global_position).normalized()
	cam.look_at_from_position(mid + Vector3(-line.z, 0, line.x) * 3.2 + Vector3(0, 0.6, 0), mid, Vector3.UP)
	cam.current = true
	(main.get("hud") as CanvasLayer).visible = false
	await _wait(20)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/rivaux.png")
	(player.get("camera") as Camera3D).current = true
	cam.queue_free()
	# Le joueur s'approche tout près du soldat : il redevient la cible
	var beside := soldier.global_position + (soldier.global_position - zombie.global_position).normalized() * 1.2
	zombie.global_position = soldier.global_position + Vector3(9, 0, 0)
	player.global_position = Vector3(beside.x, 1, beside.z)
	await _wait(40)
	_check("le joueur plus proche redevient la cible du soldat", soldier.get("rival") == null)
	player.global_position = Vector3(0, 1, -40)
	# Tué par l'autre camp : pas de récompense ; tué par le joueur : récompense
	var money := int(main.get("ferraille"))
	var points := int(main.get("score"))
	var third: CharacterBody3D = main.call("_make_enemy", Vector3(6, 1, -70), false, player)
	third.connect("died", main._on_enemy_died)
	third.call("take_damage", 500, Vector3.ZERO, true)
	_check("tué par l'autre camp : rien gagné", int(main.get("ferraille")) == money and int(main.get("score")) == points)
	soldier.connect("died", main._on_enemy_died)
	soldier.call("take_damage", 5000)
	_check("tué par le joueur : +5 de ferraille, +1 point", int(main.get("ferraille")) == money + 5 and int(main.get("score")) == points + 1)
	await _wait(40)
	_check("sans rival, le zombie revient vers le joueur", zombie.get("rival") == null and zombie.call("_foe") == player)
	zombie.call("take_damage", 5000)
	# Un vrai combat jusqu'au bout
	var a: CharacterBody3D = main.call("_make_enemy", Vector3(-3, 1, -66), true, player)
	var b: CharacterBody3D = main.call("_make_enemy", Vector3(3, 1, -66), false, player)
	var frames := 0
	while is_instance_valid(a) and is_instance_valid(b) and frames < 1500:
		frames += 1
		await physics_frame
	_check("un des deux tombe (après %d s)" % int(frames / 60.0), not is_instance_valid(a) or not is_instance_valid(b))
	# Garnison du jour 2 : que des soldats
	main.set("day", 2)
	main.call("_activate_village", 1)
	var guards := get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return int(e.get_meta("village", -1)) == 1)
	_check("garnison du jour 2 : 5 soldats", guards.size() == 5 and guards.all(func(e: Node) -> bool: return bool(e.get("ranged"))))
	print("RIVAUX TERMINE")
	quit()
