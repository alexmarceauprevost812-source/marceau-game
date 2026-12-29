extends RefCounted
# Fabrique les modèles 3D des armes, pièce par pièce, à l'échelle réelle (en mètres).
# Le canon pointe vers -Z, l'origine est au niveau de la poignée.
# Chaque pièce a une matière (bois, acier, polymère...) et un « slot » de peinture :
#   slot 1 = couleur principale, slot 2 = couleur secondaire, 0 = ne change jamais.

var mats: Dictionary = {}
var cache: Dictionary = {}
var wood_tex: NoiseTexture2D


func _begin() -> Node3D:
	mats = {1: [], 2: []}
	cache = {}
	return Node3D.new()


func _wood() -> NoiseTexture2D:
	# Veines du bois : un bruit étiré, en nuances claires pour se mélanger à la couleur
	if wood_tex == null:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.03
		noise.fractal_octaves = 3
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.5, 0.5, 0.5))
		ramp.set_color(1, Color(1, 1, 1))
		wood_tex = NoiseTexture2D.new()
		wood_tex.noise = noise
		wood_tex.color_ramp = ramp
		wood_tex.width = 256
		wood_tex.height = 256
		wood_tex.seamless = true
	return wood_tex


func _material(color: Color, kind: String, slot: int, emit: float) -> StandardMaterial3D:
	var key := "%s|%s|%d|%.2f" % [color.to_html(), kind, slot, emit]
	if cache.has(key):
		return cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	match kind:
		"wood":
			m.roughness = 0.6
			m.albedo_texture = _wood()
			m.uv1_scale = Vector3(1, 7, 1)
		"steel":
			m.metallic = 0.85
			m.roughness = 0.38
		"poly":
			m.roughness = 0.82
		"gloss":
			m.metallic = 0.35
			m.roughness = 0.22
		"glass":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.05
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = Color(color.r, color.g, color.b)
		m.emission_energy_multiplier = emit
	m.set_meta("orig", color)
	if slot > 0:
		(mats[slot] as Array).append(m)
	cache[key] = m
	return m


func _add(parent: Node3D, mesh: Mesh, pos: Vector3, rot: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, kind: String = "poly", slot: int = 0, rot: Vector3 = Vector3.ZERO, emit: float = 0.0) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = _material(color, kind, slot, emit)
	return _add(parent, bm, pos, rot)


func tube(parent: Node3D, pos: Vector3, radius: float, length: float, color: Color, kind: String = "steel", slot: int = 0, emit: float = 0.0) -> MeshInstance3D:
	# Cylindre couché le long du canon
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = 18
	cm.rings = 1
	cm.material = _material(color, kind, slot, emit)
	return _add(parent, cm, pos, Vector3(PI / 2.0, 0, 0))


func _result(root: Node3D, mag: Node3D) -> Dictionary:
	return {"model": root, "mats": mats, "mag_node": mag}


