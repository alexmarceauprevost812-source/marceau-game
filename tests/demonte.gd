extends SceneTree
# Démonter les armes : vue en morceaux, morceaux changés, accessoires qui passent d'une arme à l'autre.

var main: Node
var player: Node3D
var bench: Control


func _check(what: String, ok: bool) -> void:
	print(("OK      " if ok else "ERROR   ") + what)


func _wait(frames: int) -> void:
	for i in range(frames):
		await physics_frame
	await process_frame


func _shot(name: String) -> void:
	await _wait(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://tests/demonte_%s.png" % name)


func _row(name: String) -> void:
	bench.call("move", (bench.get("rows") as Array).find(name) - int(bench.get("selected")))


func _stats(w: Dictionary) -> Array:
	return [snappedf(w["spread"], 0.0001), snappedf(w["recoil"], 0.0001), snappedf(w["kick"], 0.0001), w["silenced"], (w["muzzle"] as Vector3).snappedf(0.001)]


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(30)
	player = main.get("player")
	bench = main.get("etabli")
	for index in [0, 2, 4, 5]:
		player.call("give_weapon", index)
	player.call("_select", 0)
	var weapons: Array = player.get("weapons")
	var smg: Dictionary = weapons[0]
	var plain := _stats(smg)
	for mod in ["viseur", "poignee", "silencieux", "piece_ressort_3", "piece_canon_2", "piece_crosse_4"]:
		player.call("apply_mod", mod)
	var dressed := _stats(smg)
	bench.call("open")
	await _wait(20)
	bench.call("take_apart")
	await _wait(70)
	_check("R : l'arme est en morceaux (%d)" % (bench.get("homes") as Dictionary).size(), bool(bench.get("apart")) and (bench.get("homes") as Dictionary).size() >= 8)
	await _shot("mitraillette")
	_row("canon")
	bench.call("change", 1)
	_row("crosse")
	bench.call("change", 1)
	await _wait(60)
	_check("canon bleu et crosse or montés", int(smg["levels"]["canon"]) == 2 and int(smg["levels"]["crosse"]) == 4)
	await _shot("morceaux_changes")
	bench.call("take_apart")
	await _wait(60)
	var back := true
	for p in (bench.get("homes") as Dictionary):
		back = back and (p as Node3D).position.is_equal_approx(bench.get("homes")[p])
	_check("R encore : chaque morceau est revenu à sa place", back and not bool(bench.get("apart")))
	await _shot("remontee")
	player.call("set_piece_level", 0, "canon", 1)
	player.call("set_piece_level", 0, "crosse", 1)
	for kind in ["viseur", "poignee", "silencieux"]:
		_row(kind)
		bench.call("change", -1)
	await _wait(40)
	_check("accessoires enlevés : chiffres d'origine", _stats(smg) == plain and (smg["mod_kinds"] as Array).is_empty())
	_check("ils sont en réserve", player.get("acc_stock") == {"viseur": 1, "poignee": 1, "silencieux": 1})
	bench.call("change", 1)
	_check("on peut les remonter", (smg["mod_kinds"] as Array) == ["silencieux"] and bool(smg["silenced"]))
	bench.call("change", 1)
	_check("pas deux fois le même", (smg["mod_kinds"] as Array).size() == 1)
	bench.call("change", -1)
	bench.call("close")
	# Le même viseur passe sur d'autres armes, même celles construites par code
	for index in [2, 4]:
		player.call("_select", index)
		var w: Dictionary = weapons[index]
		var before := _stats(w)
		for kind in ["viseur", "poignee", "silencieux"]:
			player.call("mount_accessory", kind)
		_check("%s : les trois accessoires de la mitraillette sont montés" % w["name"], (w["mod_kinds"] as Array).size() == 3 and _stats(w) != before)
		for kind in ["viseur", "poignee", "silencieux"]:
			player.call("remove_accessory", kind)
		_check("%s : enlevés, chiffres d'origine" % w["name"], _stats(w) == before)
	# Images des deux armes de poing en morceaux
	for index in [4, 5]:
		player.call("_select", index)
		bench.call("open")
		bench.call("take_apart")
		await _wait(60)
		await _shot("poing_%d" % index)
		bench.call("close")
	player.call("_select", 0)
	player.call("mount_accessory", "viseur")
	main.call("save_game", 2)
	main.queue_free()
	await _wait(3)
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(20)
	player = main.get("player")
	_check("sauvegarde : viseur monté, le reste en réserve", player.get("acc_stock") == {"viseur": 0, "poignee": 1, "silencieux": 1} and ((player.get("weapons") as Array)[0]["mod_kinds"] as Array) == ["viseur"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	print("DEMONTE TERMINE", "" if dressed != plain else " (accessoires sans effet)")
	quit()
