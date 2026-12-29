extends Node3D
const Decor := preload("res://scripts/decor.gd")
const Chalet := preload("res://scripts/chalet.gd")
const Hopital := preload("res://scripts/hopital.gd")
# Le monde ouvert de 2027 : huit petits villages du Québec, des routes qui font des boucles,
# une rivière et ses ponts, et une grande forêt de sapins remplie de choses à découvrir :
# chalets de chasse, coffres, camps ennemis, lacs et repères visibles de loin.
# On choisit sa direction librement. Le monde est toujours le même (hasard à graine fixe),
# pour que les sauvegardes restent justes. Le nord est vers -Z.

const MIN_X := -560.0
const MAX_X := 560.0
const MIN_Z := -1100.0
const MAX_Z := 62.0

# Les routes : une au centre (sud-nord), une boucle à l'ouest, une boucle à l'est, deux traverses
const ROADS: Array = [
	[Vector3(0, 0, 33), Vector3(0, 0, -130), Vector3(25, 0, -250), Vector3(40, 0, -380),
		Vector3(40, 0, -560), Vector3(0, 0, -680), Vector3(-30, 0, -810), Vector3(-30, 0, -910),
		Vector3(50, 0, -960), Vector3(50, 0, -1075)],
	[Vector3(-48, 0, -80), Vector3(-200, 0, -120), Vector3(-380, 0, -200), Vector3(-380, 0, -300),
		Vector3(-400, 0, -500), Vector3(-400, 0, -730), Vector3(-400, 0, -830), Vector3(-250, 0, -880), Vector3(-78, 0, -860)],
	[Vector3(48, 0, -80), Vector3(220, 0, -140), Vector3(400, 0, -250), Vector3(400, 0, -350),
		Vector3(410, 0, -480), Vector3(410, 0, -580), Vector3(380, 0, -770), Vector3(380, 0, -870), Vector3(240, 0, -960), Vector3(98, 0, -1010)],
	[Vector3(-8, 0, -430), Vector3(-200, 0, -470), Vector3(-400, 0, -500)],
	[Vector3(88, 0, -430), Vector3(250, 0, -470), Vector3(410, 0, -480)],
]
const BRIDGES: Array[float] = [40.0, -400.0, 410.0]
const VILLAGES: Array[Dictionary] = [
	{"name": "Sainte-Aurore", "center": Vector3(0, 0, -80)},
	{"name": "Pont-des-Sapins", "center": Vector3(40, 0, -430)},
	{"name": "Val-Lunaire", "center": Vector3(-30, 0, -860)},
	{"name": "Saint-Éloi-du-Nord", "center": Vector3(50, 0, -1010)},
	{"name": "Baie-des-Brumes", "center": Vector3(-380, 0, -250)},
	{"name": "Mont-Corbeau", "center": Vector3(-400, 0, -780)},
	{"name": "Anse-Dorée", "center": Vector3(400, 0, -300)},
	{"name": "Fort-Boréal", "center": Vector3(380, 0, -820)},
]
const CABINS: Array[Dictionary] = [
	{"pos": Vector3(-70, 0, -200), "yaw": 1.2},
	{"pos": Vector3(85, 0, -265), "yaw": -1.4},
	{"pos": Vector3(-45, 0, -335), "yaw": 0.9},
	{"pos": Vector3(110, 0, -615), "yaw": -1.6},
	{"pos": Vector3(-70, 0, -690), "yaw": 1.5},
	{"pos": Vector3(65, 0, -765), "yaw": -1.2},
]
const RIVER_Z := -530.0
const HIDDEN_CABIN := Vector3(-470, 0, -1055)   # le chalet caché, au pied des montagnes du nord-ouest
const HAMLET := Vector3(-485, 0, -640)          # le hameau de maisons-buttes
# Ajoutés après coup : la forêt les évite sans que le reste du monde change (sauvegardes)
const FARM := Vector3(-44, 0, 40)                # la ferme du Camp 54 (scripts/batir.gd)
# Grosses roches à fer : trois près du Camp 54, puis deux par village (ajoutées dans build)
const CAMP_ROCKS: Array[Vector3] = [Vector3(-36, 0, 4), Vector3(30, 0, -12), Vector3(-30, 0, -20)]
const LATE_CLEAR: Array = [[Vector3(-470, 0, -1058.2), 13.0], [Vector3(-485, 0, -640), 42.0], [FARM, 20.0],
	[Vector3(-36, 0, 4), 5.0], [Vector3(30, 0, -12), 5.0], [Vector3(-30, 0, -20), 5.0]]

var rng := RandomNumberGenerator.new()
var cache: Dictionary = {}

# Endroits utiles au jeu, remplis pendant la construction
var survivor_sites: Array[Vector3] = []   # où attend chaque survivant du pays (nombre fixe)
var enemy_camps: Array[Dictionary] = []   # {"pos", "flag"} : camps des soldats qui volent le pays
var alarms: Array[Dictionary] = []        # un par village : {"pos", "lamp", "way" : devant la porte, puis au téléphone}
var phone_way: Array[Vector3] = []        # chemin vers le téléphone de la dernière maison construite
var crates: Array[Dictionary] = []        # {"pos", "kind", "model"} : caisses de ravitaillement ou de munitions
var chests: Array[Dictionary] = []        # {"pos", "model"} : coffres à ouvrir
var places: Array[Dictionary] = []        # {"name", "type", "pos"} : tous les lieux à découvrir
var clearings: Array = []                 # [centre, rayon] : là où la forêt ne pousse pas
var trails: Array = []                    # [a, b] : sentiers gardés dégagés
var trees: Array[Dictionary] = []         # {"pos", "size", "yaw", "sort", "mm", "index", "shape"} : sapins qu'on peut abattre
var rock_spots: Array[Vector3] = []       # grosses roches à fer (scripts/travail.gd)
var houses: Array[Dictionary] = []        # {"village", "pos", "door", "windows", "boards"} : maisons à réparer (scripts/batir.gd)
var hidden_cabin: Node3D                  # chalet caché (scripts/chalet.gd)
var cabin_count: int = 0
var landmark_count: int = 0
var lake_count: int = 0
var item_spots: Array[Vector3] = []       # objets dans les villages
var cabin_benches: Array[Vector3] = []    # établis des chalets (outils pour les armes)
var cabin_yards: Array[Vector3] = []      # dehors, près des cordes de bois
var weapon_spots: Array[Vector3] = []     # carabine (chalet), fusil d'assaut, fusil à impulsion
var village_flags: Array[MeshInstance3D] = []   # un par village : rouge = ennemi, bleu = repris
var shop_spots: Array[Vector3] = []       # un par village : devant le comptoir du magasin
var hospital_beds: Array[Node3D] = []    # lits où le joueur peut se coucher (hôpital du Camp 54)
var rifle_mesh: ArrayMesh                 # carabine du mur des armureries (fabriquée une seule fois)
var scope_mesh: ArrayMesh
var long_spots: Array[Vector3] = []       # fusil à pompe (caserne de Val-Lunaire), fusil de précision (caserne de Mont-Corbeau)
var handgun_spots: Array[Vector3] = []    # pistolet (poste de contrôle), revolver (magasin général)


func build() -> void:
	rng.seed = 54
	places.append({"name": "Camp 54", "type": "camp54", "pos": Vector3(0, 0, 40)})
	_ground()
	_roads()
	_river()
	for i in range(VILLAGES.size()):
		_village(i)
	for i in range(CABINS.size()):
		_build_cabin(CABINS[i]["pos"], float(CABINS[i]["yaw"]))
	_fields()
	_scatter()
	_road_crates()
	_forest()
	_poles()
	_mountains()
	_early_survivors()
	_undergrowth()
	Hopital.new().build(self)
	_hidden_cabin()
	_hamlet()
	rock_spots.append_array(CAMP_ROCKS)
	for v in VILLAGES:
		for at in [Vector3(-54, 0, -36), Vector3(54, 0, 40)]:
			rock_spots.append((v["center"] as Vector3) + (at as Vector3))


# ---------------------------------------------------------------- briques de construction

func plain(m: StandardMaterial3D) -> StandardMaterial3D:
	# Ce matériau garde sa couleur unie : le décor (decor.gd) n'y met pas de texture
	m.set_meta("uni", true)
	return m


