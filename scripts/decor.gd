extends RefCounted
# Maquillage de la carte : pose des textures sur les couleurs unies du monde, sans rien déplacer.
# Fait par Claude (chat) avec 3-2-1 Action. Textures dans res://assets/decor/.
#
# Branchement (3 lignes dans main.gd) :
#   const Decor := preload("res://scripts/decor.gd")
#   Decor.ciel(env, sky_mat, sun)        # à la fin de _build_environment()
#   Decor.maquiller(world)               # juste après world.call("build")
#   Decor.montagnes(world)               # vraies montagnes à la place des cônes
# Et dans le palier du ciel (là où sky_mat.sky_top_color change) :
#   Decor.nuit(sky_mat, night)
# Forêt (dans world.gd, à la place des cônes et du tronc de _forest) :
#   Decor.sapins(self, spots)

const DOSSIER := "res://assets/decor/"
# Textures grises : la couleur choisie dans le jeu reste, la texture ajoute le grain. Valeur = clarté moyenne.
const NEUTRES := {"asphalte": 0.82, "beton": 0.90, "planches_peintes": 0.85, "bois_planches": 0.81, "bardeaux": 0.80, "tole": 0.74}
# Répétitions par mètre
const ECHELLE := {"herbe": 0.3, "terre": 0.4, "asphalte": 0.35, "beton": 0.25, "planches_peintes": 0.4, "bois_planches": 0.5,
	"bardeaux": 0.35, "tole": 0.4, "brique": 0.5, "ecorce": 0.8, "aiguilles": 0.45, "roche": 0.3}

static var _textures: Dictionary = {}


static func texture(nom: String) -> Texture2D:
	# Charge une image du dossier et lui ajoute ses mipmaps (pas de scintillement au loin)
	if _textures.has(nom):
		return _textures[nom]
	var source := load(DOSSIER + nom + ".png") as Texture2D
	var out: Texture2D = source
	if source != null:
		var img := source.get_image()
		if img != null:
			if img.is_compressed():
				img.decompress()
			img.generate_mipmaps()
			out = ImageTexture.create_from_image(img)
	_textures[nom] = out
	return out


static func habiller(m: StandardMaterial3D, sorte: String, echelle: float = 0.0) -> void:
	# Pose la texture « sorte » sur le matériau, répétée dans le monde (pas besoin d'UV)
	var tex := texture(sorte)
	if tex == null:
		return
	if NEUTRES.has(sorte):
		var gain := 1.0 / pow(float(NEUTRES[sorte]), 2.2)
		var lin := m.albedo_color.srgb_to_linear()
		m.albedo_color = Color(minf(lin.r * gain, 1.5), minf(lin.g * gain, 1.5), minf(lin.b * gain, 1.5), m.albedo_color.a).linear_to_srgb()
	else:
		m.albedo_color = Color.WHITE
	m.albedo_texture = tex
	var relief := texture(sorte + "_n")
	if relief != null:
		m.normal_enabled = true
		m.normal_texture = relief
		m.normal_scale = 1.0
	var s := echelle if echelle > 0.0 else float(ECHELLE.get(sorte, 0.4))
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_triplanar_sharpness = 4.0
	m.uv1_scale = Vector3(s, s, s)


static func maquiller(world: Node3D) -> int:
	# Regarde chaque matériau du monde (world.cache) et choisit sa texture d'après sa couleur et son usage
	var cache: Dictionary = world.get("cache")
	# (Claude Code) La lune éteinte est réglée une fois pour toutes dans main.gd : ici, on toucherait aussi
	# le soleil quand une armurerie se construit la nuit, et son rond ne reviendrait plus.
	var usage := {}   # matériau -> {grand, sol, toit}
	_visiter(world, usage)
	var faits := 0
	for key in cache:
		var m := cache[key] as StandardMaterial3D
		if m == null or m.has_meta("uni") or m.albedo_texture != null or m.emission_enabled or m.albedo_color.a < 0.99:
			continue
		var u: Dictionary = usage.get(m, {})
		var sorte := _sorte(m, u)
		if sorte == "":
			continue
		var echelle := 0.0
		if sorte == "aiguilles" and float(u.get("grand", 0.0)) > 60.0:
			echelle = 0.03   # les montagnes au loin
		habiller(m, sorte, echelle)
		if sorte == "herbe":
			_varier(m)
		faits += 1
	return faits