# ---------------------------------------------------------------- mitraillette 1940
func build_smg() -> Dictionary:
	# Mitraillette de 1940 : un simple tube d'acier, chargeur droit sur le côté gauche,
	# manchon de canon percé, crosse squelette en tube. Tout en métal noirci.
	var r := _begin()
	var steel := Color(0.1, 0.1, 0.11)
	var worn := Color(0.2, 0.2, 0.21)
	var hole := Color(0.02, 0.02, 0.02)

	# Boîtier tubulaire, bouchon arrière, manchon percé, canon
	tube(r, Vector3(0, 0.03, -0.01), 0.019, 0.36, steel, "steel", 1)
	tube(r, Vector3(0, 0.03, 0.175), 0.021, 0.02, worn)
	tube(r, Vector3(0, 0.03, -0.25), 0.0215, 0.13, steel, "steel", 1)
	for i in range(3):
		box(r, Vector3(0.0212, 0.03, -0.215 - i * 0.032), Vector3(0.002, 0.012, 0.012), hole, "poly")
		box(r, Vector3(0, 0.0512, -0.215 - i * 0.032), Vector3(0.012, 0.002, 0.012), hole, "poly")
	tube(r, Vector3(0, 0.03, -0.365), 0.0085, 0.11, worn)

	# Fente d'armement et levier, sur le côté droit
	box(r, Vector3(0.0188, 0.036, 0.0), Vector3(0.002, 0.009, 0.2), hole, "poly")
	box(r, Vector3(0.034, 0.036, -0.06), Vector3(0.03, 0.01, 0.01), worn, "steel")

	# Logement et chargeur droit, qui sortent à l'horizontale vers la gauche
	box(r, Vector3(-0.03, 0.03, -0.16), Vector3(0.04, 0.042, 0.05), steel, "steel", 1)
	var mag := box(r, Vector3(-0.15, 0.03, -0.16), Vector3(0.2, 0.024, 0.036), worn, "steel", 2)

	# Bloc détente, pontet, détente
	box(r, Vector3(0, -0.005, 0.07), Vector3(0.03, 0.045, 0.13), steel, "steel", 1)
	box(r, Vector3(0, -0.012, -0.02), Vector3(0.028, 0.03, 0.07), steel, "steel", 1, Vector3(-0.45, 0, 0))
	box(r, Vector3(0, -0.055, 0.06), Vector3(0.008, 0.004, 0.07), worn, "steel")
	box(r, Vector3(0, -0.042, 0.026), Vector3(0.008, 0.03, 0.004), worn, "steel")
	box(r, Vector3(0, -0.042, 0.094), Vector3(0.008, 0.03, 0.004), worn, "steel")
	box(r, Vector3(0, -0.038, 0.06), Vector3(0.005, 0.022, 0.006), worn, "steel", 0, Vector3(0.3, 0, 0))

	# Crosse squelette : tube du haut, barre du bas en biais, plaque d'épaule
	tube(r, Vector3(0, 0.03, 0.33), 0.007, 0.3, steel, "steel", 2)
	box(r, Vector3(0, -0.035, 0.31), Vector3(0.012, 0.012, 0.36), steel, "steel", 2, Vector3(0.27, 0, 0))
	box(r, Vector3(0, -0.03, 0.482), Vector3(0.016, 0.16, 0.012), steel, "steel", 2)

	# Hausse à œilleton et guidon
	box(r, Vector3(0, 0.056, 0.15), Vector3(0.012, 0.022, 0.005), worn, "steel")
	box(r, Vector3(0, 0.058, -0.3), Vector3(0.004, 0.016, 0.006), worn, "steel")
	return _result(r, mag)


