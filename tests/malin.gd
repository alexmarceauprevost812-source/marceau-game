extends SceneTree
# Vérifie que les ennemis contournent un obstacle : un mur de 14 m entre l'ennemi et le joueur,
# puis une vraie maison de village.

func _initialize() -> void:
	root.set_meta("test_mode", true)
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in range(30):
		await physics_frame
	var player: Node3D = main.get("player")
	player.set("frozen", true)
	player.set("health", 100000.0)
	# 1) Un mur en travers de la route
	player.global_position = Vector3(12.5, 1, -182)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(14, 3, 0.5)
	shape.shape = bs
	wall.add_child(shape)
	wall.position = Vector3(12.5, 1.5, -190)
	root.add_child(wall)
	for smart in [0, 2]:
		var e: CharacterBody3D = main.call("_make_enemy", Vector3(12.5, 1, -198), false, player)
		e.set("smart", smart)
		e.set("speed", 4.0)
		var best := 99.0
		var frames := 0
		while frames < 900 and best > 1.7:
			await physics_frame
			frames += 1
			best = minf(best, e.global_position.distance_to(player.global_position))
		print("mur, intelligence ", smart, " -> arrivé : ", best <= 1.7, "  en ", snappedf(frames / 60.0, 0.1), " s  fin : ", e.global_position)
		e.queue_free()
	wall.queue_free()
	# 2) Trois ennemis de l'autre côté des maisons de Sainte-Aurore
	player.global_position = Vector3(0, 1, -80)
	var arrived := 0
	var starts := [Vector3(-52, 1, -80), Vector3(50, 1, -96), Vector3(-48, 1, -110)]
	var list: Array = []
	for st in starts:
		var e2: CharacterBody3D = main.call("_make_enemy", main.call("_free_spot", st, 0.0, 3.0), false, player)
		e2.set("speed", 4.5)
		list.append(e2)
	var seen := {}
	for f in range(1800):
		await physics_frame
		for e3 in list:
			if is_instance_valid(e3) and (e3 as Node3D).global_position.distance_to(player.global_position) < 2.0:
				seen[e3] = true
	arrived = seen.size()
	print("village -> ennemis arrivés au joueur : ", arrived, " / 3")
	player.global_position = Vector3(0, 1, -80)
	main.set("started", true)
	print("ennemis voulus dans un village (jour 1) : ", main.call("_enemy_target"))
	main.set("day", 5)
	print("ennemis voulus dans un village (jour 5) : ", main.call("_enemy_target"))
	player.global_position = Vector3(-200, 1, -600)
	print("ennemis voulus en forêt (jour 5) : ", main.call("_enemy_target"))
	print("MALIN TERMINE")
	quit()
