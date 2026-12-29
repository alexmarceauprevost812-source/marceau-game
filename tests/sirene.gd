extends SceneTree
# La sirène sonne à chaque début de journée : nouvelle partie, matin suivant, partie reprise.

var main: Node


func _check(what: String, ok: bool) -> void:
	print(("OK      " if ok else "ERROR   ") + what)


func _wait(seconds: float) -> void:
	for i in range(int(seconds * 60.0)):
		await physics_frame


func _sounds() -> bool:
	return (main.get("siren") as AudioStreamPlayer).playing


func _open() -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	_open()
	await _wait(1.0)
	_check("nouvelle partie : elle sonne", _sounds())
	main.call("_take_pickup", 0)
	await _wait(6.0)
	_check("arme prise : elle s'éteint", not _sounds())
	(main.get("player") as Node).set("health", 100000.0)
	main.set("summary_time", 0.3)
	main.set("clock", float(main.get("day_length")) + 1.0)
	await _wait(0.2)
	main.call("open_book")
	await _wait(1.0)
	_check("la nuit : silence", not _sounds())
	var tries := 0
	while bool(main.get("resting")) and tries < 40:
		tries += 1
		await _wait(0.25)
	await _wait(2.0)
	(main.get("player") as Node).set("health", 100000.0)   # immobile, il se ferait tuer pendant l'écoute
	_check("matin du jour %d : elle sonne" % main.get("day"), int(main.get("day")) == 2 and _sounds())
	await _wait(9.0)
	_check("toujours forte après 11 s", (main.get("siren") as AudioStreamPlayer).volume_db > -9.0)
	await _wait(7.0)
	_check("puis elle s'éteint toute seule", not _sounds())
	main.queue_free()
	await _wait(0.2)
	_open()
	await _wait(3.0)
	(main.get("player") as Node).set("health", 100000.0)
	_check("partie reprise au matin : elle sonne", _sounds() and bool(main.get("started")))
	await _wait(15.0)
	_check("puis elle s'éteint", not _sounds())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	print("SIRENE TERMINE")
	quit()
