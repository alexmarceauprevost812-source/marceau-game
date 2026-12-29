extends Node
# Les gens sauvés et leur tâche (demandé par Alex). Le jour, E donne la première tâche ;
# le soir, on change tout dans le journal. Les chiffres sont proposés par Claude.

const JOBS := {
	"refugie": ["À l'abri", "Reste au Camp 54"],
	"equipe": ["Mon équipe", "Se bat à côté de toi"],
	"batisseur": ["Bâtir", "Répare les maisons (6 planches par nuit)"],
	"garde": ["Garder", "Défend le camp et les villages"],
	"bucheron": ["Bûcher", "3 planches par jour"],
	"mineur": ["Piocher", "2 de fer par jour"],
	"fermier": ["La ferme", "4 de ferraille par jour, s'il y a une ferme"],
	"tireur": ["Tireur d'élite", "Monte dans une tour"],
	"pigeon": ["Pigeon", "T'avertit quand des soldats approchent"],
	"camion": ["Camion", "Livre aux villages : 6 de ferraille par jour"],
}
const NAMES := {
	"homme": ["Réjean", "Marcel", "Fernand", "Yvon", "Gaétan", "Normand", "Ghislain", "Clermont", "Donat", "Léopold", "Rosaire", "Aurèle", "Jacquelin", "Lucien", "Philémon", "Télesphore", "Ovila", "Roméo", "Gédéon", "Armand"],
	"femme": ["Ginette", "Huguette", "Solange", "Thérèse", "Colombe", "Lorraine", "Denise", "Jocelyne", "Murielle", "Rita", "Florence", "Pierrette", "Aline", "Noëlla", "Fernande", "Rollande", "Blanche", "Estelle", "Monique", "Carmen"],
	"enfant": ["Loïc", "Maïka", "Zachary", "Océane", "Félix", "Rosalie", "Émile", "Juliette", "Jacob", "Flavie", "Nathan", "Coralie"],
}
const HOUSE_WORK := 6        # planches posées par bâtisseur et par nuit
const WARN_NEAR := 25.0
const WARN_FAR := 90.0

var game: Node
var people: Array[Dictionary] = []      # {"id", "name", "kind", "job"}
var next_id: int = 1
var site_work: int = 0                  # planches déjà posées sur la prochaine maison
var lines: Array[String] = []           # ce que les gens ont fait, pour le journal
var watch: float = 5.0


func add(kind: String, job: String) -> int:
	var id := next_id
	next_id += 1
	var pool: Array = NAMES[kind]
	var title := String(pool[id % pool.size()])
	for name_try in pool:
		if not people.any(func(p: Dictionary) -> bool: return String(p["name"]) == String(title)):
			break
		title = String(name_try)
	people.append({"id": id, "name": title, "kind": kind, "job": job})
	return id


func find(id: int) -> Dictionary:
	for p in people:
		if int(p["id"]) == id:
			return p
	return {}


func remove(id: int) -> void:
	people = people.filter(func(p: Dictionary) -> bool: return int(p["id"]) != id)


func count(job: String) -> int:
	return people.filter(func(p: Dictionary) -> bool: return String(p["job"]) == job).size()


func working() -> int:
	# Tous ceux qui ont une tâche au camp ou au village (ni à l'abri, ni garde, ni équipe)
	return people.size() - count("refugie") - count("garde") - count("equipe")


func turn_job(id: int, by: int) -> bool:
	# Tâche d'après ou d'avant. Un enfant reste toujours à l'abri.
	var p := find(id)
	if p.is_empty() or String(p["kind"]) == "enfant":
		return false
	var all: Array = JOBS.keys()
	p["job"] = all[posmod(all.find(p["job"]) + by, all.size())]
	return true


func more(job: String) -> bool:
	# Une personne à l'abri prend cette tâche
	for p in people:
		if String(p["job"]) == "refugie" and String(p["kind"]) != "enfant":
			p["job"] = job
			return true
	return false


func less(job: String) -> bool:
	for k in range(people.size() - 1, -1, -1):
		if String(people[k]["job"]) == job:
			people[k]["job"] = "refugie"
			return true
	return false


func at_camp() -> Array[Dictionary]:
	# Ceux qu'on voit se promener au Camp 54 (pas de modèle d'enfant encore)
	var walking: Array[int] = []
	for a in get_tree().get_nodes_in_group("allies"):
		walking.append(int(a.get_meta("person", -1)))
	return people.filter(func(p: Dictionary) -> bool:
		return String(p["kind"]) != "enfant" and not String(p["job"]) in ["equipe", "garde", "tireur"] and not walking.has(int(p["id"])))