# ---------------------------------------------------------------- 1940
func build_1940() -> Dictionary:
	# Carabine à verrou : longue monture en bois, canon et mécanisme en acier bleui
	var r := _begin()
	var wood := Color(0.42, 0.24, 0.11)
	var steel := Color(0.13, 0.14, 0.16)

	# Monture en bois : crosse, poignée, fût, garde-main
	box(r, Vector3(0, -0.055, 0.36), Vector3(0.042, 0.125, 0.26), wood, "wood", 1, Vector3(0.12, 0, 0))
	box(r, Vector3(0, -0.035, 0.19), Vector3(0.04, 0.075, 0.14), wood, "wood", 1, Vector3(0.3, 0, 0))
	box(r, Vector3(0, -0.012, 0.06), Vector3(0.046, 0.06, 0.2), wood, "wood", 1)
	box(r, Vector3(0, -0.002, -0.31), Vector3(0.046, 0.046, 0.56), wood, "wood", 1)
	box(r, Vector3(0, 0.032, -0.34), Vector3(0.036, 0.022, 0.3), wood, "wood", 1)
	box(r, Vector3(0, -0.06, 0.485), Vector3(0.044, 0.13, 0.012), steel, "steel", 0, Vector3(0.12, 0, 0)) # plaque de couche

	# Canon, boîtier, culasse
	tube(r, Vector3(0, 0.03, -0.42), 0.0105, 0.74, steel)
	tube(r, Vector3(0, 0.032, 0.02), 0.021, 0.2, steel, "steel", 2)
	tube(r, Vector3(0, 0.032, 0.135), 0.013, 0.07, Color(0.6, 0.6, 0.62))
	box(r, Vector3(0.028, 0.022, 0.12), Vector3(0.05, 0.011, 0.011), Color(0.6, 0.6, 0.62), "steel", 0, Vector3(0, 0, -0.6))
	var knob := SphereMesh.new()
	knob.radius = 0.012
	knob.height = 0.024
	knob.material = _material(Color(0.6, 0.6, 0.62), "steel", 0, 0.0)
	_add(r, knob, Vector3(0.05, 0.006, 0.12), Vector3.ZERO)

	# Magasin fixe, pontet, détente
	var mag := box(r, Vector3(0, -0.05, -0.01), Vector3(0.034, 0.03, 0.09), steel, "steel")
	box(r, Vector3(0, -0.068, 0.085), Vector3(0.008, 0.005, 0.09), steel, "steel")
	box(r, Vector3(0, -0.055, 0.128), Vector3(0.008, 0.03, 0.005), steel, "steel")
	box(r, Vector3(0, -0.052, 0.085), Vector3(0.005, 0.026, 0.006), steel, "steel", 0, Vector3(0.3, 0, 0))

	# Embouchoirs, hausse, guidon
	box(r, Vector3(0, 0.006, -0.25), Vector3(0.052, 0.062, 0.014), steel, "steel")
	box(r, Vector3(0, 0.006, -0.56), Vector3(0.052, 0.062, 0.02), steel, "steel")
	box(r, Vector3(0, 0.05, -0.14), Vector3(0.026, 0.012, 0.05), steel, "steel")
	box(r, Vector3(-0.008, 0.062, -0.12), Vector3(0.004, 0.012, 0.004), steel, "steel")
	box(r, Vector3(0.008, 0.062, -0.12), Vector3(0.004, 0.012, 0.004), steel, "steel")
	box(r, Vector3(0, 0.045, -0.765), Vector3(0.012, 0.012, 0.03), steel, "steel")
	box(r, Vector3(0, 0.06, -0.765), Vector3(0.003, 0.018, 0.008), steel, "steel")
	return _result(r, mag)


