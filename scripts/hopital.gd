extends RefCounted
# L'hôpital de campagne du Camp 54, d'après deux photos données par Alex :
# dehors, de longues tentes vert foncé reliées par un couloir, avec des croix rouges ;
# dedans, des toiles blanches, des lits, des lampes au plafond et des étagères.
# On peut entrer dans le couloir et dans les deux premières salles.

const AT := Vector3(24, 0, 44)      # milieu du couloir
const HALL_W := 3.4
const HALL_L := 24.0
const WING_W := 5.0
const WING_L := 8.0
const WINGS := [-8.0, 0.0, 8.0]     # place des salles le long du couloir
const WALL := 2.1
const RIDGE := 0.75
const DOOR := 1.7

var w: Node3D
var green: Material
var white: Material
var steel: Material
var red: Material


func build(world: Node3D) -> void:
	w = world
	green = _mat(Color(0.13, 0.17, 0.12), 0.95)
	white = _mat(Color(0.9, 0.91, 0.9), 0.9)
	steel = _mat(Color(0.62, 0.64, 0.66), 0.4, 0.6)
	for cloth in [green, white, steel]:
		(cloth as Material).set_meta("uni", true)   # toile et métal : le décor ne doit pas y mettre de planches
	red = _mat(Color(0.82, 0.06, 0.06), 0.7)
	# Dalle grise sous tout l'hôpital
	_box(w, AT + Vector3(0, 0.02, 0), Vector3(22.0, 0.04, HALL_L + 3.0), _mat(Color(0.45, 0.45, 0.44), 0.95), false)
	# Le couloir, ouvert vers la route ; deux portes vers les salles où on peut entrer
	var hall := _tent(AT, 0.0, HALL_W, HALL_L, true, [WINGS[0]])
	for z in range(-10, 12, 4):
		_lamp(hall, Vector3(0, 2.45, z), z % 8 == -2 or z % 8 == 6)
	for i in range(WINGS.size()):
		for side in [-1.0, 1.0]:
			var x: float = AT.x + float(side) * (HALL_W + WING_L) * 0.5
			var room := _tent(Vector3(x, 0, AT.z + WINGS[i]), -float(side) * -PI * 0.5, WING_W, WING_L, i == 0, [])
			_cross(room, Vector3(0, 1.15, WING_L * 0.5 + 0.045), 0.0, 0.62)
			for s2 in [-1.0, 1.0]:
				_cross(room, Vector3(float(s2) * (WING_W * 0.5 + 0.045), 1.15, 1.4), float(s2) * PI * 0.5, 0.62)
			if i == 0 and side < 0.0:
				_care_room(room)
			elif i == 0:
				_ward(room)
	# L'entrée : panneau, croix, sacs de sable
	var front := AT + Vector3(0, 0, -HALL_L * 0.5)
	_box(w, front + Vector3(0, 2.55, -0.12), Vector3(3.3, 0.5, 0.06), _mat(Color(0.93, 0.94, 0.92), 0.7), false)
	w.sign_text(w, front + Vector3(0, 2.55, -0.16), "HÔPITAL DU CAMP 54", 50, Color(0.75, 0.05, 0.05), PI)
	for side in [-1.0, 1.0]:
		for layer in range(3):
			_box(w, front + Vector3(float(side) * 2.0, 0.18 + layer * 0.3, -1.2), Vector3(0.7 - layer * 0.08, 0.3, 1.9 - layer * 0.15), _mat(Color(0.6, 0.53, 0.38), 1.0))
	# Des caisses de matériel le long du mur
	for k in range(3):
		_box(w, AT + Vector3(-3.6 - k * 1.3, 0.4, -12.2), Vector3(1.1, 0.8, 0.8), green)


func _mat(color: Color, rough: float, metal: float = 0.0, emit: float = 0.0) -> Material:
	return w.mat(color, rough, metal, emit)