func guards_for(village: int) -> int:
	# Les gardes se partagent entre les villages repris
	var state: Array = game.get("village_state")
	var free: Array = []
	for i in range(state.size()):
		if int(state[i]) == 2:
			free.append(i)
	var rank := free.find(village)
	if rank < 0:
		return 0
	return count("garde") / free.size() + (1 if rank < count("garde") % free.size() else 0)


func work_day() -> void:
	# Le soir : ce que chacun a rapporté
	lines.clear()
	var work: Node = game.get("travail")
	var town: Node = game.get("batir")
	var planks := count("bucheron") * 3
	var iron := count("mineur") * 2
	work.set("bois", int(work.get("bois")) + planks)
	work.set("fer", int(work.get("fer")) + iron)
	var money := mini(count("fermier"), (town.get("farm_built") as Array).size() + int(town.get("cows"))) * 4
	money += mini(count("camion"), int(game.call("freed_count"))) * 6
	game.set("ferraille", int(game.get("ferraille")) + money)
	var got: Array[String] = []
	for g in [[planks, "%d planches"], [iron, "%d fer"], [money, "%d ferraille"]]:
		if int(g[0]) > 0:
			got.append(String(g[1]) % int(g[0]))
	if not got.is_empty():
		lines.append("Gens : " + ", ".join(PackedStringArray(got)))
	# Les bâtisseurs prennent les planches du stock et réparent la prochaine maison
	var house := int(town.call("next_house"))
	if house >= 0 and count("batisseur") > 0:
		var used := mini(count("batisseur") * HOUSE_WORK, int(work.get("bois")))
		work.set("bois", int(work.get("bois")) - used)
		site_work += used
		var done := 0
		while house >= 0 and site_work >= int(town.get("HOUSE_COST")):
			site_work -= int(town.get("HOUSE_COST"))
			town.call("finish_house", house)
			done += 1
			house = int(town.call("next_house"))
		if done > 0:
			lines.append("Les bâtisseurs ont réparé %s" % ("une maison" if done == 1 else "%d maisons" % done))
		elif used > 0:
			lines.append("Maison en chantier : %d planches sur %d" % [site_work, int(town.get("HOUSE_COST"))])
		else:
			lines.append("Les bâtisseurs manquent de planches")
	work.call("_refresh")


func _process(delta: float) -> void:
	# Le pigeon : il avertit quand des soldats approchent
	var birds := count("pigeon")
	if birds == 0 or not bool(game.get("started")) or bool(game.get("resting")):
		return
	watch -= delta
	if watch > 0.0:
		return
	watch = 2.0
	var me: Vector3 = (game.get("player") as Node3D).global_position
	var close: Node3D = null
	var limit := WARN_FAR
	for e in get_tree().get_nodes_in_group("enemies"):
		var d := me.distance_to((e as Node3D).global_position)
		if bool(e.get("ranged")) and not e.has_meta("signaled") and d > WARN_NEAR and d < limit:
			close = e as Node3D
			limit = d
	if close == null:
		return
	# Tout le groupe est signalé d'un coup
	for e in get_tree().get_nodes_in_group("enemies"):
		if (e as Node3D).global_position.distance_to(close.global_position) < 30.0:
			e.set_meta("signaled", true)
	watch = maxf(8.0, 40.0 / birds)
	var way := close.global_position - me
	var side := posmod(roundi(atan2(way.x, -way.z) / (PI * 0.25)), 8)
	(game.get("hud") as Node).call("show_message", "Le pigeon : des soldats %s, à %d m !" % [["au nord", "au nord-est", "à l'est", "au sud-est", "au sud", "au sud-ouest", "à l'ouest", "au nord-ouest"][side], int(limit / 10.0) * 10])


func state() -> Dictionary:
	return {"gens": people, "suivant": next_id, "chantier": site_work}


func restore(loaded: Dictionary) -> void:
	if loaded.has("gens"):
		var data: Dictionary = loaded["gens"]
		for p in data["gens"]:
			people.append({"id": int(p["id"]), "name": String(p["name"]), "kind": String(p["kind"]), "job": String(p["job"])})
		next_id = int(data["suivant"])
		site_work = int(data["chantier"])
		return
	# Vieille sauvegarde : on avait seulement des nombres
	for old in [["refugees", "femme", "refugie"], ["builders", "homme", "batisseur"], ["guards", "homme", "garde"], ["team", "homme", "equipe"]]:
		for i in range(int(loaded.get(old[0], 0))):
			add(old[1], old[2])