# ---------------------------------------------------------------- 2027
func build_2027() -> Dictionary:
	# Fusil d'assaut à emprunt de gaz : boîtier en tôle, chargeur courbe, lunette.
	# Slot 1 = boîtier et capot, slot 2 = crosse, poignée, garde-main et chargeur.
	var r := _begin()
	var steel := Color(0.1, 0.1, 0.11)
	var body := Color(0.13, 0.14, 0.15)
	var furniture := Color(0.45, 0.24, 0.1)
	var bright := Color(0.55, 0.55, 0.57)

	# Boîtier, capot arrondi, bande claire sur les flancs
	box(r, Vector3(0, 0.008, 0.03), Vector3(0.036, 0.056, 0.27), body, "gloss", 1)
	box(r, Vector3(0, 0.043, 0.04), Vector3(0.03, 0.016, 0.24), body, "gloss", 1)
	box(r, Vector3(0, 0.053, 0.04), Vector3(0.02, 0.008, 0.23), body, "gloss", 1)
	box(r, Vector3(0.0185, 0.022, 0.03), Vector3(0.001, 0.005, 0.24), Color(0.92, 0.92, 0.92), "poly")
	box(r, Vector3(-0.0185, 0.022, 0.03), Vector3(0.001, 0.005, 0.24), Color(0.92, 0.92, 0.92), "poly")
	box(r, Vector3(0.019, 0.0, 0.07), Vector3(0.002, 0.012, 0.1), steel, "steel")                 # sélecteur
	box(r, Vector3(0.03, 0.03, -0.04), Vector3(0.028, 0.008, 0.012), bright, "steel")             # levier d'armement
	box(r, Vector3(0.0185, 0.03, -0.03), Vector3(0.001, 0.014, 0.07), Color(0.02, 0.02, 0.02), "steel") # fenêtre d'éjection

	# Crosse pleine et plaque de couche
	box(r, Vector3(0, -0.012, 0.27), Vector3(0.034, 0.06, 0.2), furniture, "wood", 2, Vector3(0.1, 0, 0))
	box(r, Vector3(0, -0.03, 0.39), Vector3(0.036, 0.105, 0.09), furniture, "wood", 2, Vector3(0.1, 0, 0))
	box(r, Vector3(0, -0.035, 0.44), Vector3(0.038, 0.115, 0.01), steel, "steel", 0, Vector3(0.1, 0, 0))

	# Poignée, pontet, détente
	box(r, Vector3(0, -0.075, 0.115), Vector3(0.03, 0.1, 0.04), furniture, "wood", 2, Vector3(-0.3, 0, 0))
	box(r, Vector3(0, -0.058, 0.05), Vector3(0.008, 0.004, 0.08), steel, "steel")
	box(r, Vector3(0, -0.04, 0.012), Vector3(0.008, 0.035, 0.004), steel, "steel")
	box(r, Vector3(0, -0.04, 0.055), Vector3(0.005, 0.024, 0.006), bright, "steel", 0, Vector3(0.3, 0, 0))

	# Chargeur courbe en trois segments, qui part vers l'avant
	var mag := box(r, Vector3(0, -0.055, -0.045), Vector3(0.027, 0.07, 0.064), furniture, "gloss", 2, Vector3(0.12, 0, 0))
	var seg2 := box(mag, Vector3(0, -0.062, -0.004), Vector3(0.027, 0.07, 0.064), furniture, "gloss", 2, Vector3(0.2, 0, 0))
	box(seg2, Vector3(0, -0.062, -0.006), Vector3(0.027, 0.07, 0.064), furniture, "gloss", 2, Vector3(0.22, 0, 0))
	for i in range(3):
		box(mag, Vector3(0.0142, -0.01 - i * 0.012, 0), Vector3(0.001, 0.004, 0.05), steel, "steel")   # nervures
		box(mag, Vector3(-0.0142, -0.01 - i * 0.012, 0), Vector3(0.001, 0.004, 0.05), steel, "steel")

	# Garde-main bas et haut, tube de gaz, bloc de gaz
	box(r, Vector3(0, 0.0, -0.2), Vector3(0.04, 0.044, 0.19), furniture, "wood", 2)
	box(r, Vector3(0, 0.038, -0.2), Vector3(0.03, 0.026, 0.15), furniture, "wood", 2)
	tube(r, Vector3(0, 0.04, -0.33), 0.0085, 0.13, steel)
	box(r, Vector3(0, 0.028, -0.4), Vector3(0.02, 0.042, 0.03), steel, "steel")

	# Canon, bloc de guidon avec ses oreilles, frein de bouche
	tube(r, Vector3(0, 0.012, -0.44), 0.0085, 0.34, steel)
	box(r, Vector3(0, 0.03, -0.56), Vector3(0.014, 0.05, 0.022), steel, "steel")
	box(r, Vector3(-0.008, 0.062, -0.56), Vector3(0.003, 0.022, 0.018), steel, "steel")
	box(r, Vector3(0.008, 0.062, -0.56), Vector3(0.003, 0.022, 0.018), steel, "steel")
	box(r, Vector3(0, 0.06, -0.56), Vector3(0.002, 0.016, 0.002), bright, "steel")
	tube(r, Vector3(0, 0.012, -0.63), 0.0115, 0.045, steel)

	# Hausse
	box(r, Vector3(0, 0.062, -0.1), Vector3(0.018, 0.01, 0.07), steel, "steel")

	# Lunette : montage, corps, cloche d'objectif, lentille verte, oculaire, tourelles
	var scope := Color(0.05, 0.05, 0.06)
	box(r, Vector3(0, 0.072, 0.02), Vector3(0.022, 0.03, 0.09), scope, "poly")
	tube(r, Vector3(0, 0.105, 0.02), 0.019, 0.15, scope, "poly")
	tube(r, Vector3(0, 0.105, -0.07), 0.026, 0.045, scope, "poly")
	tube(r, Vector3(0, 0.105, -0.0935), 0.023, 0.002, Color(0.15, 0.9, 0.3), "gloss", 0, 0.8)
	tube(r, Vector3(0, 0.105, 0.105), 0.023, 0.035, scope, "poly")
	box(r, Vector3(0, 0.13, 0.02), Vector3(0.016, 0.014, 0.016), scope, "poly")
	box(r, Vector3(0.024, 0.105, 0.02), Vector3(0.014, 0.016, 0.016), scope, "poly")
	return _result(r, mag)


