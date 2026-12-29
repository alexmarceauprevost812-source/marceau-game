extends Node
# Patrouilles de reconnaissance (demandées par Alex) : quelques soldats font leur tournée sur les routes.
# L'un d'eux porte la radio. S'ils nous repèrent, il appelle : on a quelques secondes pour l'abattre,
# sinon un camion de renforts arrive. Une patrouille qui traverse un village repris sans être arrêtée
# le signale : il sera attaqué la nuit (batir.gd). Le pigeon en parle le matin, et se trompe des fois.
# Loin du joueur, une patrouille n'est qu'un point qui avance ; ses soldats apparaissent quand on approche.

const Sons := preload("res://scripts/sons.gd")
const CENTER_ROADS: Array[int] = [0, 3, 4]   # elles passent par le centre du pays
const QUIET := 150.0             # jamais plus près du Camp 54
const APPEAR := 125.0
const VANISH := 165.0
const PACE := 1.5
const CALL_TIME := 12.0          # secondes pour abattre le soldat à la radio
const SIGHT := 38.0
const HEARING := 70.0            # un tir sans silencieux s'entend jusque-là
const PIGEON_RIGHT := 0.8
const REWARD := 25
const WALK := 0
const ALERT := 1
const CALLED := 2
const DEAD := 3

var game: Node
var world: Node3D
var enabled: bool = true
var patrols: Array[Dictionary] = []
var spotted: Array[int] = []     # villages repris qu'une patrouille a signalés aujourd'hui
var beaten: int = 0              # patrouilles éliminées aujourd'hui
var rumor: Dictionary = {}       # ce que dit le pigeon : {"pos", "name"}
var rumor_in: float = -1.0
var look_in: float = 0.0
var rng := RandomNumberGenerator.new()


func new_day() -> void:
	clear()
	spotted.clear()
	beaten = 0
	rumor = {}
	if not enabled:
		return
	rng.randomize()
	var day := int(game.get("day"))
	var roads: Array[int] = [0, 1, 2, 3, 4]
	var first: int = CENTER_ROADS[rng.randi() % CENTER_ROADS.size()]
	roads.erase(first)
	for n in range(clampi(1 + day / 2, 1, 4)):
		var road := first
		if n > 0:
			road = roads[rng.randi() % roads.size()]
			roads.erase(road)
		patrols.append(_make(road, rng.randf(), 1 if rng.randf() < 0.5 else -1, mini(3 + day / 4, 5)))
	rumor_in = 25.0
	_guess()


func _make(road: int, part: float, way: int, count: int) -> Dictionary:
	var limits := _limits(road)
	var one := {"road": road, "lo": limits.x, "hi": limits.y, "at": lerpf(limits.x, limits.y, part), "way": way,
		"count": count, "radio": true, "state": WALK, "men": [], "seen": false, "call": 0.0, "late": 0.0, "tag": null}
	# Jamais juste à côté du joueur au lever du jour
	var player := game.get("player") as Node3D
	if is_instance_valid(player):
		for k in range(20):
			if point(road, float(one["at"])).distance_to(player.global_position) > 200.0:
				break
			one["at"] = rng.randf_range(limits.x, limits.y)
	return one


func _guess() -> void:
	# Le pigeon a deux côtés : des fois il a raison, des fois il se trompe
	if patrols.is_empty():
		return
	var pos := position_of(patrols[0])
	if rng.randf() > PIGEON_RIGHT:
		pos = (world.get("VILLAGES") as Array)[rng.randi() % (world.get("VILLAGES") as Array).size()]["center"]
	var best := 1.0e9
	var title := ""
	for v in (world.get("VILLAGES") as Array):
		var d := (v["center"] as Vector3).distance_to(pos)
		if d < best:
			best = d
			title = String(v["name"])
	rumor = {"pos": pos, "name": title}


func clear() -> void:
	for p in patrols:
		_dismiss(p)
	patrols.clear()


# ---------------------------------------------------------------- la route

func length(road: int) -> float:
	var pts: Array = (world.get("ROADS") as Array)[road]
	var sum := 0.0
	for i in range(pts.size() - 1):
		sum += (pts[i] as Vector3).distance_to(pts[i + 1])
	return sum


