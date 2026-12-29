extends SceneTree
# Cherche les saccades : joue une minute en traversant le pays, note chaque image de plus de 40 ms
# et ce qui venait d'apparaître. À lancer seul.

var main: Node
var player: Node3D
var last: int = 0
var slow: Array = []
var frames: int = 0
var known: int = 0


func _step(what: String) -> void:
	await process_frame
	var now := Time.get_ticks_usec()
	var ms := (now - last) / 1000.0
	last = now
	frames += 1
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	if ms > 40.0:
		slow.append(ms)
		print("   message à l'écran : ", String(((main.get("hud") as Node).get("message_label") as Label).text).replace("\n", " / "), "  rendu ", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, " ms  pipelines ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW), "+", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE), "+", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH), "  alliés ", get_nodes_in_group("allies").size(), "  ennemis ", get_nodes_in_group("enemies").size())
		print("SACCADE %4d ms  %s  noeuds %+d  physique %d ms  position %s" % [int(ms), what, nodes - known, int(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0), player.global_position.round()])
	known = nodes


func _run_for(seconds: float, what: String, move: Vector3 = Vector3.ZERO) -> void:
	var from := slow.size()
	var start := Time.get_ticks_msec()
	var count := frames
	while Time.get_ticks_msec() - start < seconds * 1000.0:
		player.global_position += move * 0.016
		if move != Vector3.ZERO:
			player.global_position.y = 1.0
		await _step(what)
	print("%-22s %3d images/s, %d saccades" % [what, int((frames - count) / seconds), slow.size() - from])


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in range(60):
		await process_frame
	player = main.get("player")
	main.call("_take_pickup", 0)
	player.set("health", 1000000.0)
	last = Time.get_ticks_usec()
	await _run_for(4.0, "camp")
	await _run_for(8.0, "vers le village", Vector3(0, 0, -14))
	await _run_for(5.0, "village")
	var weapons: Array = player.get("weapons")
	for i in range(8):
		weapons[0]["ammo"] = 30
		player.call("_fire", weapons[0])
		await _run_for(0.4, "tir %d" % i)
	for i in range(2):
		player.set("mana", 100.0)
		player.call("_start_cast", "fire")
		await _run_for(1.6, "boule de feu %d" % i)
	for e in get_nodes_in_group("enemies").slice(0, 4):
		(e as Node).call("take_damage", 5000, Vector3.ZERO)
		await _run_for(0.6, "ennemi tué")
	main.set("day", 3)
	for i in range(4):
		main.call("_spawn_enemy")
		await _run_for(0.6, "ennemi apparaît")
	main.call("_check_alarms", Vector3(0, 1, -60))
	for i in range((main.get("alarm_state") as Array).size()):
		if (main.get("alarm_state") as Array)[i] == 1:
			main.call("_sound_alarm", i)
			print("alarme déclenchée")
	await _run_for(8.0, "alarme et blindé")
	await _run_for(12.0, "forêt", Vector3(9, 0, -16))
	print("TOTAL %d saccades sur %d images, pire %d ms" % [slow.size(), frames, int(slow.max()) if not slow.is_empty() else 0])
	print("SACCADES TERMINE")
	quit()