static func ciel(env: Environment, sky_mat: ProceduralSkyMaterial, sun: DirectionalLight3D = null, lune: DirectionalLight3D = null) -> void:
	# Nuages par-dessus le ciel du jeu, brume plus légère, couleurs plus franches
	var nuages := texture("nuages")
	if nuages != null:
		sky_mat.sky_cover = nuages
		sky_mat.sky_cover_modulate = Color(0.55, 0.55, 0.55)
	sky_mat.ground_bottom_color = Color(0.5, 0.56, 0.6)   # sous l'horizon, vu de haut
	env.fog_density = 0.0013
	env.fog_aerial_perspective = 0.5
	env.fog_sky_affect = 0.25
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 1.12
	if lune != null:
		lune.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY   # sinon le ciel dessine un rond noir là où est la lune éteinte
	if sun != null:
		sun.light_color = Color(1.0, 0.95, 0.86)
		sun.shadow_blur = 1.5


static func nuit(sky_mat: ProceduralSkyMaterial, night: float) -> void:
	# À appeler quand la nuit avance (0 = jour, 1 = nuit) : les nuages rosissent puis s'éteignent
	var dusk := sin(night * PI)
	sky_mat.sun_angle_max = lerpf(30.0, 0.0, smoothstep(0.3, 0.6, night))   # le rond du soleil s'efface avec lui
	sky_mat.ground_bottom_color = Color(0.5, 0.56, 0.6).lerp(Color(0.03, 0.04, 0.07), night)
	sky_mat.sky_cover_modulate = Color(0.55, 0.55, 0.55).lerp(Color(0.6, 0.33, 0.24), dusk * 0.7).lerp(Color(0.04, 0.05, 0.09), night * night)


# ---------------------------------------------------------------- montagnes

static func montagnes(world: Node3D) -> void:
	# De vraies montagnes autour du pays, à la place des cônes. Décor seulement : le terrain de jeu reste plat.
	for n in world.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is CylinderMesh:
			var cone := (n as MeshInstance3D).mesh as CylinderMesh
			if cone.top_radius == 0.0 and cone.bottom_radius >= 100.0:
				(n as MeshInstance3D).visible = false
	var cretes := FastNoiseLite.new()
	cretes.seed = 54
	cretes.noise_type = FastNoiseLite.TYPE_SIMPLEX
	cretes.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	cretes.fractal_octaves = 5
	cretes.frequency = 0.0021
	var massifs := FastNoiseLite.new()
	massifs.seed = 7
	massifs.noise_type = FastNoiseLite.TYPE_SIMPLEX
	massifs.frequency = 0.0011
	var pas := 24.0
	var x0 := -1560.0
	var z0 := -2100.0
	var nx := 131
	var nz := 126
	var h := PackedFloat32Array()
	h.resize(nx * nz)
	for j in range(nz):
		for i in range(nx):
			h[j * nx + i] = _hauteur(x0 + i * pas, z0 + j * pas, cretes, massifs)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(nz):
		for i in range(nx):
			var y := h[j * nx + i]
			var dx := h[j * nx + mini(i + 1, nx - 1)] - h[j * nx + maxi(i - 1, 0)]
			var dz := h[mini(j + 1, nz - 1) * nx + i] - h[maxi(j - 1, 0) * nx + i]
			st.set_color(_couleur(y, sqrt(dx * dx + dz * dz) / (2.0 * pas)))
			st.add_vertex(Vector3(x0 + i * pas, y, z0 + j * pas))
	for j in range(nz - 1):
		for i in range(nx - 1):
			var a := j * nx + i
			if maxf(maxf(h[a], h[a + 1]), maxf(h[a + nx], h[a + nx + 1])) < -0.5:
				continue   # sous le sol du jeu : pas besoin de le dessiner
			st.add_index(a)
			st.add_index(a + 1)
			st.add_index(a + nx)
			st.add_index(a + 1)
			st.add_index(a + nx + 1)
			st.add_index(a + nx)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.metallic_specular = 0.1
	m.albedo_texture = texture("roche")
	m.albedo_color = Color(1.7, 1.7, 1.7)
	m.normal_enabled = true
	m.normal_texture = texture("roche_n")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.03, 0.03, 0.03)
	var mi := MeshInstance3D.new()
	mi.name = "Montagnes"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)


