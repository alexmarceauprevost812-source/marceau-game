extends "res://tests/partie.gd"
# Les messages ne cachent rien d'autre à l'écran.


func _initialize() -> void:
	root.set_meta("test_mode", true)
	root.set_disable_input(true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	await _start()
	main.call("_take_pickup", 0)
	(main.get("site_state") as Array).fill(2)
	player.global_position = Vector3(8, 1, 48)
	_calm()
	await _wait(20)
	var hud: Node = main.get("hud")
	var label: Label = hud.get("message_label")
	var texts := [
		"Le pigeon : des soldats au nord-ouest, à 50 m !",
		"SAINT-ÉLOI-DU-NORD EST LIBRE !\nLe village devient une base : achète et modifie tes armes au magasin, près du drapeau.",
		"Camp de base bâti ! À l'intérieur, les ennemis ne te voient pas et tu reprends des forces.\nSi tu tires, tu trahis ta place quelques secondes.",
		"Solange rejoint ton équipe et combat à tes côtés.",
	]
	for i in range(texts.size()):
		hud.call("set_hint", "E : prendre l'arme")
		hud.call("show_message", texts[i])
		await _wait(3)
		var box := label.get_global_rect()
		var hidden: Array = []
		for n in ["day_label", "saved_label", "camp_label", "score_label", "stamina_bar", "mana_bar", "health_bar", "health_label", "weapon_label", "ammo_label", "hint_label", "compass_label"]:
			if box.intersects((hud.get(n) as Control).get_global_rect()):
				hidden.append(n)
		_check("message %d (%d lignes, haut %d) ne cache rien %s" % [i, label.get_line_count(), int(box.position.y), hidden], hidden.is_empty() and box.size.x <= 661.0 and label.get_line_count() * 20 < box.size.y)
		await _shot("4%d_message" % i)
	hud.set("message_time", 0.01)
	for i in range(5):
		await process_frame      # des images, pas des pas de physique : c'est _process qui l'efface
	print("texte : ", label.text)
	_check("le fond disparaît avec le message", not label.visible)
	print("ECRAN TERMINE")
	quit()