func point(road: int, at: float) -> Vector3:
	var pts: Array = (world.get("ROADS") as Array)[road]
	for i in range(pts.size() - 1):
		var part := (pts[i] as Vector3).distance_to(pts[i + 1])
		if at <= part:
			return (pts[i] as Vector3).lerp(pts[i + 1], clampf(at / part, 0.0, 1.0))
		at -= part
	return pts[pts.size() - 1]


func _limits(road: int) -> Vector2:
	# Le bout de route permis : loin du Camp 54
	var camp: Vector3 = game.get("CAMP_POS")
	var lo := 0.0
	var hi := length(road)
	while lo < hi and point(road, lo).distance_to(camp) < QUIET:
		lo += 5.0
	while hi > lo and point(road, hi).distance_to(camp) < QUIET:
		hi -= 5.0
	return Vector2(lo, hi)


func position_of(p: Dictionary) -> Vector3:
	return point(int(p["road"]), float(p["at"]))


# ---------------------------------------------------------------- la tournée

func _physics_process(delta: float) -> void:
	if not enabled or not bool(game.get("started")) or bool(game.get("resting")):
		return
	var player := game.get("player") as Node3D
	if not is_instance_valid(player):
		return
	if rumor_in > 0.0:
		rumor_in -= delta
		if rumor_in <= 0.0 and not rumor.is_empty():
			if int((game.get("taches") as Node).call("count", "pigeon")) > 0:
				_say("Le pigeon : des soldats en patrouille passeraient près de %s.\nC'est marqué sur ta carte (M). Il se trompe des fois." % rumor["name"])
			else:
				rumor = {}      # pas de pigeon, pas de nouvelles
	look_in -= delta
	var look := look_in <= 0.0
	if look:
		look_in = 0.25
	for p in patrols:
		if int(p["state"]) == DEAD:
			continue
		_advance(p, delta)
		_lead(p)
		if int(p["state"]) == ALERT:
			_radio(p, delta)
		if look:
			_watch(p, player)


func _advance(p: Dictionary, delta: float) -> void:
	if int(p["state"]) != WALK:
		return
	var men := _men(p)
	if not men.is_empty():
		# Le point attend ses soldats ; s'ils sont vraiment coincés, il repart quand même
		var here := position_of(p)
		var gap := 0.0
		for m in men:
			gap += Vector2(m.global_position.x - here.x, m.global_position.z - here.z).length() / men.size()
		if gap > 6.0 and float(p["late"]) < 15.0:
			p["late"] = float(p["late"]) + delta
			return
		if gap <= 6.0:
			p["late"] = 0.0
	p["at"] = float(p["at"]) + PACE * int(p["way"]) * delta
	if float(p["at"]) >= float(p["hi"]) or float(p["at"]) <= float(p["lo"]):
		p["at"] = clampf(float(p["at"]), float(p["lo"]), float(p["hi"]))
		p["way"] = 1 if float(p["at"]) <= float(p["lo"]) else -1


func _lead(p: Dictionary) -> void:
	# Deux par deux, de chaque côté de la route
	var men := _men(p)
	if men.is_empty() or int(p["state"]) != WALK:
		return
	for k in range(men.size()):
		men[k].set("patrol_goal", _rank(p, k))


func _rank(p: Dictionary, k: int) -> Vector3:
	var road := int(p["road"])
	var at := clampf(float(p["at"]) - int(p["way"]) * (k / 2) * 3.0, 0.0, length(road))
	var ahead := (point(road, at + 1.0) - point(road, at - 1.0)).normalized()
	return point(road, at) + Vector3(-ahead.z, 0, ahead.x) * (1.3 if k % 2 == 0 else -1.3)


func _men(p: Dictionary) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for m in (p["men"] as Array):
		if is_instance_valid(m) and int((m as Node).get("health")) > 0:
			out.append(m as Node3D)
	return out


func _radioman(p: Dictionary) -> Node3D:
	for m in _men(p):
		if m.has_meta("radio"):
			return m
	return null