func mat(color: Color, rough: float = 0.9, metal: float = 0.0, emit: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f|%.2f|%.2f" % [color.to_html(), rough, metal, emit]
	if cache.has(key):
		return cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	cache[key] = m
	return m


func group(pos: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	return n


func box(parent: Node3D, pos: Vector3, size: Vector3, m: Material, solid: bool = true, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = m
	mi.mesh = bm
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		mi.add_child(body)
	return mi


func cyl(parent: Node3D, pos: Vector3, radius: float, height: float, m: Material, solid: bool = true, top: float = -1.0, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = radius
	cm.top_radius = radius if top < 0.0 else top
	cm.height = height
	cm.radial_segments = 14
	cm.material = m
	mi.mesh = cm
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		cs.shape = shape
		body.add_child(cs)
		mi.add_child(body)
	return mi


func roof(parent: Node3D, pos: Vector3, size: Vector3, m: Material, along_x: bool) -> void:
	# Toit à deux pentes. along_x : le faîte suit l'axe X.
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(size.z, size.y, size.x) if along_x else size
	pm.material = m
	mi.mesh = pm
	mi.position = pos
	if along_x:
		mi.rotation.y = PI * 0.5
	parent.add_child(mi)


func sign_text(parent: Node3D, pos: Vector3, text: String, size: int = 90, color: Color = Color.WHITE, yaw: float = 0.0) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.005
	l.outline_size = 14
	l.modulate = color
	l.position = pos
	l.rotation.y = yaw
	parent.add_child(l)


func to_world(g: Node3D, local: Vector3) -> Vector3:
	return g.position + local.rotated(Vector3.UP, g.rotation.y)


func road_distance(p: Vector3) -> float:
	var best := 1.0e9
	for road in ROADS:
		var pts: Array = road
		for i in range(pts.size() - 1):
			best = minf(best, _segment_distance(p, pts[i], pts[i + 1]))
	return best


func nearest_road_point(p: Vector3) -> Vector3:
	var nearest := Vector3.ZERO
	var best := 1.0e9
	for road in ROADS:
		var pts: Array = road
		for i in range(pts.size() - 1):
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var ab := b - a
			var q := a + ab * clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			if q.distance_to(p) < best:
				best = q.distance_to(p)
				nearest = q
	return nearest


func _segment_distance(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	var q := a + ab * t
	return Vector2(p.x - q.x, p.z - q.z).length()


func village_at(p: Vector3) -> String:
	# Nom du village où se trouve ce point ("" si on est ailleurs)
	for v in VILLAGES:
		var c: Vector3 = v["center"]
		if absf(p.x - c.x) < 60.0 and absf(p.z - c.z) < 62.0:
			return String(v["name"])
	return ""


func village_index_at(p: Vector3, margin: float) -> int:
	for i in range(VILLAGES.size()):
		var c: Vector3 = VILLAGES[i]["center"]
		if absf(p.x - c.x) < 60.0 + margin and absf(p.z - c.z) < 62.0 + margin:
			return i
	return -1


func village_freed(index: int) -> void:
	# Village repris : drapeau bleu, et un magasin s'installe au coin de la rue
	var bm := BoxMesh.new()
	bm.size = Vector3(2.4, 1.4, 0.04)
	bm.material = mat(Color(0.15, 0.35, 0.9), 0.7, 0.0, 1.2)
	village_flags[index].mesh = bm
	_shop_stand(VILLAGES[index]["center"] + Vector3(10.0, 0, -5.6))
	Decor.maquiller(self)   # l'armurerie vient d'être construite : on l'habille aussi


func _shop_stand(pos: Vector3) -> void:
	# L'armurerie de la base, d'après la photo d'Alex : mur de planches de pin, deux rangées
	# d'armes debout, un mur de côté, étiquettes de prix, poutres au plafond.
	var g := group(pos, 0.0)
	var pine := [mat(Color(0.62, 0.43, 0.25), 0.8), mat(Color(0.57, 0.39, 0.22), 0.8), mat(Color(0.66, 0.47, 0.28), 0.8)]
	var groove := mat(Color(0.2, 0.13, 0.07), 0.95)
	var beam := mat(Color(0.48, 0.31, 0.17), 0.85)
	for wood in [pine[0], pine[1], pine[2], beam]:
		if (wood as StandardMaterial3D).albedo_texture == null:
			Decor.habiller(wood, "bois_planches")
	var back := -1.9
	# Les murs : fond sombre et planches espacées, comme un vrai présentoir à rainures
	box(g, Vector3(0, 1.45, back - 0.06), Vector3(5.0, 2.9, 0.06), groove)
	box(g, Vector3(2.5, 1.45, -0.75), Vector3(0.06, 2.9, 2.36), groove)
	for k in range(14):
		var y := 0.105 + k * 0.207
		box(g, Vector3(0, y, back), Vector3(5.0, 0.185, 0.05), pine[k % 3], false)
		box(g, Vector3(2.45, y, -0.75), Vector3(0.05, 0.185, 2.3), pine[(k + 1) % 3], false)
	box(g, Vector3(0, 0.015, -0.6), Vector3(5.0, 0.03, 2.7), mat(Color(0.55, 0.55, 0.53), 0.9), false)
	# Poteaux, poutres et toit
	box(g, Vector3(-2.45, 1.45, 0.8), Vector3(0.12, 2.9, 0.12), beam)
	box(g, Vector3(2.45, 1.45, 0.8), Vector3(0.12, 2.9, 0.12), beam)
	for k in range(6):
		box(g, Vector3(-2.3 + k * 0.92, 2.85, -0.5), Vector3(0.09, 0.14, 2.9), beam, false)
	box(g, Vector3(0, 2.905, -0.5), Vector3(5.3, 0.03, 3.1), pine[1], false)
	box(g, Vector3(0, 2.96, -0.5), Vector3(5.4, 0.08, 3.2), mat(Color(0.15, 0.35, 0.75), 0.85))
	box(g, Vector3(0, 2.78, 1.02), Vector3(3.4, 0.42, 0.06), beam, false)
	sign_text(g, Vector3(0, 2.78, 1.06), "ARMURERIE DE LA BASE", 44, Color(1.0, 0.9, 0.5))
	# Le comptoir
	box(g, Vector3(-0.3, 0.5, 0.5), Vector3(4.2, 1.0, 0.6), beam)
	box(g, Vector3(-0.3, 1.03, 0.5), Vector3(4.4, 0.06, 0.75), pine[2], false)
	# Deux rangées au fond, deux sur le côté
	var spots: Array[Transform3D] = []
	for row in [0.3, 1.56]:
		var base_y: float = row
		for k in range(2, 15):   # les deux premières places sont derrière la vitrine
			spots.append(Transform3D(Basis.IDENTITY, Vector3(-2.32 + k * 0.3, base_y, back + 0.06)))
		for k in range(6):
			spots.append(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(2.39, base_y, back + 0.42 + k * 0.32)))
	_gun_wall(g, spots, [], false)
	_gun_case(g, Vector3(-2.28, 0, -0.85))
	box(g, Vector3(0, 1.49, back + 0.035), Vector3(0.95, 0.12, 0.02), mat(Color(0.93, 0.95, 0.93), 0.6), false)
	sign_text(g, Vector3(0, 1.49, back + 0.05), "ARMES LONGUES", 20, Color(0.1, 0.35, 0.4))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-0.3, 2.5, -0.5)
	lamp.light_color = Color(1.0, 0.9, 0.75)
	lamp.light_energy = 0.7
	lamp.omni_range = 4.5
	g.add_child(lamp)
	# Sur le comptoir : caisse de munitions et cannes de peinture
	box(g, Vector3(0.35, 1.17, 0.5), Vector3(0.5, 0.22, 0.35), plain(mat(Color(0.2, 0.3, 0.16), 0.8)), false)
	var paints := [Color(0.72, 0.6, 0.4), Color(0.9, 0.7, 0.15), Color(0.2, 1.0, 0.4), Color(0.95, 0.45, 0.1)]
	for k in range(4):
		cyl(g, Vector3(-1.9 + k * 0.16, 1.17, 0.5), 0.05, 0.22, mat(paints[k], 0.5), false)
	# Le marchand
	var coat := mat(Color(0.2, 0.28, 0.4), 0.95)
	var skin := mat(Color(0.8, 0.62, 0.5), 0.8)
	cyl(g, Vector3(1.05, 0.45, -0.25), 0.17, 0.9, mat(Color(0.2, 0.2, 0.22), 0.95), false)
	cyl(g, Vector3(1.05, 1.18, -0.25), 0.21, 0.6, coat, false, 0.17)
	for sx in [-0.25, 0.25]:
		var ax: float = sx
		cyl(g, Vector3(1.05 + ax, 1.2, -0.12), 0.055, 0.55, coat, false, -1.0, Vector3(-0.7, 0, 0))
	cyl(g, Vector3(1.05, 1.63, -0.25), 0.1, 0.24, skin, false)
	cyl(g, Vector3(1.05, 1.78, -0.25), 0.115, 0.12, mat(Color(0.6, 0.12, 0.1), 0.95), false, 0.08)


func _gun_case(g: Node3D, at: Vector3) -> void:
	# La vitrine en verre (deuxième photo d'Alex) : armes couchées sur des crochets de métal,
	# canon vers la rue. On la voit de côté, depuis le comptoir.
	var frame := mat(Color(0.6, 0.62, 0.64), 0.4, 0.6)
	var length := 1.7
	var high := 2.6
	box(g, at + Vector3(-0.17, high * 0.5, 0), Vector3(0.03, high, length), plain(mat(Color(0.82, 0.86, 0.9), 0.7)))
	box(g, at + Vector3(0, 0.12, 0), Vector3(0.36, 0.24, length), frame)
	box(g, at + Vector3(0, high, 0), Vector3(0.36, 0.06, length), frame, false)
	for sz in [-0.5, 0.0, 0.5]:
		box(g, at + Vector3(0.17, high * 0.5, float(sz) * length), Vector3(0.03, high, 0.03), frame, false)
	box(g, at + Vector3(0.1, high - 0.05, 0), Vector3(0.06, 0.03, length - 0.1), mat(Color(0.95, 0.98, 1.0), 0.5, 0.0, 3.0), false)
	# Deux montants, avec un crochet sous chaque arme
	var rows := 9
	var spots: Array[Transform3D] = []
	# Dans la forme de l'arme : +Y = canon, +X = dessous. Ici : canon vers +Z, dessous vers le bas.
	var lying := Basis(Vector3.DOWN, Vector3.BACK, Vector3.LEFT)
	for sz in [-0.32, 0.28]:
		box(g, at + Vector3(-0.12, high * 0.5, float(sz)), Vector3(0.03, high - 0.3, 0.05), frame, false)
	for k in range(rows):
		var y := 0.5 + k * 0.235
		var shift := -0.62 + (k % 3) * 0.05
		spots.append(Transform3D(lying, at + Vector3(0.02, y, shift)))
		for sz in [-0.02, 0.28]:
			box(g, at + Vector3(-0.04, y - 0.055, float(sz)), Vector3(0.16, 0.012, 0.035), frame, false)
			box(g, at + Vector3(0.045, y - 0.04, float(sz)), Vector3(0.012, 0.04, 0.035), frame, false)
	var camo := Color(0.36, 0.33, 0.22)
	var walnut := Color(0.33, 0.17, 0.08)
	_gun_wall(g, spots, [Color(0.06, 0.06, 0.065), walnut, Color(0.38, 0.2, 0.1), camo, Color(0.62, 0.05, 0.05), Color(0.5, 0.25, 0.1), Color(0.06, 0.06, 0.065), camo, walnut], true)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.8, 0.92, 1.0, 0.1)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 0.9
	var pane := box(g, at + Vector3(0.175, high * 0.5, 0), Vector3(0.008, high - 0.2, length), glass, false)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _gun_wall(g: Node3D, spots: Array[Transform3D], colors: Array, lying: bool) -> void:
	# Les carabines du mur : une seule forme répétée (rapide à dessiner), la crosse change de couleur.
	# Forme originale, debout : crosse en bas (y = 0), bout du canon en haut (y = 1,12).
	if rifle_mesh == null:
		_make_rifle()
	var stocks := [Color(0.05, 0.05, 0.055), Color(0.05, 0.05, 0.055), Color(0.3, 0.16, 0.08), Color(0.08, 0.08, 0.085), Color(0.4, 0.22, 0.11), Color(0.05, 0.05, 0.055), Color(0.24, 0.12, 0.06), Color(0.3, 0.33, 0.2)]
	if not colors.is_empty():
		stocks = colors
	var scoped: Array[Transform3D] = []
	var tags: Array[Transform3D] = []
	var guns := MultiMesh.new()
	guns.transform_format = MultiMesh.TRANSFORM_3D
	guns.use_colors = true
	guns.mesh = rifle_mesh
	guns.instance_count = spots.size()
	for i in range(spots.size()):
		guns.set_instance_transform(i, spots[i])
		guns.set_instance_color(i, stocks[(i if lying else i * 5 + i / 7) % stocks.size()])
		if i % 3 != 1:
			scoped.append(spots[i])
		tags.append(spots[i] * Transform3D(Basis(Vector3.BACK, 0.12 - (i % 4) * 0.08), Vector3(0.1, 0.44 + (i % 3) * 0.05, -0.035) if lying else Vector3(0.075, 0.33 - (i % 3) * 0.03, 0.03)))
	var tag := BoxMesh.new()
	tag.size = Vector3(0.05, 0.075, 0.003)
	tag.material = mat(Color(0.97, 0.97, 0.95), 0.8)
	for part in [guns, _copies(scope_mesh, scoped), _copies(tag, tags)]:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = part
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 70.0
		g.add_child(mi)


func _copies(mesh: Mesh, spots: Array[Transform3D]) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in range(spots.size()):
		mm.set_instance_transform(i, spots[i])
	return mm


func _make_rifle() -> void:
	var stock_mat := StandardMaterial3D.new()
	stock_mat.vertex_color_use_as_albedo = true
	stock_mat.vertex_color_is_srgb = true
	stock_mat.roughness = 0.55
	var steel := mat(Color(0.07, 0.07, 0.08), 0.35, 0.6)
	# La crosse : un profil découpé, avec de l'épaisseur
	var outline := PackedVector2Array([Vector2(-0.004, 0), Vector2(0.112, 0.012), Vector2(0.108, 0.06), Vector2(0.058, 0.27),
		Vector2(0.078, 0.35), Vector2(0.066, 0.375), Vector2(0.04, 0.395), Vector2(0.04, 0.6), Vector2(0.03, 0.74), Vector2(0.0, 0.75),
		Vector2(0.0, 0.42), Vector2(0.016, 0.345), Vector2(0.006, 0.27)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color.WHITE)
	var half := 0.019
	var tris := Geometry2D.triangulate_polygon(outline)
	for side in [-1.0, 1.0]:
		var z: float = side * half
		for t in range(0, tris.size(), 3):
			_tri(st, _at(outline[tris[t]], z), _at(outline[tris[t + 1]], z), _at(outline[tris[t + 2]], z), Vector3(0, 0, side))
	for i in range(outline.size()):
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var along := b - a
		var out := Vector3(along.y, -along.x, 0).normalized()
		_tri(st, _at(a, -half), _at(b, -half), _at(b, half), out)
		_tri(st, _at(a, -half), _at(b, half), _at(a, half), out)
	rifle_mesh = st.commit()
	rifle_mesh.surface_set_material(0, stock_mat)
	# Le métal : canon, boîtier, levier de culasse, pontet
	var metal := SurfaceTool.new()
	metal.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_tube(metal, Vector3(-0.004, 0.4, 0), Vector3(-0.004, 1.12, 0), 0.0095)
	_add_tube(metal, Vector3(0.0, 0.37, 0), Vector3(0.0, 0.58, 0), 0.018)
	_add_tube(metal, Vector3(0.0, 0.41, 0.01), Vector3(0.03, 0.395, 0.055), 0.0055)
	_add_tube(metal, Vector3(0.03, 0.395, 0.05), Vector3(0.033, 0.393, 0.066), 0.011)
	_add_tube(metal, Vector3(0.04, 0.4, 0), Vector3(0.068, 0.42, 0), 0.004)
	_add_tube(metal, Vector3(0.068, 0.42, 0), Vector3(0.068, 0.455, 0), 0.004)
	_add_tube(metal, Vector3(0.068, 0.455, 0), Vector3(0.04, 0.475, 0), 0.004)
	metal.commit(rifle_mesh)
	rifle_mesh.surface_set_material(1, steel)
	# La lunette, posée sur deux armes sur trois
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_tube(glass, Vector3(-0.045, 0.36, 0), Vector3(-0.045, 0.66, 0), 0.0125)
	_add_tube(glass, Vector3(-0.045, 0.35, 0), Vector3(-0.045, 0.41, 0), 0.019)
	_add_tube(glass, Vector3(-0.045, 0.6, 0), Vector3(-0.045, 0.68, 0), 0.022)
	_add_tube(glass, Vector3(-0.045, 0.45, 0), Vector3(-0.01, 0.45, 0), 0.007)
	_add_tube(glass, Vector3(-0.045, 0.55, 0), Vector3(-0.01, 0.55, 0), 0.007)
	scope_mesh = glass.commit()
	scope_mesh.surface_set_material(0, steel)


func _at(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	# Ajoute un triangle, toujours dans le bon sens (visible du côté de « normal »)
	var points := [a, c, b] if (b - a).cross(c - a).dot(normal) > 0.0 else [a, b, c]
	for p in points:
		st.set_normal(normal)
		st.add_vertex(p as Vector3)


func _add_tube(st: SurfaceTool, from: Vector3, to: Vector3, radius: float) -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = from.distance_to(to)
	tube.radial_segments = 10
	tube.rings = 1
	st.append_from(tube, 0, Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())), (from + to) * 0.5))


# ---------------------------------------------------------------- sol, routes, rivière

func _ground() -> void:
	var grass := mat(Color(0.2, 0.3, 0.14), 1.0)
	var g := box(self, Vector3(0, -0.5, -520), Vector3(2600, 1.0, 2800), grass)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Murs invisibles au bord de la carte
	var walls := [
		[Vector3(MIN_X - 1, 10, -520), Vector3(2, 20, 1300)], [Vector3(MAX_X + 1, 10, -520), Vector3(2, 20, 1300)],
		[Vector3(0, 10, MIN_Z - 1), Vector3(1200, 20, 2)], [Vector3(0, 10, MAX_Z + 1), Vector3(1200, 20, 2)],
	]
	for w in walls:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = w[1]
		cs.shape = shape
		body.add_child(cs)
		body.position = w[0]
		add_child(body)


func _strip(a: Vector3, b: Vector3, width: float, m: Material, y: float) -> void:
	# Une bande posée au sol entre deux points (route, ligne, sentier)
	var d := b - a
	var length := Vector2(d.x, d.z).length()
	var mi := box(self, (a + b) * 0.5 + Vector3(0, y, 0), Vector3(width, 0.04, length + width * 0.5), m, false, Vector3(0, atan2(d.x, d.z), 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _roads() -> void:
	var asphalt := mat(Color(0.13, 0.13, 0.14), 0.95)
	var yellow := plain(mat(Color(0.85, 0.7, 0.1), 0.8))
	var white := mat(Color(0.8, 0.8, 0.8), 0.8)
	for road in ROADS:
		var pts: Array = road
		for i in range(pts.size() - 1):
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			_strip(a, b, 7.0, asphalt, 0.02)
			_strip(a, b, 0.14, yellow, 0.045)
			var side := (b - a).normalized().cross(Vector3.UP) * 3.2
			_strip(a + side, b + side, 0.1, white, 0.045)
			_strip(a - side, b - side, 0.1, white, 0.045)


func _river() -> void:
	var water := mat(Color(0.1, 0.25, 0.35), 0.15, 0.3)
	var bank := mat(Color(0.3, 0.26, 0.18), 1.0)
	box(self, Vector3(0, 0.012, RIVER_Z), Vector3(2600, 0.02, 22), bank, false)
	box(self, Vector3(0, 0.03, RIVER_Z), Vector3(2600, 0.02, 16), water, false)
	for bx in BRIDGES:
		_bridge(bx)


func _bridge(at_x: float) -> void:
	# Pont à poutres d'acier vertes
	var steel := mat(Color(0.16, 0.32, 0.24), 0.6, 0.5)
	var g := group(Vector3(at_x, 0, RIVER_Z), 0.0)
	box(g, Vector3(0, 0.05, 0), Vector3(8.4, 0.06, 26), mat(Color(0.2, 0.2, 0.21), 0.9), false)
	for sx in [-4.3, 4.3]:
		var x: float = sx
		box(g, Vector3(x, 0.6, 0), Vector3(0.3, 1.2, 26), steel)
		box(g, Vector3(x, 4.6, 0), Vector3(0.3, 0.3, 26), steel, false)
		for k in range(6):
			var z := -11.0 + k * 4.4
			box(g, Vector3(x, 2.4, z), Vector3(0.22, 4.4, 0.22), steel, false)
			box(g, Vector3(x, 2.4, z + 2.2), Vector3(0.16, 6.0, 0.16), steel, false, Vector3(0.48 * (1 if k % 2 == 0 else -1), 0, 0))
	for k in range(4):
		box(g, Vector3(0, 4.6, -9.0 + k * 6.0), Vector3(8.6, 0.2, 0.2), steel, false)
	sign_text(g, Vector3(5.6, 1.6, 15), "Rivière aux Loups", 70, Color(0.9, 0.95, 1.0))
	box(g, Vector3(5.6, 0.8, 15), Vector3(0.1, 1.6, 0.1), steel, false)


# ---------------------------------------------------------------- maisons et véhicules

func _car(pos: Vector3, yaw: float, color: Color) -> void:
	var g := group(pos, yaw)
	var tire := mat(Color(0.05, 0.05, 0.05), 0.9)
	box(g, Vector3(0, 0.65, 0), Vector3(1.8, 0.6, 4.2), mat(color, 0.4, 0.5))
	box(g, Vector3(0, 1.2, 0.2), Vector3(1.6, 0.55, 2.2), mat(Color(0.08, 0.1, 0.12), 0.2, 0.6), false)
	for sx in [-0.9, 0.9]:
		for sz in [-1.35, 1.35]:
			var x: float = sx
			var z: float = sz
			cyl(g, Vector3(x, 0.34, z), 0.34, 0.24, tire, false, -1.0, Vector3(0, 0, PI * 0.5))


func _window(g: Node3D, pos: Vector3, yaw: float, lit: bool) -> MeshInstance3D:
	var frame := mat(Color(0.92, 0.92, 0.9), 0.8)
	var glass := mat(Color(0.95, 0.8, 0.45), 0.3, 0.0, 0.9) if lit else mat(Color(0.12, 0.17, 0.22), 0.15, 0.4)
	box(g, pos, Vector3(1.3, 1.4, 0.06), frame, false, Vector3(0, yaw, 0))
	var out := Vector3(0, 0, 0.03).rotated(Vector3.UP, yaw)
	var pane := box(g, pos + out, Vector3(1.1, 1.2, 0.06), glass, false, Vector3(0, yaw, 0))
	box(g, pos + out * 1.5, Vector3(0.05, 1.2, 0.06), frame, false, Vector3(0, yaw, 0))
	return pane


func _house(pos: Vector3, yaw: float, with_phone: bool = false, village: int = -1) -> void:
	# Maison de village : revêtement de couleur, toit de tôle, galerie, cheminée
	var walls := [Color(0.88, 0.87, 0.82), Color(0.62, 0.72, 0.78), Color(0.83, 0.76, 0.5), Color(0.55, 0.26, 0.2), Color(0.6, 0.62, 0.6), Color(0.45, 0.55, 0.42)]
	var roofs := [Color(0.16, 0.17, 0.2), Color(0.5, 0.14, 0.12), Color(0.15, 0.32, 0.24), Color(0.55, 0.57, 0.6)]
	var wall := mat(walls[rng.randi_range(0, walls.size() - 1)], 0.9)
	var top := mat(roofs[rng.randi_range(0, roofs.size() - 1)], 0.5, 0.5)
	var trim := mat(Color(0.92, 0.92, 0.9), 0.8)
	var concrete := mat(Color(0.5, 0.5, 0.48), 0.95)
	var w := rng.randf_range(8.0, 10.5)
	var d := rng.randf_range(7.0, 8.5)
	var floors := 2 if rng.randf() < 0.4 else 1
	var h := 3.0 * floors
	var g := group(pos, yaw)
	if not with_phone:
		box(g, Vector3(0, 0.2, 0), Vector3(w + 0.2, 0.4, d + 0.2), concrete, false)
		box(g, Vector3(0, 0.4 + h * 0.5, 0), Vector3(w, h, d), wall)
	roof(g, Vector3(0, 0.4 + h + 1.2, 0), Vector3(w + 0.9, 2.4, d + 0.9), top, rng.randf() < 0.6)
	box(g, Vector3(w * 0.3, 0.4 + h + 1.7, -d * 0.15), Vector3(0.7, 2.0, 0.7), mat(Color(0.4, 0.2, 0.16), 0.95), false)
	# Porte et fenêtres de façade (la façade regarde +Z, vers la rue)
	var front := d * 0.5 + 0.03
	var door_x := rng.randf_range(-1.0, 1.0)
	var door: MeshInstance3D = null
	var panes: Array = []
	if with_phone:
		_phone_room(g, w, d, h, door_x, wall)
	else:
		door = box(g, Vector3(door_x, 1.45, front), Vector3(1.0, 2.1, 0.08), mat(Color(0.3, 0.16, 0.1), 0.7), false)
		box(g, Vector3(door_x, 2.55, front), Vector3(1.2, 0.1, 0.1), trim, false)
	for f in range(floors):
		var y := 2.0 + f * 3.0
		for sx in [-1.0, 1.0]:
			var x: float = sx * w * 0.3
			if f == 0 and absf(x - door_x) < 1.4:
				x = sx * w * 0.38
			panes.append(_window(g, Vector3(x, y, front), 0.0, rng.randf() < 0.18))
		_window(g, Vector3(w * 0.5 + 0.03, y, 0), PI * 0.5, false)
		_window(g, Vector3(-w * 0.5 - 0.03, y, 0), -PI * 0.5, false)
	if door != null and village >= 0:
		# Maison abandonnée : des planches clouées sur la porte et une fenêtre, jusqu'à la réparation
		var boards := Node3D.new()
		g.add_child(boards)
		var old := mat(Color(0.4, 0.33, 0.25), 1.0)
		var pane := panes[0] as Node3D
		for b in [[door_x, 1.2, 0.35], [door_x, 1.75, -0.28], [pane.position.x, 1.75, 0.2], [pane.position.x, 2.3, -0.15]]:
			var plank := box(boards, Vector3(float(b[0]), float(b[1]), front + 0.12), Vector3(1.7, 0.18, 0.04), old, false, Vector3(0, 0, float(b[2])))
			plank.visibility_range_end = 90.0
		houses.append({"village": village, "pos": to_world(g, Vector3(door_x, 0, front + 1.2)), "door": door, "windows": panes, "boards": boards})
	# Galerie couverte
	if rng.randf() < 0.65:
		var pw := w * 0.75
		box(g, Vector3(0, 0.0 if with_phone else 0.3, front + 0.9), Vector3(pw, 0.2, 1.8), mat(Color(0.45, 0.35, 0.25), 0.9), false)
		box(g, Vector3(0, 2.95, front + 0.9), Vector3(pw + 0.3, 0.12, 2.1), top, false)
		for k in range(3):
			box(g, Vector3(-pw * 0.5 + 0.1 + k * (pw - 0.2) * 0.5, 1.65, front + 1.7), Vector3(0.12, 2.6, 0.12), trim, false)
	# Entrée de gravier, parfois une voiture abandonnée, boîte aux lettres
	box(g, Vector3(-w * 0.5 - 2.2, 0.015, d * 0.5 + 1.0), Vector3(3.0, 0.03, d + 3.0), mat(Color(0.42, 0.4, 0.37), 1.0), false)
	if rng.randf() < 0.4:
		var cars := [Color(0.5, 0.08, 0.08), Color(0.2, 0.25, 0.4), Color(0.7, 0.7, 0.72), Color(0.1, 0.1, 0.1), Color(0.25, 0.4, 0.3)]
		_car(to_world(g, Vector3(-w * 0.5 - 2.2, 0, 1.0)), yaw + rng.randf_range(-0.15, 0.15), cars[rng.randi_range(0, cars.size() - 1)])
	box(g, Vector3(w * 0.5 + 0.8, 0.55, d * 0.5 + 4.2), Vector3(0.08, 1.1, 0.08), trim, false)
	box(g, Vector3(w * 0.5 + 0.8, 1.15, d * 0.5 + 4.2), Vector3(0.22, 0.2, 0.45), mat(Color(0.2, 0.2, 0.22), 0.5, 0.6), false)


func _lamp(pos: Vector3, yaw: float, lit: bool) -> void:
	var steel := mat(Color(0.2, 0.2, 0.22), 0.5, 0.8)
	var g := group(pos, yaw)
	cyl(g, Vector3(0, 3.0, 0), 0.08, 6.0, steel)
	box(g, Vector3(0, 5.95, 0.7), Vector3(0.1, 0.1, 1.5), steel, false)
	box(g, Vector3(0, 5.88, 1.3), Vector3(0.3, 0.08, 0.5), mat(Color(1.0, 0.9, 0.7), 0.5, 0.0, 2.0), false)
	if lit:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.85, 0.6)
		light.light_energy = 1.2
		light.omni_range = 16.0
		light.position = Vector3(0, 5.6, 1.3)
		g.add_child(light)


# ---------------------------------------------------------------- bâtiments spéciaux

func _church(pos: Vector3, yaw: float) -> void:
	var white := mat(Color(0.9, 0.89, 0.85), 0.9)
	var silver := mat(Color(0.62, 0.65, 0.68), 0.35, 0.8)
	var glass := mat(Color(0.2, 0.3, 0.6), 0.2, 0.3, 0.3)
	var g := group(pos, yaw)
	box(g, Vector3(0, 3.5, -4), Vector3(10, 7, 20), white)
	roof(g, Vector3(0, 8.7, -4), Vector3(11, 3.4, 21), silver, false)
	box(g, Vector3(0, 7, 7), Vector3(4.4, 14, 4.4), white)
	cyl(g, Vector3(0, 17.5, 7), 3.0, 7.0, silver, false, 0.0)
	box(g, Vector3(0, 22, 7), Vector3(0.15, 2.0, 0.15), silver, false)
	box(g, Vector3(0, 22.3, 7), Vector3(1.0, 0.15, 0.15), silver, false)
	box(g, Vector3(0, 1.6, 9.23), Vector3(1.8, 3.0, 0.1), mat(Color(0.3, 0.16, 0.1), 0.7), false)
	box(g, Vector3(0, 0.15, 10.2), Vector3(4.0, 0.3, 1.8), mat(Color(0.5, 0.5, 0.48), 0.95))
	for k in range(4):
		for sx in [-5.03, 5.03]:
			var x: float = sx
			box(g, Vector3(x, 3.6, -11.0 + k * 4.6), Vector3(0.08, 3.0, 1.0), glass, false)


func _store(pos: Vector3, yaw: float, title: String, band: Color) -> void:
	var g := group(pos, yaw)
	box(g, Vector3(0, 2.0, 0), Vector3(14, 4.0, 9), mat(Color(0.8, 0.76, 0.66), 0.9))
	box(g, Vector3(0, 3.6, 4.56), Vector3(14.2, 0.9, 0.12), mat(band, 0.6), false)
	sign_text(g, Vector3(0, 3.6, 4.66), title, 110)
	box(g, Vector3(-2.5, 1.7, 4.53), Vector3(6.5, 2.2, 0.08), mat(Color(0.12, 0.17, 0.22), 0.15, 0.4), false)
	box(g, Vector3(4.0, 1.25, 4.53), Vector3(1.4, 2.3, 0.08), mat(Color(0.25, 0.3, 0.33), 0.3, 0.5), false)
	box(g, Vector3(6.2, 0.9, 5.3), Vector3(1.4, 1.8, 0.9), mat(Color(0.85, 0.88, 0.92), 0.4, 0.3))   # congélateur à glace
	box(g, Vector3(0, 0.015, 9.5), Vector3(16, 0.03, 9), mat(Color(0.16, 0.16, 0.17), 0.95), false)


func _gas_station(pos: Vector3, yaw: float) -> void:
	var white := mat(Color(0.88, 0.88, 0.86), 0.7)
	var red := mat(Color(0.7, 0.12, 0.1), 0.6)
	var steel := mat(Color(0.2, 0.2, 0.22), 0.5, 0.8)
	var g := group(pos, yaw)
	box(g, Vector3(0, 1.8, -5), Vector3(10, 3.6, 6), white)
	box(g, Vector3(0, 1.6, -1.97), Vector3(6, 2.2, 0.08), mat(Color(0.12, 0.17, 0.22), 0.15, 0.4), false)
	box(g, Vector3(0, 0.02, 6), Vector3(18, 0.04, 16), mat(Color(0.3, 0.3, 0.3), 0.95), false)
	box(g, Vector3(0, 5.2, 6), Vector3(14, 0.6, 9), white, false)
	box(g, Vector3(0, 5.2, 10.52), Vector3(14.1, 0.62, 0.06), red, false)
	sign_text(g, Vector3(0, 5.2, 10.6), "ESSENCE BORÉAL", 90)
	for sx in [-5.5, 5.5]:
		var x: float = sx
		cyl(g, Vector3(x, 2.5, 6), 0.2, 5.0, steel)
	for sx in [-2.5, 2.5]:
		var x2: float = sx
		box(g, Vector3(x2, 0.1, 6), Vector3(1.2, 0.2, 4.5), mat(Color(0.5, 0.5, 0.48), 0.95), false)
		for sz in [5.0, 7.0]:
			var z: float = sz
			box(g, Vector3(x2, 1.0, z), Vector3(0.7, 1.7, 0.5), red)
			box(g, Vector3(x2, 1.5, z + 0.26), Vector3(0.5, 0.35, 0.02), mat(Color(0.1, 0.1, 0.1), 0.3), false)
	cyl(g, Vector3(9.5, 3.5, 12), 0.15, 7.0, steel)
	box(g, Vector3(9.5, 6.3, 12), Vector3(2.6, 1.8, 0.25), red, false)


func _school(pos: Vector3, yaw: float) -> void:
	var brick := mat(Color(0.5, 0.24, 0.18), 0.95)
	var g := group(pos, yaw)
	box(g, Vector3(0, 2.6, 0), Vector3(28, 5.2, 10), brick)
	box(g, Vector3(0, 5.3, 0), Vector3(28.6, 0.3, 10.6), mat(Color(0.2, 0.2, 0.22), 0.8), false)
	for k in range(9):
		if k != 4:
			_window(g, Vector3(-12.0 + k * 3.0, 2.2, 5.03), 0.0, false)
			_window(g, Vector3(-12.0 + k * 3.0, 4.0, 5.03), 0.0, false)
	box(g, Vector3(0, 1.4, 5.04), Vector3(2.4, 2.6, 0.1), mat(Color(0.15, 0.25, 0.4), 0.5), false)
	sign_text(g, Vector3(0, 3.5, 5.12), "ÉCOLE DU VAL", 100)
	cyl(g, Vector3(9, 4.0, 9), 0.07, 8.0, mat(Color(0.7, 0.7, 0.72), 0.4, 0.8))
	box(g, Vector3(9.8, 7.4, 9), Vector3(1.5, 0.9, 0.03), mat(Color(0.15, 0.3, 0.7), 0.8), false)
	# Autobus scolaire abandonné
	var bus := group(to_world(g, Vector3(-8, 0, 12)), yaw + 1.45)
	box(bus, Vector3(0, 1.6, 0), Vector3(2.5, 2.4, 9.5), mat(Color(0.9, 0.68, 0.08), 0.5, 0.3))
	box(bus, Vector3(0, 2.0, 0), Vector3(2.54, 0.7, 8.6), mat(Color(0.08, 0.1, 0.12), 0.2, 0.6), false)
	for sz in [-3.2, 3.2]:
		for sx in [-1.25, 1.25]:
			var bx: float = sx
			var bz: float = sz
			cyl(bus, Vector3(bx, 0.5, bz), 0.5, 0.3, mat(Color(0.05, 0.05, 0.05), 0.9), false, -1.0, Vector3(0, 0, PI * 0.5))


func _firehall(pos: Vector3, yaw: float) -> void:
	var g := group(pos, yaw)
	box(g, Vector3(0, 2.8, 0), Vector3(14, 5.6, 10), mat(Color(0.72, 0.7, 0.66), 0.9))
	for sx in [-3.4, 3.4]:
		var x: float = sx
		box(g, Vector3(x, 2.1, 5.04), Vector3(5.0, 4.0, 0.1), mat(Color(0.7, 0.1, 0.08), 0.5, 0.3), false)
		for k in range(3):
			box(g, Vector3(x, 1.0 + k * 1.2, 5.1), Vector3(5.0, 0.05, 0.03), mat(Color(0.2, 0.2, 0.2)), false)
	sign_text(g, Vector3(0, 4.9, 5.1), "CASERNE 12", 100)


func _farm(pos: Vector3, yaw: float) -> void:
	var red := mat(Color(0.55, 0.12, 0.1), 0.9)
	var white := mat(Color(0.9, 0.9, 0.88), 0.8)
	var g := group(pos, yaw)
	box(g, Vector3(0, 3.0, 0), Vector3(12, 6, 18), red)
	roof(g, Vector3(0, 7.6, 0), Vector3(13, 3.2, 19), mat(Color(0.55, 0.57, 0.6), 0.4, 0.7), false)
	box(g, Vector3(0, 2.0, 9.04), Vector3(4.2, 4.0, 0.1), white, false)
	box(g, Vector3(0, 2.0, 9.1), Vector3(5.6, 0.2, 0.05), red, false, Vector3(0, 0, 0.62))
	box(g, Vector3(0, 2.0, 9.1), Vector3(5.6, 0.2, 0.05), red, false, Vector3(0, 0, -0.62))
	cyl(g, Vector3(10.5, 7.0, -4), 3.0, 14.0, mat(Color(0.7, 0.72, 0.74), 0.35, 0.7))
	cyl(g, Vector3(10.5, 14.8, -4), 3.0, 1.6, mat(Color(0.6, 0.62, 0.66), 0.35, 0.8), false, 0.3)
	var hay := mat(Color(0.78, 0.66, 0.32), 1.0)
	for k in range(5):
		cyl(g, Vector3(-10.0 - (k % 2) * 2.2, 0.8, 2.0 + k * 2.0), 0.8, 1.5, hay, true, -1.0, Vector3(0, 0, PI * 0.5))
	# Tracteur
	var t := group(to_world(g, Vector3(6, 0, 14)), yaw + 0.5)
	var green := mat(Color(0.15, 0.4, 0.15), 0.5, 0.3)
	box(t, Vector3(0, 1.2, 0.6), Vector3(1.2, 0.9, 2.4), green)
	box(t, Vector3(0, 2.1, -0.6), Vector3(1.4, 1.5, 1.4), mat(Color(0.1, 0.12, 0.14), 0.3, 0.5), false)
	for sx in [-0.85, 0.85]:
		var tx: float = sx
		cyl(t, Vector3(tx, 0.85, -0.7), 0.85, 0.4, mat(Color(0.05, 0.05, 0.05), 0.9), false, -1.0, Vector3(0, 0, PI * 0.5))
		cyl(t, Vector3(tx * 0.8, 0.45, 1.4), 0.45, 0.25, mat(Color(0.05, 0.05, 0.05), 0.9), false, -1.0, Vector3(0, 0, PI * 0.5))


func _clinic(pos: Vector3, yaw: float) -> void:
	var g := group(pos, yaw)
	box(g, Vector3(0, 2.2, 0), Vector3(16, 4.4, 10), mat(Color(0.9, 0.9, 0.9), 0.8))
	box(g, Vector3(0, 1.4, 5.04), Vector3(2.6, 2.6, 0.1), mat(Color(0.12, 0.17, 0.22), 0.15, 0.4), false)
	sign_text(g, Vector3(-4.5, 3.6, 5.1), "CLINIQUE", 100, Color(0.1, 0.5, 0.25))
	var cross := mat(Color(0.1, 0.9, 0.35), 0.5, 0.0, 2.0)
	box(g, Vector3(5, 3.4, 5.06), Vector3(0.4, 1.3, 0.06), cross, false)
	box(g, Vector3(5, 3.4, 5.06), Vector3(1.3, 0.4, 0.06), cross, false)
	# Tente de quarantaine et panneau d'alerte
	roof(g, Vector3(-11, 1.3, 8), Vector3(5, 2.6, 7), mat(Color(0.85, 0.85, 0.8), 1.0), false)
	_warning(to_world(g, Vector3(4, 0, 9)), yaw)
	# Château d'eau du village
	var w := group(to_world(g, Vector3(16, 0, -12)), 0.0)
	var steel := mat(Color(0.6, 0.62, 0.65), 0.4, 0.7)
	for sx in [-2.0, 2.0]:
		for sz in [-2.0, 2.0]:
			var wx: float = sx
			var wz: float = sz
			cyl(w, Vector3(wx, 7, wz), 0.18, 14.0, steel)
	cyl(w, Vector3(0, 16.5, 0), 4.0, 5.0, steel, false)
	cyl(w, Vector3(0, 19.8, 0), 4.0, 1.6, steel, false, 0.4)
	sign_text(w, Vector3(0, 16.5, 4.05), "SAINT-ÉLOI", 120, Color(0.15, 0.25, 0.5))


func _warning(pos: Vector3, yaw: float) -> void:
	# Barrage abandonné : blocs de béton et panneau de quarantaine
	var g := group(pos, yaw)
	var concrete := mat(Color(0.6, 0.6, 0.58), 0.95)
	for k in range(3):
		box(g, Vector3(-2.2 + k * 2.2, 0.45, 0), Vector3(2.0, 0.9, 0.6), concrete)
	box(g, Vector3(0, 1.8, 0.1), Vector3(2.6, 1.0, 0.06), mat(Color(0.9, 0.75, 0.1), 0.7), false)
	sign_text(g, Vector3(0, 1.8, 0.15), "ZONE INFECTÉE\nVIRUS TIME-OFF", 54, Color(0.1, 0.1, 0.1))
	for sx in [-1.2, 1.2]:
		var x: float = sx
		box(g, Vector3(x, 0.9, 0.1), Vector3(0.08, 1.8, 0.08), mat(Color(0.2, 0.2, 0.22), 0.5, 0.8), false)


# ---------------------------------------------------------------- villages

func _village(index: int) -> void:
	var c: Vector3 = VILLAGES[index]["center"]
	var title := String(VILLAGES[index]["name"])
	var asphalt := mat(Color(0.13, 0.13, 0.14), 0.95)
	var walk := mat(Color(0.5, 0.5, 0.48), 0.95)
	# Rue transversale et trottoirs
	_strip(c + Vector3(-48, 0, 0), c + Vector3(48, 0, 0), 6.0, asphalt, 0.021)
	for sx in [-4.6, 4.6]:
		var x: float = sx
		for part in [[-50.0, -4.0], [4.0, 50.0]]:
			var a: float = part[0]
			var b: float = part[1]
			box(self, c + Vector3(x, 0.05, (a + b) * 0.5), Vector3(1.8, 0.1, b - a), walk, false)
	# Maisons des deux côtés de la rue principale
	for z in [-42.0, -28.0, -14.0, 14.0, 28.0, 42.0]:
		var hz: float = z
		_house(c + Vector3(13.5, 0, hz), -PI * 0.5, false, index)
		_house(c + Vector3(-13.5, 0, hz), PI * 0.5, hz == 14.0, index)   # la maison du téléphone, près de la sirène
	_house(c + Vector3(-36, 0, -12), 0.0, false, index)
	_house(c + Vector3(36, 0, 12), PI, false, index)
	# Bâtiments propres à chaque village
	var a_pos := c + Vector3(36, 0, -14)
	var b_pos := c + Vector3(-36, 0, 14)
	match index:
		0:
			_church(a_pos + Vector3(0, 0, -4), 0.0)
			_store(b_pos, PI, "DÉPANNEUR DU COIN", Color(0.7, 0.12, 0.1))
			_checkpoint(c + Vector3(0, 0, 58))
		1:
			_gas_station(a_pos + Vector3(2, 0, -4), 0.0)
			_store(b_pos, PI, "CASSE-CROÛTE CHEZ LUNE", Color(0.15, 0.3, 0.6))
			for k in range(2):
				_picnic(b_pos + Vector3(-9.0 + k * 3.5, 0, -8))
		2:
			_school(a_pos + Vector3(4, 0, -3), 0.0)
			_firehall(b_pos, PI)
		3:
			_clinic(a_pos + Vector3(2, 0, -3), 0.0)
			_farm(b_pos + Vector3(-6, 0, 8), PI)
		4:
			_church(a_pos + Vector3(0, 0, -4), 0.0)
			_farm(b_pos + Vector3(-6, 0, 8), PI)
		5:
			_gas_station(a_pos + Vector3(2, 0, -4), 0.0)
			_firehall(b_pos, PI)
		6:
			_store(a_pos + Vector3(2, 0, -2), 0.0, "MAGASIN GÉNÉRAL", Color(0.15, 0.4, 0.25))
			_farm(b_pos + Vector3(-6, 0, 8), PI)
		_:
			_firehall(a_pos + Vector3(2, 0, -2), 0.0)
			_store(b_pos, PI, "QUINCAILLERIE BORÉALE", Color(0.75, 0.45, 0.1))
	# Panneaux de bienvenue aux deux entrées
	for sz in [56.0, -56.0]:
		var z2: float = sz
		var s := group(c + Vector3(6.5, 0, z2), 0.0 if z2 > 0.0 else PI)
		box(s, Vector3(0, 1.6, 0), Vector3(3.6, 1.1, 0.1), mat(Color(0.12, 0.3, 0.5), 0.7), false)
		sign_text(s, Vector3(0, 1.6, 0.07), "Bienvenue à\n" + title, 48)
		for sx in [-1.5, 1.5]:
			var px: float = sx
			box(s, Vector3(px, 0.8, 0), Vector3(0.12, 1.6, 0.12), mat(Color(0.5, 0.35, 0.2), 0.85), false)
	# Lampadaires (deux seulement éclairent vraiment, pour garder le jeu fluide)
	for k in range(4):
		var lz := -36.0 + k * 24.0
		_lamp(c + Vector3(5.8 if k % 2 == 0 else -5.8, 0, lz), -PI * 0.5 if k % 2 == 0 else PI * 0.5, k == 1 or k == 2)
	# Voitures abandonnées sur la rue, barrage de quarantaine
	_car(c + Vector3(1.6, 0, -22), 0.3, Color(0.6, 0.6, 0.62))
	_car(c + Vector3(-1.8, 0, 20), 2.9, Color(0.35, 0.1, 0.1))
	_car(c + Vector3(20, 0, 1.5), 1.4, Color(0.15, 0.2, 0.3))
	_warning(c + Vector3(-9, 0, -52), 0.4)
	# Endroits utiles au jeu
	for z3 in [-40.0, -12.0, 26.0, 40.0]:
		var iz: float = z3
		item_spots.append(c + Vector3(25.0 if int(absf(iz)) % 4 == 0 else -25.0, 0.9, iz))
	# Trois survivants par village, un coffre, et le village comme lieu à découvrir
	for q in [Vector3(-24, 1, -30), Vector3(25, 1, 30), Vector3(-25, 1, 34)]:
		survivor_sites.append(c + (q as Vector3))
	_chest(c + Vector3(25, 0, -26), PI * 0.5)
	_alarm_post(c + Vector3(-7.4, 0, 2))
	# Le drapeau du village : rouge tant que l'ennemi le tient
	cyl(self, c + Vector3(6.6, 3.5, -4.2), 0.06, 7.0, mat(Color(0.7, 0.7, 0.72), 0.4, 0.7))
	village_flags.append(box(self, c + Vector3(7.85, 6.2, -4.2), Vector3(2.4, 1.4, 0.04), mat(Color(0.8, 0.08, 0.06), 0.7, 0.0, 1.2), false))
	shop_spots.append(c + Vector3(10.0, 1.0, -3.9))
	_crate(c + Vector3(5.6, 0, 7), 0.3, "ravitaillement")
	_crate(c + Vector3(-5.6, 0, -9), -0.2, "munitions")
	places.append({"name": title, "type": "village", "pos": c})
	if index == 0:
		handgun_spots.append(c + Vector3(6, 1.15, 61))      # pistolet : derrière les sacs de sable du poste de contrôle
	elif index == 6:
		handgun_spots.append(a_pos + Vector3(2, 1.15, 6))   # revolver : devant le magasin général
	if index == 2 or index == 5:
		long_spots.append(b_pos + Vector3(0, 1.15, -7.5))   # devant les portes de la caserne
	if index == 1:
		weapon_spots.append(a_pos + Vector3(2, 1.15, 2))     # fusil d'assaut : sous la marquise de la station
	elif index == 3:
		weapon_spots.append(a_pos + Vector3(2, 1.15, 5))     # fusil à impulsion : devant la clinique


func _checkpoint(pos: Vector3) -> void:
	# Ancien poste de contrôle à l'entrée du premier village
	var sand := mat(Color(0.62, 0.55, 0.4), 1.0)
	for sx in [-6.0, 6.0]:
		var x: float = sx
		for layer in range(3):
			box(self, pos + Vector3(x, 0.225 + layer * 0.45, 0), Vector3(4.0 - layer * 0.3, 0.45, 0.8), sand)
	cyl(self, pos + Vector3(4.4, 0.6, 1.2), 0.12, 1.2, mat(Color(0.2, 0.2, 0.22), 0.5, 0.8))
	box(self, pos + Vector3(1.4, 2.4, 1.2), Vector3(6.2, 0.12, 0.12), mat(Color(0.85, 0.15, 0.1), 0.6), false, Vector3(0, 0, 0.5))
	box(self, pos + Vector3(-7.5, 1.2, 4), Vector3(2.4, 2.4, 2.4), mat(Color(0.27, 0.31, 0.2), 0.8, 0.2))


func _picnic(pos: Vector3) -> void:
	var wood := mat(Color(0.5, 0.35, 0.2), 0.85)
	box(self, pos + Vector3(0, 0.75, 0), Vector3(1.8, 0.08, 0.8), wood)
	box(self, pos + Vector3(0, 0.42, 0.75), Vector3(1.8, 0.06, 0.3), wood, false)
	box(self, pos + Vector3(0, 0.42, -0.75), Vector3(1.8, 0.06, 0.3), wood, false)


# ---------------------------------------------------------------- chalets de chasse

func _build_cabin(pos: Vector3, yaw: float) -> void:
	# Chalet de chasse en bois rond, dans une clairière. On peut y entrer :
	# il y a un établi avec des outils pour modifier les armes.
	var index := cabin_count
	cabin_count += 1
	var names := ["du Lièvre", "de l'Orignal", "du Castor", "de la Perdrix", "du Renard", "de l'Ours", "du Huard", "du Lynx", "de la Martre", "du Cerf", "du Loup", "de la Chouette", "du Brochet", "du Geai"]
	places.append({"name": "Chalet " + names[index % names.size()], "type": "chalet", "pos": pos})
	clearings.append([pos, 16.0])
	var logs := mat(Color(0.36, 0.24, 0.14), 0.95)
	var dark := mat(Color(0.25, 0.16, 0.1), 0.95)
	var tin := mat(Color(0.3, 0.14, 0.1), 0.5, 0.5)
	var steel := mat(Color(0.3, 0.3, 0.32), 0.4, 0.8)
	var g := group(pos, yaw)
	var w := 7.0
	var d := 6.0
	var h := 2.8
	box(g, Vector3(0, 0.08, 0), Vector3(w, 0.16, d), dark, false)                      # plancher
	box(g, Vector3(0, h * 0.5, -d * 0.5), Vector3(w, h, 0.3), logs)                    # mur du fond
	box(g, Vector3(-w * 0.5, h * 0.5, 0), Vector3(0.3, h, d), logs)
	box(g, Vector3(w * 0.5, h * 0.5, 0), Vector3(0.3, h, d), logs)
	box(g, Vector3(-2.2, h * 0.5, d * 0.5), Vector3(2.6, h, 0.3), logs)                # façade, porte ouverte au milieu
	box(g, Vector3(2.2, h * 0.5, d * 0.5), Vector3(2.6, h, 0.3), logs)
	box(g, Vector3(0, h - 0.3, d * 0.5), Vector3(1.8, 0.6, 0.3), logs, false)
	for k in range(6):
		box(g, Vector3(0, 0.25 + k * 0.46, -d * 0.5 - 0.16), Vector3(w + 0.5, 0.05, 0.04), dark, false)   # joints des billots
	roof(g, Vector3(0, h + 1.0, 0.4), Vector3(w + 1.2, 2.0, d + 2.4), tin, true)
	box(g, Vector3(2.3, 1.6, d * 0.5 + 0.17), Vector3(1.0, 0.9, 0.05), mat(Color(0.95, 0.8, 0.45), 0.3, 0.0, 0.8), false)
	# Galerie, panache de chevreuil au-dessus de la porte
	box(g, Vector3(0, 0.1, d * 0.5 + 1.0), Vector3(w, 0.2, 1.8), dark, false)
	for sx in [-3.3, 3.3]:
		var x: float = sx
		box(g, Vector3(x, 1.4, d * 0.5 + 1.8), Vector3(0.16, 2.8, 0.16), logs, false)
	for sx in [-1.0, 1.0]:
		var ax: float = sx
		box(g, Vector3(ax * 0.3, h + 0.2, d * 0.5 + 0.2), Vector3(0.5, 0.05, 0.05), mat(Color(0.85, 0.8, 0.7)), false, Vector3(0, 0, 0.7 * ax))
	# Intérieur : établi avec outils, lit de camp, poêle à bois, lanterne
	box(g, Vector3(-1.2, 0.85, -d * 0.5 + 0.6), Vector3(2.6, 0.1, 0.9), dark)
	for sx in [-2.3, -0.1]:
		var lx: float = sx
		box(g, Vector3(lx, 0.45, -d * 0.5 + 0.6), Vector3(0.1, 0.8, 0.8), dark, false)
	box(g, Vector3(-2.1, 1.0, -d * 0.5 + 0.55), Vector3(0.25, 0.2, 0.3), steel, false)        # étau
	box(g, Vector3(-0.4, 0.93, -d * 0.5 + 0.5), Vector3(0.35, 0.05, 0.08), steel, false)      # lime
	box(g, Vector3(-0.2, 0.94, -d * 0.5 + 0.8), Vector3(0.08, 0.06, 0.3), logs, false)        # marteau
	box(g, Vector3(-0.2, 0.96, -d * 0.5 + 0.95), Vector3(0.2, 0.09, 0.08), steel, false)
	box(g, Vector3(-1.2, 1.7, -d * 0.5 + 0.2), Vector3(2.4, 0.9, 0.05), mat(Color(0.45, 0.32, 0.2), 0.9), false)   # panneau à outils
	for k in range(4):
		box(g, Vector3(-2.1 + k * 0.6, 1.7, -d * 0.5 + 0.24), Vector3(0.06, 0.55, 0.03), steel, false)
	box(g, Vector3(2.5, 0.45, -1.2), Vector3(1.0, 0.3, 2.2), mat(Color(0.3, 0.35, 0.25), 1.0))     # lit de camp
	cyl(g, Vector3(2.6, 0.55, 1.6), 0.4, 0.9, mat(Color(0.1, 0.1, 0.1), 0.6, 0.6))                 # poêle
	cyl(g, Vector3(2.6, 2.4, 1.6), 0.1, 3.0, mat(Color(0.1, 0.1, 0.1), 0.6, 0.6), false)
	var lantern := OmniLight3D.new()
	lantern.light_color = Color(1.0, 0.75, 0.45)
	lantern.light_energy = 1.0
	lantern.omni_range = 7.0
	lantern.position = Vector3(0, 2.2, 0)
	g.add_child(lantern)
	box(g, Vector3(0, 2.35, 0), Vector3(0.14, 0.2, 0.14), mat(Color(1.0, 0.8, 0.4), 0.5, 0.0, 2.5), false)
	# Dehors : corde de bois, bûche et hache, rond de feu
	for k in range(4):
		for j in range(3):
			cyl(g, Vector3(-w * 0.5 - 0.7, 0.2 + j * 0.34, -1.8 + k * 0.5), 0.17, 1.1, logs, false, -1.0, Vector3(0, 0, PI * 0.5))
	cyl(g, Vector3(-w * 0.5 - 2.6, 0.3, 2.0), 0.35, 0.6, logs)
	cyl(g, Vector3(5.5, 0.1, 6.0), 0.8, 0.2, mat(Color(0.3, 0.3, 0.3), 1.0), false)
	if index % 2 == 0:
		_watchtower(to_world(g, Vector3(-9, 0, -7)))
	# Sentier de terre jusqu'à la route
	var door := to_world(g, Vector3(0, 0, d * 0.5 + 3.0))
	var nearest := nearest_road_point(door)
	_strip(door, nearest, 1.6, mat(Color(0.3, 0.24, 0.16), 1.0), 0.015)
	trails.append([door, nearest])
	# Endroits utiles au jeu
	cabin_benches.append(to_world(g, Vector3(-1.2, 1.25, -d * 0.5 + 0.6)))
	cabin_yards.append(to_world(g, Vector3(-w * 0.5 - 2.6, 0.9, 3.6)))
	if index == 0:
		weapon_spots.insert(0, to_world(g, Vector3(1.0, 1.15, -d * 0.5 + 1.0)))   # la carabine de chasse
	survivor_sites.append(to_world(g, Vector3(1.5, 1, d * 0.5 + 7.0)))
	_crate(to_world(g, Vector3(-3.5, 0, d * 0.5 + 3.0)), yaw + 0.4, "ravitaillement" if index % 2 == 0 else "munitions")


func _watchtower(pos: Vector3) -> void:
	# Mirador de chasse
	var wood := mat(Color(0.4, 0.28, 0.16), 0.95)
	var g := group(pos, 0.0)
	for sx in [-0.9, 0.9]:
		for sz in [-0.9, 0.9]:
			var x: float = sx
			var z: float = sz
			box(g, Vector3(x, 2.0, z), Vector3(0.14, 4.0, 0.14), wood)
	box(g, Vector3(0, 4.0, 0), Vector3(2.2, 0.12, 2.2), wood, false)
	box(g, Vector3(0, 4.7, -1.05), Vector3(2.2, 1.2, 0.08), wood, false)
	box(g, Vector3(-1.05, 4.7, 0), Vector3(0.08, 1.2, 2.2), wood, false)
	box(g, Vector3(1.05, 4.7, 0), Vector3(0.08, 1.2, 2.2), wood, false)
	box(g, Vector3(0, 5.9, 0), Vector3(2.6, 0.08, 2.6), wood, false)
	for k in range(8):
		box(g, Vector3(0, 0.45 + k * 0.45, 0.98), Vector3(0.7, 0.06, 0.06), wood, false)


# ---------------------------------------------------------------- champs, forêt, poteaux, montagnes

var field_rects: Array[Rect2] = []

func _fields() -> void:
	var rail := mat(Color(0.45, 0.36, 0.26), 0.95)
	var hay := mat(Color(0.78, 0.66, 0.32), 1.0)
	var crop := mat(Color(0.5, 0.48, 0.22), 1.0)
	var spots := [Rect2(40, -40, 70, 55), Rect2(-120, -30, 70, 50), Rect2(80, -500, 70, 60), Rect2(-110, -470, 80, 60), Rect2(30, -900, 80, 50), Rect2(-130, -1040, 90, 70)]
	for r in spots:
		var rect: Rect2 = r
		field_rects.append(rect.grow(4.0))
		var c := Vector3(rect.position.x + rect.size.x * 0.5, 0, rect.position.y + rect.size.y * 0.5)
		box(self, c + Vector3(0, 0.01, 0), Vector3(rect.size.x, 0.02, rect.size.y), crop, false)
		# Clôture de perches
		for y in [0.5, 1.0]:
			var fy: float = y
			box(self, c + Vector3(0, fy, rect.size.y * 0.5), Vector3(rect.size.x, 0.08, 0.08), rail, false)
			box(self, c + Vector3(0, fy, -rect.size.y * 0.5), Vector3(rect.size.x, 0.08, 0.08), rail, false)
			box(self, c + Vector3(rect.size.x * 0.5, fy, 0), Vector3(0.08, 0.08, rect.size.y), rail, false)
			box(self, c + Vector3(-rect.size.x * 0.5, fy, 0), Vector3(0.08, 0.08, rect.size.y), rail, false)
		for k in range(6):
			cyl(self, c + Vector3(rng.randf_range(-0.4, 0.4) * rect.size.x, 0.8, rng.randf_range(-0.4, 0.4) * rect.size.y), 0.8, 1.5, hay, true, -1.0, Vector3(0, rng.randf() * 3.0, PI * 0.5))


func _is_clear(p: Vector3) -> bool:
	# Vrai si un arbre peut pousser ici (pas sur la route, un village, un chalet, un champ, le camp)
	if road_distance(p) < 9.0:
		return false
	if p.z > 18.0 and absf(p.x) < 24.0:
		return false
	if p.z > 26.0 and p.x > 0.0 and p.x < 40.0:   # l'hôpital de campagne
		return false
	if absf(p.z - RIVER_Z) < 12.0:
		return false
	for v in VILLAGES:
		var c: Vector3 = v["center"]
		if absf(p.x - c.x) < 58.0 and absf(p.z - c.z) < 62.0:
			return false
	for cl in clearings:
		if (cl[0] as Vector3).distance_to(p) < float(cl[1]):
			return false
	for tr in trails:
		if _segment_distance(p, tr[0], tr[1]) < 3.0:
			return false
	for r in field_rects:
		if (r as Rect2).has_point(Vector2(p.x, p.z)):
			return false
	return true


func _grass_ok(p: Vector3) -> bool:
	# Vrai si l'herbe haute peut pousser ici : ni route, ni sentier, ni dans un chalet
	if road_distance(p) < 7.0:
		return false
	for tr in trails:
		if _segment_distance(p, tr[0], tr[1]) < 1.8:
			return false
	for cabin in CABINS:
		if (cabin["pos"] as Vector3).distance_to(p) < 7.5:
			return false
	return true


func _hidden_cabin() -> void:
	# "secret" : la carte au laser ne le montre pas tant qu'on ne l'a pas trouvé
	hidden_cabin = Chalet.new()
	hidden_cabin.position = HIDDEN_CABIN
	add_child(hidden_cabin)
	places.append({"name": "Chalet caché des montagnes", "type": "repere", "pos": HIDDEN_CABIN, "secret": true})


func _hamlet() -> void:
	# Sept maisons bâties dans des buttes de gazon, autour d'un puits (plan et modèles de l'autre Claude)
	places.append({"name": "Les Buttes-Vertes", "type": "repere", "pos": HAMLET})
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/batiments/hameau_buttes.json"))
	var house := load("res://assets/batiments/maison_butte.glb") as PackedScene
	for m in plan["maisons"]:
		var g := group(HAMLET + Chalet._vec(m["position"]), deg_to_rad(float(m["rotation_y_degres"])))
		var big := float(m["grosseur"])
		var model := house.instantiate() as Node3D
		model.scale = Vector3.ONE * big
		g.add_child(model)
		_solid_boxes(g, plan["maison"]["collisions"], big)
		var lantern := OmniLight3D.new()
		lantern.position = Chalet._vec(plan["maison"]["reperes"]["lumiere_porte"]) * big + Vector3(0, 0, 0.4)
		lantern.light_color = Color(1.0, 0.75, 0.4)
		lantern.omni_range = 6.0
		lantern.distance_fade_enabled = true
		lantern.distance_fade_begin = 70.0
		g.add_child(lantern)
	var well := group(HAMLET, 0.0)
	well.add_child((load("res://assets/batiments/puits_hameau.glb") as PackedScene).instantiate())
	_solid_boxes(well, plan["puits"]["collisions"], 1.0)


func _solid_boxes(g: Node3D, list: Array, big: float) -> void:
	var body := StaticBody3D.new()
	g.add_child(body)
	for c in list:
		var shape := BoxShape3D.new()
		shape.size = Chalet._vec(c["taille"]) * big
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = Chalet._vec(c["centre"]) * big
		body.add_child(cs)


func _undergrowth() -> void:
	# Herbe haute et roches autour des chalets (modèles de l'autre Claude)
	var own := RandomNumberGenerator.new()   # à part, pour ne pas changer le reste du monde
	own.seed = 540
	for i in range(CABINS.size()):
		var center: Vector3 = CABINS[i]["pos"]
		Decor.touffes(self, center, 26.0, 700, i + 1, _grass_ok)
		for k in range(4):
			var a := own.randf() * TAU
			var p := center + Vector3(cos(a), 0, sin(a)) * own.randf_range(11.0, 20.0)
			var mesh: Mesh = Decor.forme(["roche_a", "roche_b", "roche_c"][k % 3])
			if mesh == null or not _grass_ok(p):
				continue
			var rock := MeshInstance3D.new()
			rock.mesh = mesh
			rock.position = p
			rock.rotation.y = own.randf() * TAU
			add_child(rock)
			var body := StaticBody3D.new()
			var cs := CollisionShape3D.new()
			cs.shape = mesh.create_convex_shape()
			body.add_child(cs)
			rock.add_child(body)


func _forest() -> void:
	# Des centaines de sapins, dessinés d'un seul coup pour rester fluide
	var spots: Array[Transform3D] = []
	var shapes: Array = []      # tronc solide de chaque sapin (null hors du pays)
	var trunks := StaticBody3D.new()
	add_child(trunks)
	for attempt in range(13000):
		var p := Vector3(rng.randf_range(MIN_X - 60.0, MAX_X + 60.0), 0, rng.randf_range(MIN_Z - 60.0, MAX_Z + 50.0))
		if not _is_clear(p):
			continue
		var s := rng.randf_range(0.7, 1.6)
		var kept := true
		for late in LATE_CLEAR:
			if (late[0] as Vector3).distance_to(p) < float(late[1]):
				kept = false
		if not kept:
			continue
		spots.append(Transform3D(Basis.from_scale(Vector3(s, s, s)), p))
		shapes.append(null)
		if p.x > MIN_X and p.x < MAX_X and p.z > MIN_Z and p.z < MAX_Z:
			var cs := CollisionShape3D.new()
			var shape := CylinderShape3D.new()
			shape.radius = 0.3 * s
			shape.height = 4.0
			cs.shape = shape
			cs.position = p + Vector3(0, 2.0, 0)
			trunks.add_child(cs)
			shapes[-1] = cs
	var drawn: Array = Decor.sapins(self, spots)
	for i in range(spots.size()):
		if shapes[i] != null:
			trees.append({"pos": spots[i].origin, "size": spots[i].basis.get_scale().x, "yaw": drawn[i][3],
				"sort": drawn[i][0], "mm": drawn[i][1], "index": drawn[i][2], "shape": shapes[i]})


func _poles() -> void:
	# Poteaux électriques de bois le long des routes
	var wood := mat(Color(0.3, 0.22, 0.14), 0.95)
	for road in ROADS:
		var pts: Array = road
		for i in range(pts.size() - 1):
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var dir := (b - a).normalized()
			var side := dir.cross(Vector3.UP) * 6.5
			var count := int(a.distance_to(b) / 40.0)
			for k in range(1, count):
				var p := a + dir * (k * 40.0) + side
				if village_at(p) != "" or absf(p.z - RIVER_Z) < 16.0:
					continue
				cyl(self, p + Vector3(0, 4.5, 0), 0.13, 9.0, wood)
				box(self, p + Vector3(0, 8.4, 0), Vector3(0.1, 0.1, 2.2), wood, false, Vector3(0, atan2(dir.x, dir.z) + PI * 0.5, 0))


func _mountains() -> void:
	# Les montagnes au loin, tout autour
	var rock := mat(Color(0.12, 0.2, 0.16), 1.0)
	for k in range(22):
		var z := lerpf(MAX_Z + 150.0, MIN_Z - 250.0, k / 21.0)
		for sx in [-1.0, 1.0]:
			var side: float = sx
			var hgt := rng.randf_range(70.0, 150.0)
			var m := cyl(self, Vector3(side * rng.randf_range(820.0, 980.0), hgt * 0.5 - 2.0, z + rng.randf_range(-40.0, 40.0)), rng.randf_range(140.0, 220.0), hgt, rock, false, 0.0)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in range(5):
		var hgt2 := rng.randf_range(90.0, 170.0)
		cyl(self, Vector3(-800.0 + k * 400.0, hgt2 * 0.5 - 2.0, MIN_Z - 380.0), rng.randf_range(160.0, 240.0), hgt2, rock, false, 0.0)


# ---------------------------------------------------------------- monde ouvert : choses à découvrir

func _scatter() -> void:
	# Remplit la forêt : sur un quadrillage, chaque case reçoit un lieu différent
	# (coffre, camp ennemi, chalet, repère, lac), pour ne jamais avoir l'impression de tourner en rond.
	var kinds := ["coffre", "camp", "chalet", "repere", "lac", "coffre", "camp", "chalet", "repere", "coffre"]
	var n := 0
	var gz := -40.0
	while gz > MIN_Z + 40.0:
		var gx := MIN_X + 70.0
		while gx < MAX_X - 40.0:
			var p := Vector3(gx + rng.randf_range(-26.0, 26.0), 0, gz + rng.randf_range(-26.0, 26.0))
			gx += 108.0
			if not _site_free(p):
				continue
			var kind: String = kinds[n % kinds.size()]
			n += 1
			if kind == "repere" and landmark_count >= 6:
				kind = "coffre"
			if kind == "lac" and lake_count >= 4:
				kind = "camp"
			match kind:
				"coffre":
					_chest_site(p)
				"camp":
					_enemy_camp(p)
				"chalet":
					_build_cabin(p, rng.randf_range(-PI, PI))
				"repere":
					_landmark(p)
				"lac":
					_lake(p)
		gz -= 108.0


func _site_free(p: Vector3) -> bool:
	if p.x < MIN_X + 45.0 or p.x > MAX_X - 45.0 or p.z < MIN_Z + 45.0:
		return false
	if road_distance(p) < 28.0 or absf(p.z - RIVER_Z) < 45.0:
		return false
	if p.z > -20.0 and absf(p.x) < 90.0:
		return false
	for v in VILLAGES:
		var c: Vector3 = v["center"]
		if absf(p.x - c.x) < 95.0 and absf(p.z - c.z) < 100.0:
			return false
	for cl in clearings:
		if (cl[0] as Vector3).distance_to(p) < 62.0:
			return false
	for r in field_rects:
		if (r as Rect2).grow(25.0).has_point(Vector2(p.x, p.z)):
			return false
	return true


func _chest(pos: Vector3, yaw: float) -> void:
	# Un coffre de bois cerclé de fer : pièces, peintures, chargeurs
	chests.append({"pos": pos + Vector3(0, 0.9, 0), "model": _container("coffre", pos, yaw)})


func _container(file: String, pos: Vector3, yaw: float) -> Node3D:
	# Coffre ou caisse en 3D (faits par l'autre Claude) : animations « ouvrir » et « fermer »
	var model := (load("res://assets/objets/%s.glb" % file) as PackedScene).instantiate() as Node3D
	model.position = pos
	model.rotation.y = yaw
	add_child(model)
	# Certains fichiers sont ouverts au repos : on part toujours du début de « ouvrir » (fermé)
	var anim := model.get_node("AnimationPlayer") as AnimationPlayer
	anim.play("ouvrir")
	anim.seek(0.0, true)
	anim.stop(true)
	for m in model.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).visibility_range_end = 110.0
	box(model, Vector3(0, 0.25, 0), Vector3(0.8, 0.5, 0.5), mat(Color.WHITE)).visible = false   # pour ne pas passer à travers
	return model


func open_container(model: Node3D, item: Node3D, at_once: bool) -> void:
	# Ouvre le couvercle. L'objet trouvé (item) sort, monte en tournant, puis disparaît.
	var anim := model.get_node("AnimationPlayer") as AnimationPlayer
	anim.play("ouvrir")
	var shine := model.find_child("lueur", true, false) as Node3D
	if at_once:
		shine.visible = false
		anim.seek(anim.get_animation("ouvrir").length, true)   # déjà vidé dans la sauvegarde
		return
	var inside := model.find_child("contenu", true, false) as Node3D
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.82, 0.45)
	glow.omni_range = 3.0
	glow.light_energy = 0.0
	inside.add_child(glow)
	var light := glow.create_tween()
	light.tween_interval(0.35)
	light.tween_property(glow, "light_energy", 0.7, 0.6)
	light.tween_interval(2.2)
	light.tween_property(glow, "light_energy", 0.0, 0.8)
	light.tween_callback(glow.queue_free)
	light.tween_callback(shine.hide)   # plus de lueur : on voit que c'est vide
	if item == null:
		return
	inside.add_child(item)
	item.visible = false
	item.scale = Vector3.ONE * 0.05
	var rise := item.create_tween()
	rise.tween_interval(0.8)
	rise.tween_callback(item.show)
	rise.tween_property(item, "position:y", 0.62, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	rise.parallel().tween_property(item, "scale", Vector3.ONE, 0.6)
	rise.parallel().tween_property(item, "rotation:y", TAU, 2.6)
	rise.tween_property(item, "scale", Vector3.ONE * 0.02, 0.35)
	rise.tween_callback(item.queue_free)


func refuse_container(model: Node3D) -> void:
	# On n'en a pas besoin : le couvercle s'entrouvre et se referme
	var anim := model.get_node("AnimationPlayer") as AnimationPlayer
	if anim.is_playing():
		return
	anim.play("ouvrir")
	await get_tree().create_timer(0.6).timeout
	if is_instance_valid(anim):
		anim.play_backwards("ouvrir")


func _chest_site(p: Vector3) -> void:
	# Campement abandonné : abri de toile, rond de feu, et un coffre
	clearings.append([p, 11.0])
	places.append({"name": "Campement abandonné", "type": "coffre", "pos": p})
	var yaw := rng.randf_range(-PI, PI)
	var g := group(p, yaw)
	var tarps := [Color(0.2, 0.35, 0.5), Color(0.6, 0.35, 0.15), Color(0.3, 0.33, 0.22)]
	var tarp := mat(tarps[rng.randi_range(0, 2)], 1.0)
	var wood := mat(Color(0.4, 0.28, 0.16), 0.95)
	box(g, Vector3(0, 1.5, -1.2), Vector3(3.6, 0.05, 3.0), tarp, false, Vector3(0.5, 0, 0))
	for sx in [-1.7, 1.7]:
		var x: float = sx
		box(g, Vector3(x, 1.1, 0.1), Vector3(0.08, 2.2, 0.08), wood, false)
		box(g, Vector3(x, 0.4, -2.5), Vector3(0.08, 0.8, 0.08), wood, false)
	cyl(g, Vector3(0, 0.1, 3.0), 0.7, 0.2, mat(Color(0.3, 0.3, 0.3), 1.0), false)
	box(g, Vector3(2.4, 0.25, 1.5), Vector3(0.7, 0.5, 1.9), mat(Color(0.3, 0.35, 0.25), 1.0), false)   # sac de couchage
	_chest(to_world(g, Vector3(0, 0, -1.4)), yaw)


func _enemy_camp(p: Vector3) -> void:
	# Camp des soldats qui veulent voler le pays : tentes noires, caisses, drapeau rouge
	clearings.append([p, 17.0])
	var letters := ["Alpha", "Bravo", "Charlie", "Delta", "Écho", "Foxtrot", "Golf", "Hôtel", "India", "Juliette", "Kilo", "Lima", "Mike", "Novembre"]
	places.append({"name": "Camp ennemi " + letters[enemy_camps.size() % letters.size()], "type": "camp", "pos": p})
	var black := mat(Color(0.08, 0.08, 0.1), 0.9)
	var crate := mat(Color(0.2, 0.22, 0.18), 0.8, 0.2)
	var steel := mat(Color(0.2, 0.2, 0.22), 0.5, 0.8)
	var g := group(p, rng.randf_range(-PI, PI))
	for k in range(3):
		var ang := k * TAU / 3.0
		var t := Vector3(cos(ang) * 8.0, 0, sin(ang) * 8.0)
		var tent := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(4.0, 2.4, 5.0)
		prism.material = black
		tent.mesh = prism
		tent.position = t + Vector3(0, 1.2, 0)
		tent.rotation.y = -ang
		g.add_child(tent)
		box(g, t * 0.45 + Vector3(0, 0.4, 0), Vector3(1.2, 0.8, 0.9), crate)
		box(g, t * 0.45 + Vector3(0.2, 1.05, 0), Vector3(0.9, 0.5, 0.7), crate, false)
	for k in range(5):
		var a2 := k * TAU / 5.0 + 0.6
		box(g, Vector3(cos(a2) * 13.0, 0.5, sin(a2) * 13.0), Vector3(3.6, 1.0, 0.7), mat(Color(0.62, 0.55, 0.4), 1.0), true, Vector3(0, -a2 + PI * 0.5, 0))
	cyl(g, Vector3(0, 5.0, 0), 0.08, 10.0, steel)
	var flag := box(g, Vector3(1.0, 9.2, 0), Vector3(2.0, 1.2, 0.04), mat(Color(0.9, 0.05, 0.05), 0.7, 0.0, 1.5), false)
	_crate(to_world(g, Vector3(3.5, 0, 3.5)), 0.5, "munitions")
	_crate(to_world(g, Vector3(-3.5, 0, 3.0)), -0.4, "ravitaillement")
	enemy_camps.append({"pos": p, "flag": flag})


func camp_cleared(index: int) -> void:
	# Camp détruit : le drapeau rouge devient bleu
	var flag := enemy_camps[index]["flag"] as MeshInstance3D
	var bm := BoxMesh.new()
	bm.size = Vector3(2.0, 1.2, 0.04)
	bm.material = mat(Color(0.15, 0.35, 0.9), 0.7, 0.0, 1.2)
	flag.mesh = bm


func open_chest(index: int, item: Node3D = null, at_once: bool = false) -> void:
	open_container(chests[index]["model"], item, at_once)


func _lake(p: Vector3) -> void:
	var names := ["Lac Miroir", "Lac à la Truite", "Lac des Brumes", "Lac Rond"]
	var radius := rng.randf_range(24.0, 34.0)
	clearings.append([p, radius + 6.0])
	places.append({"name": names[lake_count % names.size()], "type": "lac", "pos": p})
	lake_count += 1
	cyl(self, p + Vector3(0, 0.012, 0), radius + 2.5, 0.02, mat(Color(0.3, 0.26, 0.18), 1.0), false)
	cyl(self, p + Vector3(0, 0.03, 0), radius, 0.02, mat(Color(0.1, 0.25, 0.35), 0.15, 0.3), false)
	# Quai de bois et chaloupe
	var wood := mat(Color(0.45, 0.35, 0.25), 0.9)
	var g := group(p + Vector3(radius - 4.0, 0, 0), 0.0)
	box(g, Vector3(0, 0.3, 0), Vector3(9.0, 0.12, 1.6), wood, false)
	for k in range(4):
		box(g, Vector3(-3.6 + k * 2.4, 0.15, 0.7), Vector3(0.14, 0.5, 0.14), wood, false)
	box(g, Vector3(-3.0, 0.25, 2.2), Vector3(3.0, 0.4, 1.2), mat(Color(0.2, 0.45, 0.3), 0.6), false)
	box(g, Vector3(-3.0, 0.42, 2.2), Vector3(2.6, 0.1, 0.9), mat(Color(0.1, 0.12, 0.1), 0.9), false)


func _landmark(p: Vector3) -> void:
	# Repères uniques, visibles de loin, pour s'orienter
	var steel := mat(Color(0.55, 0.57, 0.6), 0.5, 0.7)
	var red := mat(Color(1.0, 0.1, 0.05), 0.5, 0.0, 5.0)
	var wood := mat(Color(0.4, 0.28, 0.16), 0.95)
	var g := group(p, rng.randf_range(-PI, PI))
	var which := landmark_count
	landmark_count += 1
	clearings.append([p, 15.0])
	match which:
		0:
			places.append({"name": "Tour radio", "type": "repere", "pos": p})
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var lx: float = sx
					var lz: float = sz
					box(g, Vector3(lx * 1.1, 24, lz * 1.1), Vector3(0.18, 48, 0.18), steel, true, Vector3(lz * 0.02, 0, -lx * 0.02))
			for k in range(9):
				var w := 2.3 - k * 0.19
				box(g, Vector3(0, 4.0 + k * 5.0, 0), Vector3(w, 0.1, w), steel, false)
			cyl(g, Vector3(0, 51, 0), 0.06, 6.0, steel, false)
			box(g, Vector3(0, 54.2, 0), Vector3(0.7, 0.7, 0.7), red, false)
			box(g, Vector3(5, 1.3, 2), Vector3(3.0, 2.6, 2.4), mat(Color(0.7, 0.7, 0.68), 0.9))
		1:
			places.append({"name": "Tour à feu", "type": "repere", "pos": p})
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var fx: float = sx
					var fz: float = sz
					box(g, Vector3(fx * 1.6, 9, fz * 1.6), Vector3(0.22, 18, 0.22), wood)
			for k in range(4):
				box(g, Vector3(0, 3.5 + k * 4.0, 0), Vector3(3.4, 0.12, 3.4), wood, false)
			box(g, Vector3(0, 19.5, 0), Vector3(4.2, 2.6, 4.2), mat(Color(0.85, 0.85, 0.8), 0.9), false)
			roof(g, Vector3(0, 21.6, 0), Vector3(5.0, 1.6, 5.0), mat(Color(0.5, 0.14, 0.12), 0.5, 0.5), false)
		2:
			places.append({"name": "Rocher du Géant", "type": "repere", "pos": p})
			var rock := mat(Color(0.42, 0.42, 0.4), 1.0)
			box(g, Vector3(0, 5, 0), Vector3(9, 10, 7), rock, true, Vector3(0.1, 0.4, 0.12))
			box(g, Vector3(5, 3, 2), Vector3(6, 6, 5), rock, true, Vector3(0.2, 1.0, 0.1))
			box(g, Vector3(-4, 2, -3), Vector3(5, 4, 5), rock, true, Vector3(0.1, 0.7, 0.2))
			box(g, Vector3(1, 11, 0), Vector3(5, 3, 4), rock, false, Vector3(0.3, 0.2, 0.25))
		3:
			places.append({"name": "Hélicoptère écrasé", "type": "repere", "pos": p})
			var olive := mat(Color(0.22, 0.27, 0.18), 0.7, 0.3)
			cyl(g, Vector3(0, 0.02, 0), 8.0, 0.02, mat(Color(0.08, 0.08, 0.07), 1.0), false)
			box(g, Vector3(0, 1.3, 0), Vector3(2.4, 2.2, 5.5), olive, true, Vector3(0, 0, 0.25))
			box(g, Vector3(0.6, 1.9, -5.5), Vector3(0.6, 0.6, 6.0), olive, true, Vector3(0.12, 0.1, 0))
			box(g, Vector3(1.2, 3.0, -8.3), Vector3(0.12, 2.2, 0.9), olive, false)
			box(g, Vector3(0, 2.2, 2.9), Vector3(2.0, 1.2, 0.3), mat(Color(0.08, 0.1, 0.12), 0.2, 0.6), false, Vector3(0, 0, 0.25))
			box(g, Vector3(-2.0, 2.6, 0.5), Vector3(7.5, 0.06, 0.4), steel, false, Vector3(0, 0.5, -0.3))
			box(g, Vector3(2.5, 0.2, 3.5), Vector3(6.0, 0.06, 0.4), steel, false, Vector3(0, -0.8, 0))
		4:
			places.append({"name": "Vieille scierie", "type": "repere", "pos": p})
			for sx in [-5.0, 5.0]:
				for k in range(3):
					var px: float = sx
					box(g, Vector3(px, 2.2, -6.0 + k * 6.0), Vector3(0.3, 4.4, 0.3), wood)
			roof(g, Vector3(0, 5.6, 0), Vector3(12, 2.6, 15), mat(Color(0.45, 0.3, 0.2), 0.6, 0.4), false)
			box(g, Vector3(0, 0.9, 0), Vector3(1.4, 0.2, 8.0), wood)
			cyl(g, Vector3(0, 1.4, 1.0), 0.9, 0.06, steel, false, -1.0, Vector3(0, 0, PI * 0.5))
			for k in range(6):
				cyl(g, Vector3(9.0, 0.4 + (k / 3) * 0.75, -2.0 + (k % 3) * 0.85), 0.38, 7.0, wood, k < 3, -1.0, Vector3(PI * 0.5, 0, 0))
		_:
			places.append({"name": "Croix du Mont", "type": "repere", "pos": p})
			var white := mat(Color(0.95, 0.95, 0.9), 0.6, 0.0, 1.2)
			cyl(g, Vector3(0, 1.0, 0), 6.0, 2.0, mat(Color(0.42, 0.42, 0.4), 1.0), true, 4.0)
			box(g, Vector3(0, 10.0, 0), Vector3(0.8, 16.0, 0.8), white)
			box(g, Vector3(0, 13.5, 0), Vector3(7.0, 0.8, 0.8), white, false)


func _crate(pos: Vector3, yaw: float, kind: String) -> void:
	# Ravitaillement : caisse blanche à croix rouge (santé, énergie, magie).
	# Munitions : caisse de métal vert à bande jaune (remplit tous les chargeurs).
	crates.append({"pos": pos + Vector3(0, 0.9, 0), "kind": kind, "model": _container("caisse_" + kind, pos, yaw)})


func open_crate(index: int, item: Node3D = null, at_once: bool = false) -> void:
	open_container(crates[index]["model"], item, at_once)


func _road_crates() -> void:
	# Le long des routes, entre les villages : une caisse tous les 140 m environ, une sorte puis l'autre
	var n := 0
	for road in ROADS:
		var pts: Array = road
		for i in range(pts.size() - 1):
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var dir := (b - a).normalized()
			var side := dir.cross(Vector3.UP) * -5.6
			var count := int(a.distance_to(b) / 140.0)
			for k in range(1, count + 1):
				var p := a + dir * (k * 140.0 - 70.0) + side
				if village_at(p) != "" or absf(p.z - RIVER_Z) < 20.0:
					continue
				_crate(p, atan2(dir.x, dir.z), "munitions" if n % 2 == 0 else "ravitaillement")
				n += 1


func _early_survivors() -> void:
	# Plus de survivants au début : autour du Camp 54 et de Sainte-Aurore.
	# Ajoutés à la fin de la liste pour ne pas changer les numéros des autres.
	for q in [Vector3(22, 1, 8), Vector3(-26, 1, -6), Vector3(-42, 1, -52), Vector3(44, 1, -70),
			Vector3(-38, 1, -112), Vector3(36, 1, -128), Vector3(14, 1, -168), Vector3(-20, 1, -190)]:
		survivor_sites.append(q as Vector3)


func _alarm_post(pos: Vector3) -> void:
	# La sirène du village : poteau, pavillons et gyrophare. Le téléphone qui la déclenche
	# est dans la maison d'à côté ; un fil relie les deux.
	var steel := mat(Color(0.35, 0.36, 0.38), 0.5, 0.7)
	var g := group(pos, 0.0)
	cyl(g, Vector3(0, 3.0, 0), 0.09, 6.0, steel)
	for sx in [-1.0, 1.0]:
		var x: float = sx
		cyl(g, Vector3(x * 0.35, 5.7, 0), 0.26, 0.5, mat(Color(0.75, 0.72, 0.6), 0.5, 0.5), false, 0.08, Vector3(0, 0, x * PI * 0.5))
	var lamp := box(g, Vector3(0, 6.2, 0), Vector3(0.28, 0.28, 0.28), mat(Color(0.35, 0.05, 0.05), 0.4), false)
	var from := pos + Vector3(0, 5.2, 0)
	var to := phone_way[0].lerp(phone_way[1], 0.34) + Vector3(0, 3.1, 0)
	var wire := box(self, (from + to) * 0.5, Vector3(0.03, 0.03, from.distance_to(to)), mat(Color(0.04, 0.04, 0.04), 0.9), false)
	wire.look_at_from_position((from + to) * 0.5, to, Vector3.UP)
	alarms.append({"pos": pos, "lamp": lamp, "way": phone_way.duplicate()})


func _phone_room(g: Node3D, w: float, d: float, h: float, door_x: float, wall: StandardMaterial3D) -> void:
	# Maison où on peut entrer : quatre murs, une porte ouverte et, au fond, le téléphone rouge
	const T := 0.2       # épaisseur des murs
	const GAP := 0.75    # demi-largeur de la porte
	var top := 3.4
	var wood := mat(Color(0.36, 0.24, 0.15), 0.85)
	var dark := mat(Color(0.07, 0.07, 0.08), 0.5)
	var red := mat(Color(0.8, 0.06, 0.04), 0.35)
	var z := d * 0.5 - T * 0.5
	for sx in [-1.0, 1.0]:
		var side: float = sx
		box(g, Vector3(side * (w - T) * 0.5, top * 0.5, 0), Vector3(T, top, d), wall)
		var edge := door_x + side * GAP
		var wide := w * 0.5 - side * edge
		box(g, Vector3(edge + side * wide * 0.5, top * 0.5, z), Vector3(wide, top, T), wall)
		box(g, Vector3(edge, 1.15, z), Vector3(0.1, 2.3, T + 0.08), wood, false)
		_window(g, Vector3(side * (w * 0.5 - T - 0.03), 2.0, 0), -side * PI * 0.5, false)
	box(g, Vector3(0, top * 0.5, -z), Vector3(w, top, T), wall)
	box(g, Vector3(door_x, 2.85, z), Vector3(GAP * 2.0, 1.1, T), wall)
	box(g, Vector3(0, 0.02, 0), Vector3(w - T, 0.06, d - T), wood, false)
	box(g, Vector3(0, top - 0.05, 0), Vector3(w, 0.1, d), mat(Color(0.8, 0.78, 0.72), 0.95))
	if h > 3.0:
		box(g, Vector3(0, top + (h - 3.0) * 0.5, 0), Vector3(w, h - 3.0, d), wall)
	# La porte, ouverte vers l'intérieur
	box(g, Vector3(door_x - GAP, 1.15, z - 0.75), Vector3(0.06, 2.2, 1.3), mat(Color(0.3, 0.16, 0.1), 0.7), false)
	# Le téléphone rouge sur sa table, au fond, juste en face de la porte
	var back := -d * 0.5 + 0.6
	box(g, Vector3(door_x, 0.78, back), Vector3(1.3, 0.07, 0.65), wood)
	for lx in [-0.55, 0.55]:
		var x: float = lx
		box(g, Vector3(door_x + x, 0.39, back), Vector3(0.07, 0.76, 0.55), wood, false)
	box(g, Vector3(door_x, 0.87, back), Vector3(0.24, 0.11, 0.22), red, false)
	cyl(g, Vector3(door_x, 0.93, back + 0.03), 0.075, 0.03, mat(Color(0.9, 0.88, 0.8), 0.4), false)
	box(g, Vector3(door_x, 1.0, back - 0.05), Vector3(0.3, 0.05, 0.06), red, false)
	for ex in [-0.13, 0.13]:
		var x2: float = ex
		box(g, Vector3(door_x + x2, 0.97, back - 0.05), Vector3(0.07, 0.07, 0.08), red, false)
	# Au mur : la consigne des soldats et la radio
	box(g, Vector3(door_x, 1.95, -d * 0.5 + T + 0.02), Vector3(1.5, 0.62, 0.03), dark, false)
	sign_text(g, Vector3(door_x, 1.95, -d * 0.5 + T + 0.05), "RENFORTS\nappeler ici", 38, Color(1.0, 0.25, 0.15))
	box(g, Vector3(door_x + 0.45, 0.93, back), Vector3(0.26, 0.24, 0.2), dark, false)
	# Deux meubles sur les côtés, hors du passage
	box(g, Vector3(-w * 0.5 + 0.75, 0.45, -0.6), Vector3(0.9, 0.9, 1.9), mat(Color(0.3, 0.34, 0.3), 0.95))
	box(g, Vector3(w * 0.5 - 0.65, 0.95, -0.8), Vector3(0.6, 1.9, 1.2), wood)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.72, 0.45)
	glow.light_energy = 1.6
	glow.omni_range = 6.0
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 45.0
	glow.distance_fade_length = 15.0
	glow.position = Vector3(door_x, 2.7, 0)
	g.add_child(glow)
	box(g, Vector3(door_x, 3.0, 0), Vector3(0.16, 0.3, 0.16), mat(Color(1.0, 0.85, 0.6), 0.4, 0.0, 2.5), false)
	# Dehors, au-dessus de la porte
	sign_text(g, Vector3(door_x, 2.62, d * 0.5 + 0.09), "TÉLÉPHONE", 44, Color(1.0, 0.3, 0.2))
	phone_way = [to_world(g, Vector3(door_x, 0, d * 0.5 + 2.6)), to_world(g, Vector3(door_x, 0, back + 1.0))]