static func _hauteur(x: float, z: float, cretes: FastNoiseLite, massifs: FastNoiseLite) -> float:
	# 0 dans le pays (x de -630 à 630, z de -1170 à 132), puis ça monte
	var dx := maxf(absf(x) - 630.0, 0.0)
	var dz := maxf(maxf(z - 132.0, -1170.0 - z), 0.0)
	var d := sqrt(dx * dx + dz * dz)
	if d <= 0.0:
		return -2.0
	var pied := smoothstep(0.0, 330.0, d)
	var haut := smoothstep(120.0, 700.0, d)
	var crete := (cretes.get_noise_2d(x, z) + 1.0) * 0.5
	var massif := (massifs.get_noise_2d(x, z) + 1.0) * 0.5
	var sud := lerpf(1.0, 0.45, smoothstep(132.0, 420.0, z))            # plus bas derrière le Camp 54
	var bord := 1.0 - smoothstep(0.82, 1.0, maxf(absf(x) / 1560.0, absf(z + 600.0) / 1500.0))
	return -2.0 + pied * (28.0 + 14.0 * crete + haut * (70.0 + 170.0 * massif) * crete * 1.15) * sud * bord


static func _couleur(y: float, pente: float) -> Color:
	var c := Color(0.2, 0.3, 0.14).lerp(Color(0.1, 0.2, 0.11), smoothstep(2.0, 25.0, y))   # pré, puis forêt
	var roche := Color(0.36, 0.36, 0.34)
	c = c.lerp(roche, smoothstep(0.5, 0.85, pente))
	c = c.lerp(roche, smoothstep(95.0, 125.0, y) * 0.6)
	return c.lerp(Color(0.88, 0.9, 0.94), smoothstep(118.0, 150.0, y) * (1.0 - smoothstep(0.75, 1.15, pente) * 0.6))


# ---------------------------------------------------------------- forêt

static var _mat_vegetation: StandardMaterial3D = null
static var _formes: Dictionary = {}


static func vegetation() -> StandardMaterial3D:
	# Un seul matériau pour les sapins et l'herbe : atlas avec découpe (les trous de l'image sont de vrais trous)
	if _mat_vegetation == null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = texture("vegetation")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 1.0
		m.metallic_specular = 0.1
		_mat_vegetation = m
	return _mat_vegetation


static func forme(nom: String) -> Mesh:
	# Une forme de foret.glb : sapin_a, sapin_b, sapin_c, sapin_d, touffe_herbe, touffe_haute, roche_a, roche_b, roche_c
	if _formes.is_empty():
		var scene := load(DOSSIER + "foret.glb") as PackedScene
		if scene == null:
			return null
		var racine := scene.instantiate()
		var roc := StandardMaterial3D.new()
		roc.roughness = 0.95
		habiller(roc, "roche")
		roc.albedo_color = Color(0.6, 0.6, 0.58)
		for n in racine.find_children("*", "MeshInstance3D", true, false):
			var mesh := (n as MeshInstance3D).mesh
			mesh.surface_set_material(0, roc if String(n.name).begins_with("roche") else vegetation())
			_formes[String(n.name)] = mesh
		racine.free()
	return _formes.get(nom)


static func sapins(parent: Node3D, spots: Array[Transform3D]) -> Array:
	# Remplace les cônes : 4 sortes de sapins, tournés au hasard, dessinés d'un coup (MultiMesh)
	var noms := ["sapin_a", "sapin_b", "sapin_a", "sapin_d", "sapin_c", "sapin_b", "sapin_d"]
	# Renvoie, pour chaque sapin : [sorte, MultiMesh, numéro dedans, angle], pour pouvoir l'abattre
	var par_sorte := {}
	var suivi: Array = []
	for t in spots:
		var cle := int(absf(t.origin.x * 13.1 + t.origin.z * 7.7))
		var nom: String = noms[cle % noms.size()]
		var tourne := Transform3D(t.basis.rotated(Vector3.UP, float(cle % 628) * 0.01), t.origin)
		if not par_sorte.has(nom):
			par_sorte[nom] = []
		suivi.append([nom, null, (par_sorte[nom] as Array).size(), float(cle % 628) * 0.01])
		(par_sorte[nom] as Array).append(tourne)
	for nom in par_sorte:
		var mm := _semer(parent, forme(nom), par_sorte[nom], true)
		for s in suivi:
			if s[0] == nom:
				s[1] = mm
	return suivi