# ---------------------------------------------------------------- 2040
func build_2040() -> Dictionary:
	# Fusil à impulsion : coque composite compacte, canon à bobines, cellule d'énergie
	var r := _begin()
	var white := Color(0.82, 0.84, 0.87)
	var dark := Color(0.09, 0.1, 0.12)
	var cyan := Color(0.2, 0.9, 1.0)

	# Coque
	box(r, Vector3(0, 0.0, 0.06), Vector3(0.054, 0.08, 0.46), white, "gloss", 1)
	box(r, Vector3(0, 0.047, 0.04), Vector3(0.036, 0.016, 0.4), white, "gloss", 1)
	box(r, Vector3(0, -0.02, -0.2), Vector3(0.05, 0.05, 0.1), white, "gloss", 1, Vector3(0.35, 0, 0))
	box(r, Vector3(0, -0.005, 0.3), Vector3(0.05, 0.1, 0.025), dark, "poly", 2)                 # plaque de couche
	box(r, Vector3(0.0275, 0.008, 0.06), Vector3(0.001, 0.005, 0.34), cyan, "poly", 0, Vector3.ZERO, 2.5)
	box(r, Vector3(-0.0275, 0.008, 0.06), Vector3(0.001, 0.005, 0.34), cyan, "poly", 0, Vector3.ZERO, 2.5)

	# Poignée, pontet
	box(r, Vector3(0, -0.085, -0.03), Vector3(0.03, 0.095, 0.04), dark, "poly", 2, Vector3(-0.28, 0, 0))
	box(r, Vector3(0, -0.058, -0.085), Vector3(0.008, 0.005, 0.07), dark, "poly", 2)

	# Cellule d'énergie (le « chargeur »), derrière la poignée
	var mag := box(r, Vector3(0, -0.07, 0.14), Vector3(0.04, 0.07, 0.12), dark, "gloss", 2)
	box(mag, Vector3(0, 0, 0), Vector3(0.042, 0.03, 0.09), cyan, "poly", 0, Vector3.ZERO, 2.0)

	# Canon : deux rails, cœur lumineux, bobines, émetteur
	box(r, Vector3(0.017, 0.0, -0.36), Vector3(0.01, 0.03, 0.3), dark, "steel", 2)
	box(r, Vector3(-0.017, 0.0, -0.36), Vector3(0.01, 0.03, 0.3), dark, "steel", 2)
	tube(r, Vector3(0, 0.0, -0.36), 0.007, 0.3, cyan, "poly", 0, 3.5)
	for i in range(5):
		tube(r, Vector3(0, 0.0, -0.25 - i * 0.055), 0.021, 0.014, dark, "steel")
	tube(r, Vector3(0, 0.0, -0.52), 0.013, 0.02, cyan, "poly", 0, 5.0)

	# Viseur holographique : socle et écran transparent
	box(r, Vector3(0, 0.06, -0.05), Vector3(0.026, 0.01, 0.05), dark, "poly", 2)
	box(r, Vector3(0, 0.085, -0.05), Vector3(0.03, 0.04, 0.001), Color(0.2, 0.9, 1.0, 0.18), "glass", 0, Vector3.ZERO, 0.6)
	box(r, Vector3(0, 0.085, -0.049), Vector3(0.003, 0.003, 0.0005), cyan, "poly", 0, Vector3.ZERO, 6.0)
	return _result(r, mag)