func _watch(p: Dictionary, player: Node3D) -> void:
	var here := position_of(p)
	var men := _men(p)
	if men.is_empty():
		if here.distance_to(player.global_position) < APPEAR and float(game.get("clock")) < float(game.get("day_length")) * float(game.get("AUTO_CAMP")):
			_appear(p)
		_pass_village(p, here)
		return
	var close := 1.0e9
	for m in men:
		close = minf(close, m.global_position.distance_to(player.global_position))
	if close > VANISH:
		# Le joueur est reparti : la patrouille reprend sa tournée
		_dismiss(p)
		p["state"] = WALK
		return
	_pass_village(p, here)
	if int(p["state"]) != WALK:
		return
	if not bool(p["seen"]) and close < 85.0 and not bool(game.get("sheltered")):
		p["seen"] = true
		_say("Patrouille en vue : %d soldats.%s" % [men.size(), "\nAbats d'abord celui qui porte la radio, sinon il appellera du renfort." if bool(p["radio"]) else ""])
	for m in men:
		if not bool(m.get("patrol")) or _notices(m, player):
			_alert(p)
			return


func _notices(m: Node3D, player: Node3D) -> bool:
	if bool(game.get("sheltered")):
		return false
	var to := player.global_position - m.global_position
	var far := to.length()
	var weapon: Dictionary = (player.get("weapons") as Array)[int(player.get("current"))]
	if far < HEARING and float(player.get("since_shot")) < 0.4 and not bool(weapon.get("silenced", false)):
		return true
	if far > SIGHT:
		return false
	# Il voit devant lui ; de dos, il faut être tout près
	if far > 9.0 and (-m.global_basis.z).dot(to / far) < 0.3:
		return false
	return bool(m.call("_sees", player))


func _pass_village(p: Dictionary, here: Vector3) -> void:
	# Elle traverse un village repris : elle l'a vu, et le dira ce soir
	if int(p["state"]) != WALK or not bool(p["radio"]):
		return
	var i := int(world.call("village_index_at", here, 0.0))
	if i >= 0 and int((game.get("village_state") as Array)[i]) == 2 and not spotted.has(i):
		spotted.append(i)


# ---------------------------------------------------------------- les soldats

func _appear(p: Dictionary) -> void:
	p["men"] = []
	p["state"] = WALK
	p["late"] = 0.0
	for k in range(int(p["count"])):
		var radio := k == 0 and bool(p["radio"])
		var spot := _rank(p, k)
		var m: CharacterBody3D = game.call("_make_enemy", game.call("_free_spot", spot, 0.0, 0.4), true, game.get("player"), radio)
		m.set("patrol", true)
		m.set("patrol_goal", spot)
		var ahead := point(int(p["road"]), float(p["at"]) + int(p["way"])) - point(int(p["road"]), float(p["at"]) - int(p["way"]))
		m.rotation.y = atan2(-ahead.x, -ahead.z)      # ils regardent où ils vont
		m.set_meta("camp", -4)
		if radio:
			m.set_meta("radio", true)
			m.set("health", 100)
		m.connect("died", _on_man_down.bind(p, m))
		(p["men"] as Array).append(m)


func _dismiss(p: Dictionary) -> void:
	for m in _men(p):
		m.remove_from_group("enemies")
		m.queue_free()
	p["men"] = []
	_untag(p)


func _on_man_down(p: Dictionary, m: Node) -> void:
	game.call("_add_score")
	p["count"] = int(p["count"]) - 1
	if m.has_meta("radio"):
		p["radio"] = false
		_untag(p)
		if int(p["state"]) == ALERT:
			_say("Radio détruite : ils ne peuvent plus appeler !")
	if int(p["count"]) > 0:
		return
	var quiet := int(p["state"]) != CALLED
	p["state"] = DEAD
	if not bool(game.get("by_player")):
		return
	beaten += 1
	game.set("ferraille", int(game.get("ferraille")) + REWARD)
	game.call("_add_xp", 60)
	game.call("_refresh_campaign")
	_say("Patrouille éliminée%s   +%d ferraille" % [" avant l'appel !" if quiet else ".", REWARD])


func _alert(p: Dictionary) -> void:
	p["state"] = ALERT
	p["call"] = CALL_TIME
	for m in _men(p):
		m.set("patrol", false)
	var man := _radioman(p)
	if man == null:
		return
	man.set("calling", true)
	var tag := Label3D.new()
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.fixed_size = true
	tag.pixel_size = 0.0011
	tag.font_size = 40
	tag.outline_size = 12
	tag.modulate = Color(1.0, 0.35, 0.25)
	tag.position.y = 1.5
	man.add_child(tag)
	p["tag"] = tag
	_say("Ils t'ont repéré ! Abats le soldat à la radio avant qu'il finisse son appel.")


