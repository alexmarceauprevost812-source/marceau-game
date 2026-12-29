extends SceneTree
# Fusil à pompe 1970 et fusil de précision 2027 : images, plombs, recharge cartouche par cartouche,
# lunette (zoom, souffle, précision), peintures, établi, sauvegarde.

var main: Node
var player: Node3D


func _check(what: String, ok: bool) -> void:
	print(("OK      " if ok else "ERROR   ") + what)


func _wait(n: int) -> void:
	for i in range(n):
		await physics_frame


func _shot(name: String) -> void:
	await _wait(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/longues_%s.png" % name)


func _target(at: Vector3) -> Node3D:
	var e: Node3D = main.call("_make_enemy", at, true, player, true)
	e.set("blind", true)
	return e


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
	var weapons: Array = player.get("weapons")
	_check("8 armes dans le jeu", weapons.size() == 8)
	var cam := player.get("camera") as Camera3D
	for index in [6, 7]:
		var tag := "pompe" if index == 6 else "precision"
		var picks: Array = main.get("pickups")
		var found := false
		for i in range(picks.size()):
			if int(picks[i]["index"]) == index:
				player.global_position = (picks[i]["pos"] as Vector3) + Vector3(0, 0, -2.0)
				player.rotation.y = PI
				cam.rotation.x = -0.25
				await _wait(15)
				await _shot(tag + "_carte")
				main.call("_take_pickup", i)
				found = true
				break
		_check("%s : trouvé sur la carte" % tag, found and bool(weapons[index]["owned"]))
		for e in get_nodes_in_group("enemies"):
			(e as Node).queue_free()
		player.global_position = Vector3(0, 1, -40)
		player.rotation.y = 0.0
		cam.rotation.x = 0.0
		await _wait(50)
		await _shot(tag + "_repos")
		var w: Dictionary = weapons[index]
		player.call("_fire", w)
		await _wait(2)
		await _shot(tag + "_tir")
		await _wait(18)
		await _shot(tag + "_manoeuvre")
		await _wait(60)
	# --- Fusil à pompe
	player.call("_select", 6)
	await _wait(30)
	var pump: Dictionary = weapons[6]
	var foe := _target(Vector3(0, 1, -44))
	await _wait(3)
	pump["ammo"] = 6
	player.call("_fire", pump)
	await _wait(2)
	_check("un coup de près abat un soldat d'élite à moitié ou plus (%d)" % (int(foe.get("health")) if is_instance_valid(foe) else 0), not is_instance_valid(foe) or int(foe.get("health")) <= 100)
	if is_instance_valid(foe):
		foe.queue_free()
	for e in get_nodes_in_group("enemies"):
		(e as Node).queue_free()
	await _wait(45)
	pump["ammo"] = 3
	pump["mags"] = [6, 2, 0]
	player.call("_start_reload", pump)
	await _wait(12)
	await _shot("pompe_recharge1")
	await _wait(28)
	await _shot("pompe_recharge2")
	_check("première cartouche en cours", String(player.get("shell_step")) == "cartouche")
	await _wait(190)
	_check("3 cartouches rentrées, la boîte entamée d'abord", int(pump["ammo"]) == 6 and pump["mags"] == [5, 0, 0] and String(player.get("shell_step")) == "")
	pump["ammo"] = 1
	player.call("_start_reload", pump)
	await _wait(30)
	player.set("shell_stop", true)
	await _wait(45)
	_check("on coupe après une cartouche pour tirer", int(pump["ammo"]) == 2 and float(player.get("reload_left")) <= 0.0)
	_check("chargeur long : 9 cartouches", String(player.call("apply_mod", "chargeur")) == "" and int(pump["mag"]) == 9)
	(player.get("unlocked_skins") as Array).append(3)
	player.call("_apply_skin", pump, 3)
	await _wait(20)
	await _shot("pompe_or")
	# --- Fusil de précision
	player.call("_select", 7)
	await _wait(30)
	var long: Dictionary = weapons[7]
	_check("pas de viseur en plus de la lunette", String(player.call("apply_mod", "viseur")) != "")
	long["ammo"] = 2
	player.call("_start_reload", long)
	for k in range(4):
		await _wait(40)
		await _shot("precision_recharge%d" % (k + 1))
	await _wait(60)
	_check("chargeur changé", int(long["ammo"]) == 5)
	foe = _target(Vector3(0, 1, -130))
	await _wait(3)
	player.set("hold_aim", true)
	await _wait(50)
	_check("dans la lunette : zoom, arme cachée", bool(player.get("scoped")) and cam.fov < 12.5 and not (player.get("holder") as Node3D).visible)
	var aim := foe.global_position + Vector3(0, 0.2, 0) - cam.global_position
	player.rotation.y = atan2(-aim.x, -aim.z)
	cam.rotation.x = atan2(aim.y, Vector2(aim.x, aim.z).length())
	await _shot("lunette")
	var life := int(foe.get("health"))
	player.call("_fire", long)
	await _wait(2)
	_check("touché à 90 m (%d -> %d)" % [life, int(foe.get("health")) if is_instance_valid(foe) else 0], not is_instance_valid(foe) or int(foe.get("health")) < life)
	await _wait(14)
	_check("on sort de la lunette pour la culasse", not bool(player.get("scoped")))
	await _wait(100)
	_check("puis on y revient", bool(player.get("scoped")))
	Input.action_press("sprint")
	await _wait(60)
	var still: Vector2 = player.get("sway")
	_check("souffle retenu : plus de tremblement", still.length() < 0.0003)
	Input.action_release("sprint")
	player.set("hold_aim", false)
	await _wait(60)
	_check("retour à la vue normale", not bool(player.get("scoped")) and absf(cam.fov - 75.0) < 0.1 and (player.get("holder") as Node3D).visible)
	# La lunette d'élite sert aussi à viser, avec moins de zoom
	player.call("_select", 0)
	main.call("_apply_elite", 0, "elite_lunette")
	player.set("hold_aim", true)
	await _wait(60)
	_check("mitraillette avec lunette d'élite : zoom moyen", bool(player.get("scoped")) and absf(cam.fov - 25.0) < 0.5)
	player.set("hold_aim", false)
	await _wait(60)
	# --- Établi et atelier
	for index in [6, 7]:
		player.call("_select", index)
		player.call("_apply_skin", weapons[index], 6)
		var tag2 := "pompe" if index == 6 else "precision"
		var bench: Control = main.get("etabli")
		bench.call("open")
		(bench.get("display_anim") as AnimationPlayer).seek(4.5, true)
		await _shot(tag2 + "_etabli")
		bench.call("close")
		var table: Control = (main.get("soir") as Node).get("atelier")
		(main.get("soir") as Control).visible = true
		table.call("open")
		await _wait(60)
		await _shot(tag2 + "_atelier")
		table.call("close")
		(main.get("soir") as Control).visible = false
	main.call("save_game", 2)
	main.queue_free()
	await _wait(10)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(40)
	var again: Array = (main.get("player") as Node).get("weapons")
	_check("sauvegarde : armes, tube long et lunette gardés", bool(again[6]["owned"]) and bool(again[7]["owned"]) and int(again[6]["mag"]) == 9 and again[0].has("scope"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	print("LONGUES TERMINE")
	quit()
