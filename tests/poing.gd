extends SceneTree
# Pistolet 2027 et revolver 1960 : images en main, tir, recharge, pièces, peintures, établi, sauvegarde.

var main: Node
var player: Node3D


func _shot(name: String) -> void:
	for i in range(3):
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/poing_%s.png" % name)


func _wait(n: int) -> void:
	for i in range(n):
		await physics_frame


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(30)
	player = main.get("player")
	main.call("_take_pickup", 0)
	var weapons: Array = player.get("weapons")
	print("armes : ", weapons.size())
	# On les ramasse là où elles sont posées sur la carte
	for index in [4, 5]:
		var picks: Array = main.get("pickups")
		for i in range(picks.size()):
			if int(picks[i]["index"]) == index:
				player.global_position = (picks[i]["pos"] as Vector3) + Vector3(0, 0, 1.9)
				player.velocity = Vector3.ZERO
				player.rotation.y = 0.0
				(player.get("camera") as Node3D).rotation.x = -0.25
				(main.get("hud") as CanvasLayer).visible = false
				await _wait(20)
				await _shot("carte_%d" % index)
				main.call("_take_pickup", i)
				break
		var w: Dictionary = weapons[index]
		var tag := "pistolet" if index == 4 else "revolver"
		(player.get("camera") as Node3D).rotation.x = 0.0
		player.global_position = Vector3(0, 1, -40)
		await _wait(50)
		print(w["name"], " -> trouvée ", w["owned"], "  chargeur ", w["ammo"], "/", w["mag"], "  semi-auto ", not bool(w["auto"]))
		await _shot(tag + "_repos")
		player.call("_fire", w)
		await physics_frame
		await _shot(tag + "_tir")
		await _wait(30)
		w["ammo"] = 1
		player.call("_start_reload", w)
		await _wait(int(float(w["reload"]) * 60.0 * 0.4))
		await _shot(tag + "_recharge")
		await _wait(int(float(w["reload"]) * 60.0 * 0.65))
		print("   après recharge ", w["ammo"], "  chargeurs ", w["mags"])
		for kind in ["viseur", "silencieux", "poignee", "chargeur"]:
			print("   ", kind, " : '", player.call("apply_mod", kind), "'")
		player.call("_apply_skin", w, 5)
		await _shot(tag + "_pieces")
		for kind in ["elite_canon", "elite_lunette", "elite_detente", "elite_crosse"]:
			main.call("_apply_elite", index, kind)
		player.call("_apply_skin", w, 7)
		await _shot(tag + "_elite")
		player.call("apply_mod", "piece_canon_3")
		player.call("apply_mod", "piece_crosse_2")
		print("   canon rouge ", player.call("set_piece_level", index, "canon", 3), "  crosse bleue ", player.call("set_piece_level", index, "crosse", 2), "  chargeur ", w["mag"], "  dégâts ", w["damage"])
		var bench: Control = main.get("etabli")
		(main.get("hud") as CanvasLayer).visible = true
		bench.call("open")
		var ap: AnimationPlayer = bench.get("display_anim")
		ap.seek(4.8, true)
		await _shot(tag + "_etabli")
		print("   établi : ", bench.get("rows"))
		bench.call("close")
		player.call("_apply_skin", w, 6)
	main.call("save_game", 2)
	main.queue_free()
	await _wait(10)
	var again: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(again)
	await _wait(40)
	for index in [4, 5]:
		var w2: Dictionary = ((again.get("player") as Node).get("weapons") as Array)[index]
		print("reprise ", w2["name"], " -> ", w2["owned"], "  chargeur ", w2["mag"], "  canon niveau ", w2["levels"]["canon"], "  peinture ", w2["skin"], "  pièces ", (w2["mods"] as Array).size())
	DirAccess.remove_absolute("user://sauvegarde_test.json")
	print("POING TERMINE")
	quit()