static func touffes(parent: Node3D, centre: Vector3, rayon: float, nombre: int, graine: int = 1, libre: Callable = Callable()) -> void:
	# Sème de l'herbe haute autour d'un point (un chalet, un village). libre(p) -> bool permet d'éviter routes et maisons.
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	var basses: Array = []
	var hautes: Array = []
	for i in range(nombre):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * rayon
		var p := centre + Vector3(cos(a) * d, 0, sin(a) * d)
		p.y = 0.0
		if libre.is_valid() and not bool(libre.call(p)):
			continue
		var s := rng.randf_range(0.7, 1.5)
		var t := Transform3D(Basis.from_scale(Vector3(s, s, s)).rotated(Vector3.UP, rng.randf() * TAU), p)
		if rng.randf() < 0.25:
			hautes.append(t)
		else:
			basses.append(t)
	_semer(parent, forme("touffe_herbe"), basses, false)
	_semer(parent, forme("touffe_haute"), hautes, false)


static func _semer(parent: Node3D, mesh: Mesh, places: Array, ombre: bool) -> MultiMesh:
	if mesh == null or places.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in range(places.size()):
		mm.set_instance_transform(i, places[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if not ombre:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mm


# ---------------------------------------------------------------- en dedans

static func _visiter(n: Node, usage: Dictionary) -> void:
	var mesh: Mesh = null
	if n is MeshInstance3D:
		mesh = (n as MeshInstance3D).mesh
	elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		mesh = (n as MultiMeshInstance3D).multimesh.mesh
	if mesh != null and mesh.get_surface_count() > 0:
		var m := mesh.surface_get_material(0)
		if m != null:
			var u: Dictionary = usage.get(m, {"grand": 0.0, "sol": false, "toit": false})
			var size := mesh.get_aabb().size * (n as Node3D).scale.abs()
			u["grand"] = maxf(float(u["grand"]), maxf(size.x, maxf(size.y, size.z)))
			if mesh is BoxMesh and size.y <= 0.07 and maxf(size.x, size.z) > 1.0:
				u["sol"] = true
			if mesh is PrismMesh:
				u["toit"] = true
			usage[m] = u
	for c in n.get_children():
		_visiter(c, usage)


static func _proche(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.03


static func _sorte(m: StandardMaterial3D, u: Dictionary) -> String:
	var c := m.albedo_color
	# Couleurs connues du monde
	if _proche(c, Color(0.2, 0.3, 0.14)):
		return "herbe"
	if _proche(c, Color(0.08, 0.2, 0.1)) or _proche(c, Color(0.12, 0.2, 0.16)):
		return "aiguilles"
	if _proche(c, Color(0.25, 0.17, 0.1)):
		return "ecorce"
	if _proche(c, Color(0.5, 0.24, 0.18)) or _proche(c, Color(0.4, 0.2, 0.16)):
		return "brique"
	if u.is_empty() or float(u["grand"]) < 1.5:
		return ""   # petits objets : on garde la couleur unie
	if bool(u["toit"]):
		return "tole" if m.metallic >= 0.3 else ""
	if m.metallic > 0.55 or m.roughness < 0.45:
		return ""   # métal poli, vitre, eau
	var brun := c.h > 0.045 and c.h < 0.14 and c.s > 0.25
	if bool(u["sol"]):
		if brun:
			return "terre"
		if c.s < 0.18:
			return "asphalte" if c.v < 0.4 else "beton"
		return ""
	if brun:
		if m.roughness >= 0.99 and c.v < 0.5:
			return "terre"
		return "bois_planches" if c.h < 0.105 else ""
	if c.s < 0.18:
		if c.v < 0.28:
			return "asphalte"
		return "beton" if c.v < 0.7 else "planches_peintes"
	return "planches_peintes" if m.roughness >= 0.7 and c.v > 0.3 else ""


static func _varier(m: StandardMaterial3D) -> void:
	# Grandes taches claires et foncées sur le gazon, pour qu'on ne voie pas le motif se répéter
	var v := texture("variation")
	if v == null:
		return
	m.detail_enabled = true
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	m.detail_albedo = v
	m.uv2_triplanar = true
	m.uv2_world_triplanar = true
	m.uv2_scale = Vector3(0.011, 0.011, 0.011)
	m.albedo_color = Color(1.22, 1.22, 1.22)