func _radio(p: Dictionary, delta: float) -> void:
	var man := _radioman(p)
	if man == null or not bool(man.get("calling")):
		return
	p["call"] = float(p["call"]) - delta
	if is_instance_valid(p["tag"]):
		(p["tag"] as Label3D).text = "RADIO  %d" % ceili(float(p["call"]))
	if float(p["call"]) > 0.0:
		return
	man.set("calling", false)
	_untag(p)
	p["state"] = CALLED
	_send_truck(p)


func _untag(p: Dictionary) -> void:
	if is_instance_valid(p["tag"]):
		(p["tag"] as Node).queue_free()
	p["tag"] = null


func _send_truck(p: Dictionary) -> void:
	# Le camion arrive par la route, du côté le plus loin du joueur
	var player := game.get("player") as Node3D
	var road := int(p["road"])
	var size := length(road)
	var side := 1.0
	var a := point(road, minf(float(p["at"]) + 110.0, size))
	var b := point(road, maxf(float(p["at"]) - 110.0, 0.0))
	if b.distance_to(player.global_position) > a.distance_to(player.global_position):
		side = -1.0
	var from := clampf(float(p["at"]) + side * 110.0, 0.0, size)
	var stop := clampf(float(p["at"]) + side * 30.0, 0.0, size)
	var truck: Node3D = world.call("make_truck", point(road, from), 0.0)
	var place := func(at: float) -> void:
		var ahead := point(road, at - side) - point(road, at + side)
		truck.position = point(road, at)
		truck.rotation.y = atan2(-ahead.x, -ahead.z)
	place.call(from)
	var motor := AudioStreamPlayer3D.new()
	motor.stream = Sons.stream("camion_moteur_boucle")
	motor.unit_size = 12.0
	truck.add_child(motor)
	motor.play()
	var day := int(game.get("day"))
	var drive := truck.create_tween()
	drive.tween_method(place, from, stop, 8.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	drive.tween_callback(func() -> void:
		motor.stop()
		game.call("_unload_truck", truck, 2 if day < 3 else mini(2 + day / 2, 6)))
	drive.tween_interval(200.0)
	drive.tween_callback(truck.queue_free)
	truck.add_to_group("vehicles_patrouille")
	_say("L'appel est passé ! Un camion de renforts arrive par la route.")


func _say(text: String) -> void:
	(game.get("hud") as Node).call("show_message", text)


# ---------------------------------------------------------------- carte et sauvegarde

func marks() -> Array[Dictionary]:
	# Pour la carte M : ce que le pigeon a dit, et les patrouilles qu'on a vues de nos yeux
	var out: Array[Dictionary] = []
	if not rumor.is_empty() and rumor_in <= 0.0:
		out.append({"pos": rumor["pos"], "sure": false})
	for p in patrols:
		if bool(p["seen"]) and int(p["state"]) != DEAD and not _men(p).is_empty():
			out.append({"pos": _men(p)[0].global_position, "sure": true})
	return out


func state() -> Dictionary:
	var list: Array = []
	for p in patrols:
		if int(p["state"]) != DEAD:
			list.append([p["road"], p["at"], p["way"], p["count"], p["radio"]])
	var said: Array = [] if rumor.is_empty() else [(rumor["pos"] as Vector3).x, (rumor["pos"] as Vector3).z, rumor["name"]]
	return {"list": list, "spotted": spotted, "beaten": beaten, "rumor": said, "rumor_in": rumor_in}


func restore(data: Dictionary) -> void:
	clear()
	for one in (data.get("list", []) as Array):
		var road := int(one[0])
		var p := _make(road, 0.5, int(one[2]), int(one[3]))
		p["at"] = float(one[1])
		p["radio"] = bool(one[4])
		patrols.append(p)
	spotted.clear()
	for i in (data.get("spotted", []) as Array):
		spotted.append(int(i))
	beaten = int(data.get("beaten", 0))
	var said: Array = data.get("rumor", [])
	rumor = {} if said.is_empty() else {"pos": Vector3(float(said[0]), 0, float(said[1])), "name": String(said[2])}
	rumor_in = float(data.get("rumor_in", -1.0))
