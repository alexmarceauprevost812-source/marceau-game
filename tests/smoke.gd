extends SceneTree
# Test rapide : début de partie, armes, tir, magie, peintures, dégâts, survivant.
# Lancer avec : godot --headless --path . --script res://tests/smoke.gd

func _initialize() -> void:
	_run()


func _run() -> void:
	root.set_meta("test_mode", true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	var main: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	for i in range(30):
		await physics_frame

	var player: Node = main.get("player")
	print("avant l'arme -> partie commencée : ", main.get("started"), "  ennemis : ", get_nodes_in_group("enemies").size(), "  armes à ramasser : ", (main.get("pickups") as Array).size())

	# Sort du cœur dans la tente (lieu sûr) : santé et magie au plein. Durée raccourcie pour le test.
	player.set("health", 30.0)
	player.set("mana", 10.0)
	player.set("since_hit", 10.0)
	print("cœur accepté au calme : ", player.call("_start_cast", "heart"), "  durée prévue : ", player.get("cast_grow"), " s")
	player.set("cast_grow", 1.0)
	for i in range(130):
		await physics_frame
	print("après le cœur -> vie : ", player.get("health"), "  magie : ", player.get("mana"))

	# On prend l'arme de la caisse : la partie doit commencer
	main.call("_take_pickup", 0)
	for i in range(30):
		await physics_frame
	var enemies := get_nodes_in_group("enemies")
	print("après l'arme -> partie commencée : ", main.get("started"), "  ennemis : ", enemies.size())

	# On reçoit toutes les armes, on tire et on change de peinture
	var weapons: Array = player.get("weapons")
	for i in range(weapons.size()):
		player.call("give_weapon", i)
		var w: Dictionary = weapons[i]
		player.call("_fire", w)
		player.call("_next_skin", w)
		await physics_frame
		print("arme ", w["name"], " munitions ", w["ammo"], " peinture ", w["skin"])
	player.call("_select", 0)

	# Pièces d'arme : on les monte toutes sur la mitraillette, puis on réessaie (doit être refusé)
	var before: Dictionary = weapons[0].duplicate()
	for kind in ["viseur", "poignee", "chargeur", "silencieux"]:
		var answer := String(player.call("apply_mod", kind))
		if answer != "":
			print("ERREUR pièce ", kind, " : ", answer)
	print("pièces : ", weapons[0]["mods"], "  chargeur ", before["mag"], " -> ", weapons[0]["mag"], "  dispersion ", before["spread"], " -> ", weapons[0]["spread"], "  recul ", before["recoil"], " -> ", weapons[0]["recoil"], "  silencieux ", weapons[0]["silenced"])
	print("deuxième viseur refusé : ", String(player.call("apply_mod", "viseur")))
	player.call("_fire", weapons[0])

	# Sort d'eau : remet la vie et l'endurance au maximum
	player.set("health", 40.0)
	player.set("stamina", 5.0)
	player.call("_start_cast", "water")
	for i in range(110):
		await physics_frame
	print("après le sort d'eau -> vie : ", player.get("health"), " (inchangée)  endurance : ", player.get("stamina"))
	player.call("take_damage", 5)
	print("cœur refusé en danger : ", not bool(player.call("_start_cast", "heart")))

	# Dégâts directs sur un ennemi, puis sort complet (mains + boule de feu)
	(enemies[0] as Node).call("take_damage", 500)
	print("sort lancé : ", player.call("_start_cast"))
	for i in range(120):
		await physics_frame
	print("sort terminé : ", float(player.get("cast_time")) < 0.0, "  score : ", main.get("score"))

	# Le joueur prend un coup, puis recharge
	player.call("take_damage", 25)
	player.call("_start_reload", weapons[0])
	for i in range(150):
		await physics_frame
	print("vie : ", player.get("health"), "  munitions : ", weapons[0]["ammo"])

	# Survivant : il apparaît quand on s'approche de sa cachette ; on élimine ses attaquants, on l'engage
	var world: Node = main.get("world")
	print("monde -> survivants : ", (world.get("survivor_sites") as Array).size(), "  camps ennemis : ", (world.get("enemy_camps") as Array).size(), "  coffres : ", (world.get("chests") as Array).size(), "  lieux : ", (world.get("places") as Array).size(), "  chalets : ", world.get("cabin_count"))
	(player as Node3D).global_position = (world.get("survivor_sites") as Array)[0] + Vector3(8, 0.2, 8)
	main.set("clock", 0.0)
	for i in range(200):
		await physics_frame
	var ally: Node = get_nodes_in_group("allies")[0]
	print("survivant en sécurité au départ : ", ally.call("is_safe"))
	for a in (ally.get("attackers") as Array):
		if is_instance_valid(a):
			(a as Node).call("take_damage", 500)
	for i in range(10):
		await physics_frame
	ally.call("recruit")
	for i in range(200):
		await physics_frame
	print("survivant engagé : ", ally.get("recruited"), "  sauvés : ", main.get("saved"), "  trouvés : ", main.call("found_count"), "  lieux découverts : ", (main.get("discovered") as Array).size())
	# Coffre : on le fouille
	var before_taken := (main.get("taken") as Array).size()
	var picks: Array = main.get("pickups")
	for i in range(picks.size()):
		if String(picks[i]["mod"]) == "coffre":
			main.call("_take_pickup", i)
			break
	print("coffre fouillé : ", (main.get("taken") as Array).size() == before_taken + 1)
	# Caisses : ravitaillement après une blessure, munitions après avoir tiré
	print("heure du jeu : ", main.call("game_time"), "  caisses : ", (world.get("crates") as Array).size(), "  ennemis voulus le matin du jour 1 : ", main.call("_enemy_target"))
	player.set("health", 40.0)
	weapons[0]["ammo"] = 3
	for wanted in ["ravitaillement", "munitions"]:
		var list: Array = main.get("pickups")
		for i in range(list.size()):
			if String(list[i]["mod"]) == wanted:
				main.call("_take_pickup", i)
				break
	print("après les caisses -> vie : ", player.get("health"), "  munitions : ", weapons[0]["ammo"])
	# Jour 1 : le camp ennemi reste vide. Jour 2 : on s'approche, les soldats sortent, on les élimine
	main.set("day", 2)
	var camp_pos: Vector3 = (world.get("enemy_camps") as Array)[0]["pos"]
	(player as Node3D).global_position = camp_pos + Vector3(40, 1.0, 0)
	for i in range(130):
		await physics_frame
	var soldiers := 0
	for e in get_nodes_in_group("enemies"):
		if (e as Node).has_meta("camp") and int((e as Node).get_meta("camp")) == 0:
			soldiers += 1
			(e as Node).call("take_damage", 900)
	for i in range(20):
		await physics_frame
	print("camp ennemi -> soldats : ", soldiers, "  détruit : ", main.call("cleared_count"))
	main.set("day", 1)
	(player as Node3D).global_position = Vector3(0.4, 1.0, 44.0)
	for i in range(80):
		await physics_frame
	# Chargeurs : on vide celui en place, on recharge, l'ancien reste en stock ; chargeur vide trouvé
	var smg: Dictionary = weapons[0]
	player.call("_select", 0)
	smg["ammo"] = 0
	player.call("_start_reload", smg)
	for i in range(180):
		await physics_frame
	print("après rechargement -> en place : ", smg["ammo"], "  rechange : ", smg["mags"])
	player.call("apply_mod", "chargeur_vide")
	print("chargeur vide ramassé -> ", smg["mags"], "  remplis ce soir : ", player.call("fill_magazines"), " -> ", smg["mags"])
	# Peintures : la branche de sapin et une canne
	print("sapin : '", player.call("apply_mod", "sapin"), "'  peinture : ", smg["skin"], "  branches visibles : ", (smg["branches"] as Node3D).visible, "  encore : ", player.call("apply_mod", "sapin"))
	player.call("apply_mod", "peinture_3")
	print("peintures trouvées : ", player.get("unlocked_skins"), "  niveau : ", main.call("level"), "  xp : ", main.get("xp"))

	# Rôles : un bâtisseur, un garde, une femme réfugiée
	var AllyScript: GDScript = load("res://scripts/ally.gd")
	var roles := [["homme", "batisseur"], ["homme", "garde"], ["femme", "refugie"], ["enfant", "refugie"]]
	for pair in roles:
		var a: CharacterBody3D = AllyScript.new()
		a.set("player", player)
		a.set("kind", pair[0])
		a.position = Vector3(2, 1, 30)
		main.add_child(a)
		main.call("_connect_ally", a)
		a.call("choose", pair[1])
	for i in range(240):
		await physics_frame
	print("camp -> réfugiés : ", main.get("refugees"), "  bâtisseurs : ", main.get("builders"), "  gardes : ", main.get("guards"), "  équipe : ", main.get("team"), "  murs construits : ", main.get("fort_built"))

	# Le livre refusé le jour, accepté la nuit ; résumé, sauvegarde, jour suivant
	main.call("open_book")
	print("livre refusé de jour : ", not bool(main.get("resting")))
	main.set("day_length", 2.0)
	main.set("summary_time", 0.5)
	for i in range(150):
		await physics_frame
	print("nuit annoncée : ", main.get("night_announced"), "  ennemis la nuit : ", get_nodes_in_group("enemies").size())
	main.call("open_book")
	for i in range(20):
		await physics_frame
	print("bouclier actif : ", main.get("resting"), "  joueur figé : ", player.get("frozen"))
	for i in range(500):
		await physics_frame
	print("après la nuit -> jour : ", main.get("day"), "  repos fini : ", not bool(main.get("resting")), "  sauvegarde écrite : ", FileAccess.file_exists("user://sauvegarde_test.json"))
	print(FileAccess.get_file_as_string("user://sauvegarde_test.json").left(150))

	# On relance la partie : elle doit reprendre au jour 2 avec le camp et les armes
	main.queue_free()
	await physics_frame
	var again: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(again)
	current_scene = again
	for i in range(20):
		await physics_frame
	print("reprise -> déjà commencée : ", again.get("started"), "  position : ", (again.get("player") as Node3D).global_position)
	for i in range(20):
		await physics_frame
	var owned := 0
	for w in ((again.get("player") as Node).get("weapons") as Array):
		if bool(w["owned"]):
			owned += 1
	print("partie reprise -> jour : ", again.get("day"), "  réfugiés : ", again.get("refugees"), "  murs : ", again.get("fort_built"), "  armes retrouvées : ", owned, "  trouvés : ", again.call("found_count"), "  camps détruits : ", again.call("cleared_count"), "  niveau : ", again.call("level"), "  peintures : ", (again.get("player") as Node).get("unlocked_skins"), "  pièces mitraillette : ", ((again.get("player") as Node).get("weapons") as Array)[0]["mods"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://sauvegarde_test.json"))
	print("TEST TERMINE")
	quit()