func _box(parent: Node3D, pos: Vector3, size: Vector3, m: Material, solid: bool = true, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return w.box(parent, pos, size, m, solid, rot)


func _wall(g: Node3D, pos: Vector3, size: Vector3, inside: Vector3) -> void:
	# Toile vert foncé dehors, blanche dedans
	_box(g, pos, size, green)
	_box(g, pos + inside * 0.045, size - inside.abs() * 0.03, white, false)


func _tent(pos: Vector3, yaw: float, width: float, length: float, door: bool, gaps: Array) -> Node3D:
	# Une grande tente droite. La porte est du côté -Z. « gaps » : ouvertures des deux côtés.
	var g: Node3D = w.group(pos, yaw)
	_box(g, Vector3(0, 0.05, 0), Vector3(width - 0.1, 0.02, length), _mat(Color(0.2, 0.21, 0.22), 0.8), false)
	# Murs de côté, coupés aux ouvertures
	var cuts: Array = [-length * 0.5]
	for gap in gaps:
		cuts.append(float(gap) - DOOR * 0.5)
		cuts.append(float(gap) + DOOR * 0.5)
	cuts.append(length * 0.5)
	for side in [-1.0, 1.0]:
		var x: float = side * width * 0.5
		for k in range(0, cuts.size(), 2):
			var a: float = cuts[k]
			var b: float = cuts[k + 1]
			_wall(g, Vector3(x, WALL * 0.5, (a + b) * 0.5), Vector3(0.06, WALL, b - a), Vector3(-side, 0, 0))
		# Montants de métal
		var n := int(length / 2.0)
		for k in range(n + 1):
			var pz := -length * 0.5 + 0.1 + k * (length - 0.2) / n
			var free := true
			for gap in gaps:
				if absf(pz - float(gap)) < DOOR * 0.5:
					free = false
			if free:
				_box(g, Vector3(x - side * 0.09, WALL * 0.5, pz), Vector3(0.045, WALL, 0.045), steel, false)
		# Toit en pente : vert dessus, blanc dessous
		var slope := Vector2(width * 0.5 + 0.12, RIDGE).length()
		var lean: float = -side * atan2(RIDGE, width * 0.5 + 0.12)
		var roof_at := Vector3(side * (width * 0.25 + 0.05), WALL + RIDGE * 0.5, 0)
		_box(g, roof_at, Vector3(slope, 0.05, length + 0.1), green, true, Vector3(0, 0, lean))
		_box(g, roof_at - Vector3(0, 0.05, 0), Vector3(slope - 0.1, 0.02, length - 0.05), white, false, Vector3(0, 0, lean))
	# Poutre claire sous le faîte (sinon on voit la toile verte entre les deux pans)
	_box(g, Vector3(0, WALL + RIDGE - 0.09, 0), Vector3(0.24, 0.03, length - 0.1), steel, false)
	# Bouts : pignon en triangle, et mur plein ou porte
	for end in [-1.0, 1.0]:
		var z: float = end * length * 0.5
		if end < 0.0 and door:
			var part := (width - DOOR) * 0.5
			for side in [-1.0, 1.0]:
				_wall(g, Vector3(float(side) * (DOOR + part) * 0.5, WALL * 0.5, z), Vector3(part, WALL, 0.06), Vector3(0, 0, 1))
		else:
			_wall(g, Vector3(0, WALL * 0.5, z), Vector3(width, WALL, 0.06), Vector3(0, 0, -end))
		for layer in [[0.0, green], [-end * 0.045, white]]:
			var gable := MeshInstance3D.new()
			var prism := PrismMesh.new()
			prism.size = Vector3(width, RIDGE, 0.05)
			prism.material = layer[1]
			gable.mesh = prism
			gable.position = Vector3(0, WALL + RIDGE * 0.5, z + float(layer[0]))
			g.add_child(gable)
	return g


func _cross(g: Node3D, pos: Vector3, yaw: float, radius: float) -> void:
	# Croix rouge sur un rond blanc
	var sign_node := Node3D.new()
	sign_node.position = pos
	sign_node.rotation.y = yaw
	g.add_child(sign_node)
	w.cyl(sign_node, Vector3.ZERO, radius, 0.02, white, false, -1.0, Vector3(PI * 0.5, 0, 0))
	_box(sign_node, Vector3(0, 0, 0.015), Vector3(radius * 1.25, radius * 0.4, 0.02), red, false)
	_box(sign_node, Vector3(0, 0, 0.015), Vector3(radius * 0.4, radius * 1.25, 0.02), red, false)


func _lamp(g: Node3D, pos: Vector3, real: bool) -> void:
	# Lampe ronde au bout d'un bras noir ; peu d'entre elles éclairent vraiment (fluidité)
	var black := _mat(Color(0.05, 0.05, 0.055), 0.5, 0.4)
	_box(g, pos + Vector3(0, 0.12, 0), Vector3(0.03, 0.24, 0.03), black, false)
	w.cyl(g, pos, 0.14, 0.07, black, false, 0.09)
	w.cyl(g, pos - Vector3(0, 0.04, 0), 0.11, 0.015, _mat(Color(1.0, 0.98, 0.92), 0.4, 0.0, 3.0), false)
	if real:
		var light := OmniLight3D.new()
		light.position = pos - Vector3(0, 0.35, 0)
		light.light_color = Color(1.0, 0.97, 0.9)
		light.light_energy = 0.7
		light.omni_range = 6.0
		light.distance_fade_enabled = true
		light.distance_fade_begin = 35.0
		g.add_child(light)


func _bed(g: Node3D, pos: Vector3, yaw: float, used: bool) -> Node3D:
	# Lit de camp : cadre de métal, toile verte, drap blanc et oreiller
	var bed := Node3D.new()
	bed.position = pos
	bed.rotation.y = yaw
	g.add_child(bed)
	for sx in [-0.34, 0.34]:
		_box(bed, Vector3(float(sx), 0.5, 0), Vector3(0.035, 0.035, 1.95), steel, false)
		for sz in [-0.8, 0.8]:
			_box(bed, Vector3(float(sx), 0.25, float(sz)), Vector3(0.03, 0.5, 0.03), steel, false)
	_box(bed, Vector3(0, 0.5, 0), Vector3(0.7, 0.05, 1.9), _mat(Color(0.25, 0.3, 0.2), 1.0))
	_box(bed, Vector3(0, 0.55, 0.15), Vector3(0.74, 0.06, 1.55), white, false)
	_box(bed, Vector3(0, 0.6, -0.75), Vector3(0.46, 0.1, 0.28), _mat(Color(0.97, 0.97, 0.96), 1.0), false)
	if used:
		_box(bed, Vector3(0, 0.6, 0.45), Vector3(0.76, 0.05, 0.9), _mat(Color(0.35, 0.4, 0.3), 1.0), false)
	return bed


func _shelf(g: Node3D, pos: Vector3, yaw: float) -> void:
	# Étagère de tiroirs gris et noirs, avec du matériel dessus
	var s := Node3D.new()
	s.position = pos
	s.rotation.y = yaw
	g.add_child(s)
	_box(s, Vector3(0, 0.55, 0), Vector3(1.1, 1.1, 0.42), _mat(Color(0.3, 0.32, 0.34), 0.6))
	for r in range(4):
		for c in range(3):
			_box(s, Vector3(-0.35 + c * 0.35, 0.17 + r * 0.26, 0.215), Vector3(0.31, 0.21, 0.02), steel if (r + c) % 2 == 0 else _mat(Color(0.12, 0.13, 0.14), 0.6), false)
	_box(s, Vector3(-0.3, 1.2, 0), Vector3(0.3, 0.2, 0.24), white, false)
	_box(s, Vector3(-0.3, 1.2, 0.123), Vector3(0.13, 0.04, 0.006), red, false)
	_box(s, Vector3(-0.3, 1.2, 0.123), Vector3(0.04, 0.13, 0.006), red, false)
	for k in range(4):
		w.cyl(s, Vector3(0.05 + k * 0.12, 1.18, 0.02), 0.035, 0.16, _mat([Color(0.5, 0.75, 0.9), Color(0.85, 0.6, 0.25), Color(0.9, 0.9, 0.9), Color(0.4, 0.7, 0.45)][k], 0.3), false)


func _care_room(g: Node3D) -> void:
	# La salle de soins de la photo : tables avec draps blancs, sac vert, étagères, lampes
	for pos in [Vector3(-1.1, 0, -0.6), Vector3(1.1, 0, 0.4), Vector3(-0.9, 0, 2.6)]:
		var at: Vector3 = pos
		for sx in [-0.34, 0.34]:
			for sz in [-0.85, 0.85]:
				_box(g, at + Vector3(float(sx), 0.42, float(sz)), Vector3(0.04, 0.84, 0.04), steel, false)
		_box(g, at + Vector3(0, 0.86, 0), Vector3(0.8, 0.06, 2.0), steel)
		_box(g, at + Vector3(0, 0.9, 0.1), Vector3(0.86, 0.03, 1.6), white, false)
		_box(g, at + Vector3(0.44, 0.72, 0.1), Vector3(0.02, 0.36, 1.6), white, false)
		_box(g, at + Vector3(-0.44, 0.76, 0.1), Vector3(0.02, 0.28, 1.6), white, false)
		_lamp(g, at + Vector3(0, 2.3, 0), at.z > 0.0 and at.z < 1.0)
	# Sac vert et matériel sur les tables
	_box(g, Vector3(1.1, 1.05, -0.2), Vector3(0.42, 0.28, 0.5), _mat(Color(0.22, 0.28, 0.16), 1.0), false)
	_box(g, Vector3(-1.1, 0.95, -0.9), Vector3(0.3, 0.06, 0.2), steel, false)
	_shelf(g, Vector3(0.9, 0, 3.6), PI)
	_shelf(g, Vector3(-0.4, 0, 3.6), PI)
	# Sacs de draps blancs contre les murs
	for spot in [Vector3(2.1, 0.22, 2.4), Vector3(-2.1, 0.22, -2.6), Vector3(2.05, 0.2, -2.7)]:
		_box(g, spot, Vector3(0.5, 0.42, 0.7), _mat(Color(0.86, 0.87, 0.88), 1.0), false, Vector3(0, 0.3, 0))
	_drip(g, Vector3(0.35, 0, 1.3))


func _ward(g: Node3D) -> void:
	# La salle des lits pour les réfugiés blessés
	for k in range(4):
		var z := -2.4 + k * 1.75
		w.hospital_beds.append(_bed(g, Vector3(-1.45, 0, z), -PI * 0.5 + PI, k % 2 == 0))
		w.hospital_beds.append(_bed(g, Vector3(1.45, 0, z), -PI * 0.5, k % 3 == 0))
	_lamp(g, Vector3(0, 2.4, -1.5), false)
	_lamp(g, Vector3(0, 2.4, 1.5), true)
	_shelf(g, Vector3(0, 0, 3.7), PI)
	_drip(g, Vector3(-0.42, 0, -1.6))
	_drip(g, Vector3(0.42, 0, 1.9))


func _drip(g: Node3D, pos: Vector3) -> void:
	# Pied à perfusion
	_box(g, pos + Vector3(0, 0.9, 0), Vector3(0.025, 1.8, 0.025), steel, false)
	_box(g, pos + Vector3(0, 0.04, 0), Vector3(0.4, 0.03, 0.04), steel, false)
	_box(g, pos + Vector3(0, 0.04, 0), Vector3(0.04, 0.03, 0.4), steel, false)
	_box(g, pos + Vector3(0.08, 1.62, 0), Vector3(0.12, 0.22, 0.04), _mat(Color(0.8, 0.9, 0.95), 0.2), false)
