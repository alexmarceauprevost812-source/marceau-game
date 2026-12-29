extends SceneTree
# Le camp de 20 h : livre en main, incantation, bouclier, lune, puis le matin.
var main: Node


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/camp_nuit_%s.png" % name)


func _pause(seconds: float) -> void:
	await create_timer(seconds).timeout


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _pause(0.6)
	var player: Node3D = main.get("player")
	main.call("_take_pickup", 0)
	player.set("health", 100000.0)
	player.global_position = Vector3(70, 1, -230)
	main.set("evening_auto", true)
	main.set("summary_time", 6.0)
	main.set("clock", float(main.get("day_length")) * 14.0 / 12.0 - 0.5)
	await _pause(0.2)
	for e in get_nodes_in_group("enemies"):
		(e as Node).remove_from_group("enemies")
		(e as Node).queue_free()
	player.set("since_hit", 99.0)
	var wait := 0
	while not bool(main.get("resting")) and wait < 600:
		await process_frame
		wait += 1
	print("OK      le camp démarre" if bool(main.get("resting")) else "ERROR   le camp ne démarre pas")
	await _pause(0.1)
	print("OK      livre en main" if (player.get("camera") as Node).find_children("livre_corps", "", true, false).size() == 1 else "ERROR   pas de livre")
	var at := 0.1
	for s in [["1_livre", 1.1], ["2_runes", 3.4], ["3_colonne", 4.6], ["4_dome", 6.2], ["5_lune", 8.6], ["6_menu", 10.5]]:
		await _pause(float(s[1]) - at)
		at = float(s[1])
		await _shot(s[0])
	wait = 0
	while int(main.get("day")) == 1 and wait < 3000:
		await process_frame
		wait += 1
	await _pause(0.5)
	await _shot("7_matin")
	await _pause(3.5)
	await _shot("8_apres")
	var left := (player.get("camera") as Node).find_children("livre_corps", "", true, false).size()
	print("OK      livre rangé, arme en main" if left == 0 and not bool(main.get("resting")) and (player.get("holder") as Node3D).visible else "ERROR   livre encore là")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	print("CAMP_NUIT TERMINE")
	quit()