func set_alarm(index: int, on: bool) -> void:
	var lamp := alarms[index]["lamp"] as MeshInstance3D
	var bm := BoxMesh.new()
	bm.size = Vector3(0.28, 0.28, 0.28)
	bm.material = mat(Color(1.0, 0.1, 0.05), 0.4, 0.0, 6.0) if on else mat(Color(0.35, 0.05, 0.05), 0.4)
	lamp.mesh = bm


func make_truck(pos: Vector3, yaw: float) -> Node3D:
	# Camion de transport des renforts ennemis : noir, bâche sombre, bande rouge
	var g := group(pos, yaw)
	var black := mat(Color(0.07, 0.07, 0.08), 0.6, 0.4)
	var tarp := mat(Color(0.14, 0.15, 0.13), 1.0)
	var red := mat(Color(1.0, 0.08, 0.05), 0.5, 0.0, 2.5)
	var tire := mat(Color(0.04, 0.04, 0.04), 0.9)
	box(g, Vector3(0, 0.95, 0), Vector3(2.3, 0.5, 7.0), black)
	box(g, Vector3(0, 1.9, -2.5), Vector3(2.3, 1.5, 1.9), black)
	box(g, Vector3(0, 2.1, -3.46), Vector3(1.9, 0.7, 0.04), mat(Color(0.1, 0.13, 0.16), 0.15, 0.6), false)
	box(g, Vector3(0, 2.15, 1.1), Vector3(2.4, 1.9, 4.6), tarp)
	box(g, Vector3(1.16, 1.3, 0), Vector3(0.03, 0.12, 6.8), red, false)
	box(g, Vector3(-1.16, 1.3, 0), Vector3(0.03, 0.12, 6.8), red, false)
	for hx in [-0.8, 0.8]:
		var lx: float = hx
		box(g, Vector3(lx, 1.2, -3.52), Vector3(0.3, 0.2, 0.04), mat(Color(1.0, 0.95, 0.7), 0.3, 0.0, 4.0), false)
	for sx in [-1.1, 1.1]:
		for sz in [-2.4, 1.0, 2.4]:
			var x: float = sx
			var z: float = sz
			cyl(g, Vector3(x, 0.5, z), 0.5, 0.34, tire, false, -1.0, Vector3(0, 0, PI * 0.5))
	return g
