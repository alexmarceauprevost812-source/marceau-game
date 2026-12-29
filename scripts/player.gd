extends CharacterBody3D
# Le joueur : déplacement, caméra à la souris, saut, armes, tir par raycast, magie.

signal weapon_taken(index: int)

const WeaponModels := preload("res://scripts/weapon_models.gd")
const BrasModifier := preload("res://scripts/bras_modifier.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Sons := preload("res://scripts/sons.gd")
const FireballScript := preload("res://scripts/fireball.gd")

const WALK_SPEED := 5.5
const SPRINT_SPEED := 8.5
const MoveModel := preload("res://assets/armes/mouvement_fps.glb")
const FAST_SPEED := 11.5         # sprint : deux appuis rapides sur Caps Lock
const STOP_RUN := 0.6             # arrêté plus longtemps que ça : on repart en marchant
const DOUBLE_TAP := 0.35         # temps maximum entre les deux appuis
const AIM_FOV := 52.0            # viser sans lunette
const MAGICS: Array[String] = ["fire", "water", "heart", "camp"]
const MAGIC_NAMES := {"fire": "FEU", "water": "EAU (énergie)", "heart": "CŒUR (santé)", "camp": "CAMP DE BASE"}
const CAMP_COST := 50.0
const CAMP_TIME := 4.0
const JUMP_VELOCITY := 5.2
const MOUSE_SENS := 0.0025
const FOV := 75.0
const BREATH := 3.0           # secondes sans trembler dans la lunette
const MAX_HEALTH := 100.0
const MAX_MANA := 100.0
const MAX_STAMINA := 100.0
const FIREBALL_COST := 30.0
const HEAL_COST := 40.0
const HOLD_POS := Vector3(0.15, -0.17, -0.3)
const LONG_HOLD := Vector3(-0.045, 0.02, 0.185)      # une arme longue : la crosse passe derrière la caméra
const HANDGUN_HOLD := Vector3(-0.03, 0.035, -0.12)   # une arme de poing se tient plus loin et plus haut
# Durées du sort de boule de feu (en secondes) : les mains montent, la boule grossit,
# les mains poussent vers l'avant, puis elles redescendent
const CAST_RISE := 0.25
const CAST_GROW := 0.8
const CAST_PUSH := 0.18
const CAST_LEAVE := 0.35
const HEART_TIME := 30.0     # le soin du cœur demande 30 secondes au calme
const SAFE_DISTANCE := 20.0  # aucun ennemi plus près que ça = lieu sûr

# Peintures d'arme : couleur principale et couleur secondaire (touche C pour changer)
const SKINS: Array[Dictionary] = [
	{"name": "Origine"},
	{"name": "Rouge et bleu", "main": Color(0.08, 0.28, 0.75), "accent": Color(0.8, 0.08, 0.08)},
	{"name": "Désert", "main": Color(0.72, 0.6, 0.4), "accent": Color(0.35, 0.3, 0.2)},
	{"name": "Or", "main": Color(0.9, 0.7, 0.15), "accent": Color(0.12, 0.1, 0.08), "camo": "or_grave"},
	{"name": "Néon", "main": Color(0.1, 0.1, 0.12), "accent": Color(0.2, 1.0, 0.4)},
	{"name": "Camouflage sapin", "main": Color(0.16, 0.26, 0.14), "accent": Color(0.3, 0.22, 0.12), "camo": "foret"},
	{"name": "Camouflage neige", "main": Color(0.82, 0.85, 0.88), "accent": Color(0.35, 0.42, 0.45), "camo": "neige"},
	{"name": "Camouflage orange", "main": Color(0.9, 0.4, 0.08), "accent": Color(0.12, 0.12, 0.12), "camo": "orange_lexos"},
]

var hud: Node
var health: float = MAX_HEALTH
var mana: float = MAX_MANA
var stamina: float = MAX_STAMINA   # endurance : baisse quand on court
var exhausted: bool = false         # à bout de souffle, on ne peut plus courir
var cast_kind: String = "fire"      # "fire" = attaque, "water" = énergie, "heart" = santé
var cast_grow: float = CAST_GROW    # durée pendant laquelle la boule grossit
var camera: Camera3D
var holder: Node3D
var flash_light: OmniLight3D
var flash_mesh: MeshInstance3D
var flash_time: float = 0.0
var weapons: Array[Dictionary] = []
var current: int = 0
var has_weapon: bool = false   # faux tant qu'on n'a ramassé aucune arme
var cooldown: float = 0.0
var reload_left: float = 0.0
var cycle_left: float = 0.0      # animation de la culasse (arme à verrou)
var kick: float = 0.0            # recul visuel de l'arme
var recoil_recover: float = 0.0  # part du recul de la caméra qui redescend toute seule
var move_anim: AnimationPlayer       # repos, course, course_visee, sprint, sprint_poing
var since_hit: float = 0.0
var step_sound: AudioStreamPlayer            # bruit des pas dans l'herbe
var last_step: int = 0
var dead: bool = false
var cry_count: int = 0
# --- Pièces à niveaux (1 gris, 2 bleu, 3 rouge, 4 or) et types de chargeurs
const PIECES := ["ressort", "culasse", "canon", "detente", "crosse"]
const MAG_TYPES := ["court", "normal", "tambour"]
var piece_data: Dictionary = {}                      # contenu de ameliorations_pieces.json
var piece_stock: Dictionary = {"ressort": [1], "culasse": [1], "canon": [1], "detente": [1], "crosse": [1]}
var mag_stock: Array = ["normal"]                    # types de chargeurs trouvés
const PLATE := 50.0              # solidité d'une plaque d'armure
const MAX_LAYERS := 3            # couches sur le gilet
const MAX_PLATES := 5            # plaques de rechange qu'on peut porter
const PLATE_TIME := 1.5          # durée de l'animation « poser_plaque »
const PLATE_IN := 1.25           # moment où la plaque est dans la veste
var armor: float = 0.0           # de 0 à 150 : elle prend les coups avant la santé
var plates: int = 0
var plate_time: float = -1.0     # plus grand que 0 : on est en train de mettre une plaque
var plate_model: Node3D
var plate_anim: AnimationPlayer
var acc_stock: Dictionary = {"viseur": 0, "poignee": 0, "silencieux": 0}   # accessoires démontés, en réserve
var magic: String = "fire"           # la magie lancée avec E ; X en choisit une autre
var busy_at: int = -1000             # dernier moment où E a servi à répondre à un survivant
var sprint_ago: float = 9.0          # temps depuis le dernier appui sur Caps Lock
var fast: bool = false               # vrai pendant le sprint (double appui)
# --- Visée (clic droit tenu) : par la mire de l'arme, ou dans une lunette
var aim: float = 0.0                 # 0 = arme à la hanche, 1 = œil dans la mire
var scoped: bool = false             # vrai quand on voit à travers la lunette
var hold_aim: bool = false           # pour les tests : comme si on tenait le clic droit
var breath: float = BREATH
var holding_breath: bool = false     # Caps Lock dans la lunette
var pace: int = 0                    # allure choisie avec Caps Lock : 0 marche, 1 course, 2 sprint
var idle: float = 0.0                # temps passé sans bouger
var aim_clock: float = 0.0
var sway: Vector2 = Vector2.ZERO     # tremblement ajouté à la caméra
var scope_told: bool = false
# --- Fusil à pompe : recharge cartouche par cartouche
var shell_step: String = ""          # "", "debut", "cartouche" ou "fin"
var shell_stop: bool = false         # on a cliqué : tirer après cette cartouche
var since_shot: float = 9.0                          # secondes depuis le dernier tir
var unlocked_skins: Array = [0, 1]   # peintures trouvées (les autres sont des cannes à ramasser)
var frozen: bool = false   # vrai pendant le repos au camp de survie
var sounds: Dictionary = {}
var cast_time: float = -1.0      # temps écoulé depuis le début du sort (-1 = pas de sort)
var cast_fired: bool = false
var cast_lower: float = 0.0      # à quel point l'arme est rangée (0 à 1)
var hands: Node3D
var hand_left: Node3D
var hand_right: Node3D
var charge_ball: MeshInstance3D
var charge_light: OmniLight3D
var rng := RandomNumberGenerator.new()
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	rng.randomize()
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	shape.shape = capsule
	add_child(shape)

	camera = Camera3D.new()
	camera.position = Vector3(0, 0.7, 0)
	camera.fov = FOV
	camera.near = 0.02
	add_child(camera)
	camera.current = true

	holder = Node3D.new()
	holder.position = HOLD_POS
	# Course et sprint : tout ce qui est sous « mouvement » bouge avec les pas (modèle de l'autre Claude)
	var steps := MoveModel.instantiate()
	camera.add_child(steps)
	move_anim = steps.get_node("AnimationPlayer") as AnimationPlayer
	steps.get_node("mouvement").add_child(holder)
	move_anim.play("repos")

	# Lueur et flamme au bout du canon
	flash_light = OmniLight3D.new()
	flash_light.omni_range = 8.0
	flash_light.light_energy = 0.0
	holder.add_child(flash_light)
	flash_mesh = MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.035
	fm.height = 0.07
	fm.material = _glow_material(Color(1, 0.8, 0.4))
	flash_mesh.mesh = fm
	flash_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash_mesh.visible = false
	holder.add_child(flash_mesh)

	_build_hands()
	step_sound = AudioStreamPlayer.new()
	step_sound.volume_db = -12.0
	add_child(step_sound)
	_make_sounds()
	_define_weapons()
	_apply_skin(weapons[2], 1)  # le fusil de 2027 commence en rouge et bleu
	_refresh_hud()
	# Pendant le test automatique, on laisse la souris libre
	if not get_tree().root.has_meta("test_mode"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# ---------------------------------------------------------------- sons

func _make_sounds() -> void:
	_add_sound("shot_1940", Sfx.gunshot(0.7, 70.0, 0.55), -2.0)
	_add_sound("shot_2027", Sfx.gunshot(0.4, 95.0, 0.8), -5.0)
	_add_sound("shot_2040", Sfx.pulse(0.35), -6.0)
	_add_sound("shot_pump", Sfx.gunshot(0.8, 52.0, 0.45), 0.0)
	_add_sound("shot_long", Sfx.gunshot(1.3, 60.0, 0.75), 0.0)
	_add_sound("bolt", Sfx.click(0.09, 900.0), -6.0)
	_add_sound("mag", Sfx.click(0.12, 420.0), -4.0)
	_add_sound("plate_break", Sfx.click(0.3, 150.0), 2.0)
	_add_sound("empty", Sfx.click(0.05, 1600.0), -10.0)
	_add_sound("shot_silenced", Sfx.gunshot(0.16, 150.0, 0.3), -16.0)


func _add_sound(key: String, stream: AudioStream, volume_db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	p.max_polyphony = 6
	add_child(p)
	sounds[key] = p


func _play(key: String) -> void:
	if sounds.has(key):
		var p := sounds[key] as AudioStreamPlayer
		p.pitch_scale = rng.randf_range(0.96, 1.04)
		p.play()


func _play_later(key: String, delay: float) -> void:
	get_tree().create_timer(delay).timeout.connect(_play.bind(key))


# ---------------------------------------------------------------- armes

func _add_weapon(built: Dictionary, data: Dictionary) -> void:
	var model := built["model"] as Node3D
	holder.add_child(model)
	model.visible = false
	data["model"] = model
	data["mats"] = built["mats"]
	data["mag_node"] = built["mag_node"]
	if built.has("glb"):
		# Modèle 3D fait par l'autre Claude : arme, mains et animations
		data["glb"] = built["glb"]
		data["anim"] = built["anim"]
		data.merge(data.get("with_glb", {}) as Dictionary, true)
	data["ammo"] = data["mag"]
	# Chargeurs de rechange : chacun garde ses balles. Un chargeur vidé reste en stock.
	var spare: Array = []
	for i in range(int(data["reserve"]) / int(data["mag"])):
		spare.append(int(data["mag"]))
	data["mags"] = spare
	data["skin"] = 0
	data["mods"] = []       # pièces montées sur l'arme
	data["mod_kinds"] = []
	data["silenced"] = false
	# Pièces internes (toutes au niveau 1 au départ) et type de chargeur
	data["levels"] = {"ressort": 1, "culasse": 1, "canon": 1, "detente": 1, "crosse": 1}
	data["mag_type"] = "normal"
	data["base_mag"] = data["mag"]
	data["base_reload"] = data["reload"]
	if not data.has("range"):
		data["range"] = 200.0
	data["move"] = 1.0       # vitesse de marche avec cette arme
	data["mag_move"] = 1.0
	data["first"] = 1.0      # dispersion du premier tir
	data["burst"] = 1.0      # dispersion en rafale
	data["owned"] = false   # il faut trouver l'arme sur la carte
	weapons.append(data)


func _define_weapons() -> void:
	var models := WeaponModels.new()
	# kick = recul visuel, recoil = montée de la caméra, spread = dispersion (radians)
	var smg := _load_glb_weapon("res://assets/armes/arme_1940_mitraillette_metal_fps.glb")
	if smg.is_empty():
		smg = models.build_smg()   # modèle de secours, construit par code
	_add_weapon(smg, {
		"name": "Mitraillette Résistance", "sight": 0.032, "era": "1940", "damage": 17, "interval": 0.11,
		"auto": true, "mag": 32, "reserve": 160, "reload": 2.1,
		"kick": 0.03, "recoil": 0.01, "spread": 0.02, "bolt": false, "shell": true,
		"muzzle": Vector3(0, 0.03, -0.43), "top": Vector3(0, 0.052, 0.03), "under": Vector3(0, -0.005, -0.23), "hold": Vector3(0.02, -0.02, -0.12), "sound": "shot_2027",
		"tracer": Color(1.0, 0.85, 0.5),
		# Réglages quand le modèle 3D est là
		"with_glb": {
			"muzzle": Vector3(0, 0.0, -0.47), "top": Vector3(0, 0.02, -0.105), "under": Vector3(0, -0.017, -0.345),
			"hold": Vector3(-0.015, -0.015, -0.06), "reload": 3.2, "mag": 30, "reserve": 150, "range": 90.0,
			"mag_suffix": "1940", "bench": "arme_1940_mitraillette_metal", "camo_name": "metal",
		},
	})
	_add_weapon(models.build_1940(), {
		"name": "Carabine Vétéran", "sight": 0.07, "era": "1940", "damage": 60, "interval": 1.1,
		"auto": false, "mag": 5, "reserve": 40, "reload": 2.4,
		"kick": 0.09, "recoil": 0.045, "spread": 0.0015, "bolt": true, "shell": true,
		"muzzle": Vector3(0, 0.03, -0.8), "top": Vector3(0, 0.056, -0.03), "under": Vector3(0, -0.028, -0.3), "hold": Vector3(0, 0, -0.04), "sound": "shot_1940",
		"tracer": Color(1.0, 0.8, 0.4),
	})
	_add_weapon(models.build_2027(), {
		"name": "Fusil d'assaut Sentinelle", "sight": 0.085, "scope": 30.0, "era": "2027", "damage": 20, "interval": 0.1,
		"auto": true, "mag": 30, "reserve": 180, "reload": 2.0,
		"kick": 0.035, "recoil": 0.012, "spread": 0.012, "bolt": false, "shell": true,
		"muzzle": Vector3(0, 0.012, -0.66), "top": Vector3(0, 0.054, -0.2), "under": Vector3(0, -0.024, -0.2), "hold": Vector3(0.035, -0.05, -0.14), "sound": "shot_2027",
		"tracer": Color(1.0, 0.9, 0.6),
	})
	_add_weapon(models.build_2040(), {
		"name": "Fusil à impulsion Aurore", "sight": 0.085, "era": "2040", "damage": 35, "interval": 0.25,
		"auto": true, "mag": 20, "reserve": 100, "reload": 1.5,
		"kick": 0.02, "recoil": 0.006, "spread": 0.004, "bolt": false, "shell": false,
		"muzzle": Vector3(0, 0.0, -0.54), "top": Vector3(0, 0.058, 0.12), "under": Vector3(0, -0.046, -0.2), "hold": Vector3(0.01, -0.01, -0.08), "sound": "shot_2040",
		"tracer": Color(0.2, 0.9, 1.0),
	})
	# Armes de poing : un tir par clic, main gauche en soutien sous la poignée
	var pistol := _load_glb_weapon("res://assets/armes/arme_2027_pistolet_9mm_fps.glb", false)
	var revolver := _load_glb_weapon("res://assets/armes/arme_1960_revolver_fps.glb", false)
	if pistol.is_empty() or revolver.is_empty():
		return
	_add_weapon(pistol, {
		"name": "Pistolet Boréal 9 mm", "sight": 0.022, "era": "2027", "damage": 24, "interval": 0.16,
		"auto": false, "mag": 15, "reserve": 90, "reload": 2.3, "range": 60.0,
		"kick": 0.03, "recoil": 0.014, "spread": 0.01, "bolt": false, "shell": true,
		"muzzle": Vector3(0, 0, -0.19), "top": Vector3(0, 0.021, -0.05), "under": Vector3(0, -0.034, -0.146),
		"hold": HANDGUN_HOLD, "sound": "shot_2027", "tracer": Color(1.0, 0.9, 0.6),
		"handgun": true, "missing": ["crosse", "chargeur"], "bench": "arme_2027_pistolet_9mm", "camo_name": "pistolet",
	})
	_add_weapon(revolver, {
		"name": "Revolver Vieux-Nord", "sight": 0.036, "era": "1960", "damage": 62, "interval": 0.42,
		"auto": false, "mag": 6, "reserve": 36, "reload": 3.0, "range": 80.0,
		"kick": 0.075, "recoil": 0.04, "spread": 0.006, "bolt": false, "shell": false,
		"muzzle": Vector3(0, 0, -0.175), "top": Vector3(0, 0.0165, -0.02), "under": Vector3(0, -0.02, -0.12),
		"hold": HANDGUN_HOLD, "sound": "shot_1940", "tracer": Color(1.0, 0.8, 0.4),
		"handgun": true, "drum": true, "missing": ["chargeur"], "bench": "arme_1960_revolver", "camo_name": "revolver",
	})
	# Armes longues. L'animation « tir » contient déjà le coup de pompe ou de culasse, et la douille.
	var pump := _load_glb_weapon("res://assets/armes/arme_1970_fusil_pompe_fps.glb", false)
	var sniper := _load_glb_weapon("res://assets/armes/arme_2027_fusil_precision_fps.glb", false)
	if pump.is_empty() or sniper.is_empty():
		return
	_add_weapon(pump, {
		"name": "Fusil à pompe Bûcheron", "sight": 0.034, "aim_z": -0.13, "era": "1970", "damage": 14, "pellets": 8, "interval": 0.7,
		"auto": false, "mag": 6, "reserve": 36, "reload": 5.5, "range": 45.0,
		"kick": 0.08, "recoil": 0.04, "spread": 0.045, "bolt": false, "shell": false,
		"muzzle": Vector3(0, 0, -0.745), "top": Vector3(0, 0.023, -0.105), "under": Vector3(0, -0.0428, -0.53),
		"hold": LONG_HOLD, "sound": "shot_pump", "after": [0.22, 0.42], "tracer": Color(1.0, 0.8, 0.45),
		"tube": true, "long": 1.35, "missing": ["chargeur"], "bench": "arme_1970_fusil_pompe", "camo_name": "pompe",
	})
	_add_weapon(sniper, {
		"name": "Fusil de précision Harfang", "sight": 0.0665, "era": "2027", "damage": 130, "interval": 1.2,
		"auto": false, "mag": 5, "reserve": 25, "reload": 3.4, "range": 600.0,
		"kick": 0.09, "recoil": 0.05, "spread": 0.05, "bolt": false, "shell": false,
		"muzzle": Vector3(0, 0, -0.99), "top": Vector3(0, 0.034, -0.13), "under": Vector3(0, -0.03, -0.45),
		"hold": LONG_HOLD, "sound": "shot_long", "after": [0.38, 0.8], "tracer": Color(1.0, 0.9, 0.6),
		"scope": 12.0, "pull": true, "long": 1.65, "missing": ["chargeur", "viseur"], "bench": "arme_2027_fusil_precision", "camo_name": "precision",
	})


func _load_glb_weapon(path: String, hand_on_mag: bool = true) -> Dictionary:
	# Charge une arme 3D (fichier _fps.glb : arme + mains avec squelette + animations).
	# Toutes les armes de ce genre ont les mêmes noms de noeuds et d'animations.
	if not ResourceLoader.exists(path):
		return {}
	var scene := load(path) as PackedScene
	if scene == null:
		return {}
	var root := scene.instantiate() as Node3D
	var gun := root.get_child(0) as Node3D
	var anim := root.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if gun == null or anim == null:
		root.free()
		return {}
	# Une copie du matériau de l'arme, pour pouvoir la repeindre sans toucher aux mains
	var paints: Array = []
	var copies := {}
	for child in gun.get_children():
		var mesh := child as MeshInstance3D
		if mesh == null or mesh.name == "flash_tir":
			continue
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in range(mesh.get_surface_override_material_count()):
			var original := mesh.get_active_material(surface) as StandardMaterial3D
			if original == null:
				continue
			if not copies.has(original):
				var copy := original.duplicate() as StandardMaterial3D
				copy.set_meta("orig", copy.albedo_color)
				copy.set_meta("orig_tex", copy.albedo_texture)
				copies[original] = copy
				paints.append(copy)
			mesh.set_surface_override_material(surface, copies[original])
	# Bras gauche : manche plus mince, coude caché sous l'écran
	var arm := gun.get_node_or_null("main_gauche/bras_gauche/Skeleton3D") as Skeleton3D
	if arm != null:
		var fix := BrasModifier.new()
		arm.add_child(fix)
		fix.setup(camera)
		if not hand_on_mag:
			fix.follow = 0.75
			if path.contains("fusil"):
				# Arme longue : la main est loin devant, le bras passe près de la caméra
				fix.follow = 0.6
				fix.thickness = 0.45
				fix.elbow = Vector3(-0.35, -0.5, 0.0)
		else:
			fix.gun = gun
			fix.anim = anim
			fix.magazine = gun.get_node_or_null("chargeur") as MeshInstance3D
	return {"model": root, "mats": {1: paints, 2: []}, "mag_node": null, "glb": gun, "anim": anim}


func _take_piece(file: String, piece: String) -> Node3D:
	# Sort une seule pièce d'un fichier d'accessoires (pas les autres)
	var scene := load("res://assets/armes/%s.glb" % file) as PackedScene
	if scene == null:
		return null
	var all := scene.instantiate()
	var node := all.get_node_or_null(piece) as Node3D
	if node != null:
		all.remove_child(node)
		node.owner = null
	all.free()
	return node


func _attach_piece(w: Dictionary, file: String, piece: String, where: String, tag: String) -> void:
	# Pose une pièce sur l'arme 3D : sur un point d'attache, ou sur l'arme elle-même si where est vide
	var gun := w["glb"] as Node3D
	var parent := gun if where == "" else gun.get_node_or_null(where) as Node3D
	var node := _take_piece(file, piece)
	if parent == null or node == null:
		return
	node.position = Vector3.ZERO
	for m in node.find_children("*", "MeshInstance3D", true, false) + [node]:
		if m is MeshInstance3D:
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	w[tag] = node


func _hide_part(w: Dictionary, part: String) -> void:
	var node := (w["glb"] as Node3D).get_node_or_null(part) as Node3D
	if node != null:
		node.visible = false


func _glb_mod(w: Dictionary, kind: String) -> void:
	# Les mêmes pièces qu'avant, mais avec les vrais modèles 3D posés sur les points d'attache
	match kind:
		"viseur":
			w["spread"] = float(w["spread"]) * 0.5
			if not w.has("piece_lunette"):
				_attach_piece(w, "accessoires_armes", "viseur_point_rouge", "attache_viseur", "piece_viseur")
		"poignee":
			w["recoil"] = float(w["recoil"]) * 0.6
			w["kick"] = float(w["kick"]) * 0.7
			_attach_piece(w, "accessoires_armes", "poignee_verticale", "attache_poignee", "piece_poignee")
		"chargeur" when lacks(w, "chargeur"):
			# Pistolet, armes longues : un chargeur ou un tube plus long (pas de tambour)
			w["mag"] = int(round(float(w["mag"]) * 1.5))
			w["base_mag"] = w["mag"]
			w["ammo"] = w["mag"]
		"chargeur":
			# Sur l'arme 3D, le grand chargeur est le tambour rond
			if not mag_stock.has("tambour"):
				mag_stock.append("tambour")
			set_mag_type(weapons.find(w), "tambour")
			w["ammo"] = w["mag"]
		"silencieux":
			w["silenced"] = true
			_hide_part(w, "flash_tir")
			if not w.has("piece_canon"):
				_attach_piece(w, "accessoires_armes", "silencieux", "attache_silencieux", "piece_silencieux")
				w["muzzle"] = (w["muzzle"] as Vector3) + Vector3(0, 0, -0.19)


func attach_elite(index: int, kind: String) -> void:
	# Pose le modèle 3D d'une amélioration d'élite (les chiffres sont changés ailleurs)
	var w: Dictionary = weapons[index]
	if kind == "elite_lunette":
		w["scope"] = minf(float(w.get("scope", 25.0)), 25.0)   # clic droit : viser dedans
	if not w.has("glb"):
		return
	match kind:
		"elite_canon":
			# Remplace le silencieux à l'écran (le tir reste étouffé si on en avait un)
			if w.has("piece_silencieux"):
				(w["piece_silencieux"] as Node3D).visible = false
			else:
				w["muzzle"] = (w["muzzle"] as Vector3) + Vector3(0, 0, -0.17)
				var flash := (w["glb"] as Node3D).get_node_or_null("flash_tir") as Node3D
				if flash != null:
					flash.position.z -= 0.17
			_attach_piece(w, "ameliorations_elite", "canon_lourd", "attache_silencieux", "piece_canon")
		"elite_lunette" when lacks(w, "viseur"):
			pass   # le fusil de précision garde sa grande lunette
		"elite_lunette":
			if w.has("piece_viseur"):
				(w["piece_viseur"] as Node3D).visible = false
			_attach_piece(w, "ameliorations_elite", "lunette_precision", "attache_viseur", "piece_lunette")
		"elite_detente":
			var trigger := (w["glb"] as Node3D).get_node_or_null("detente") as Node3D
			_attach_piece(w, "ameliorations_elite", "detente_rapide", "", "piece_detente")
			if trigger != null and w.has("piece_detente"):
				(w["piece_detente"] as Node3D).position = trigger.position
			_hide_part(w, "detente")
		"elite_crosse" when w.has("handgun") or w.has("long"):
			pass   # ce modèle est une crosse de mitraillette : sur les autres, seuls les chiffres changent
		"elite_crosse":
			_attach_piece(w, "ameliorations_elite", "crosse_renforcee", "", "piece_crosse")
			_hide_part(w, "crosse")
			_hide_part(w, "collier")


# ---------------------------------------------------------------- pièces à niveaux et chargeurs

func pieces_info() -> Dictionary:
	if piece_data.is_empty():
		var f := FileAccess.open("res://assets/armes/ameliorations_pieces.json", FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				piece_data = parsed
	return piece_data


func _piece_factors(piece: String, level: int) -> Dictionary:
	# Ce qu'une pièce d'un certain niveau change, en multiplicateurs
	var f := {"damage": 1.0, "interval": 1.0, "recoil": 1.0, "kick": 1.0, "spread": 1.0, "range": 1.0, "move": 1.0, "first": 1.0, "burst": 1.0}
	var all: Dictionary = pieces_info().get("pieces", {})
	if not all.has(piece):
		return f
	for side in ["avantages", "desavantages"]:
		var entries: Dictionary = all[piece][side]
		for key in entries:
			var pct := float((entries[key] as Array)[level - 1]) / 100.0
			match String(key):
				"degats_pct":
					f["damage"] *= 1.0 + pct
				"portee_pct":
					f["range"] *= 1.0 + pct
				"recul_vers_le_haut_pct":
					f["recoil"] *= 1.0 + pct
				"recul_pct":
					f["recoil"] *= 1.0 + pct
					f["kick"] *= 1.0 + pct
				"cadence_pct":
					f["interval"] /= 1.0 + pct
				"precision_pct":
					f["spread"] *= 1.0 - pct
				"vitesse_de_visee_pct", "vitesse_de_marche_en_visant_pct":
					f["move"] *= 1.0 + pct
				"precision_premier_tir_pct":
					f["first"] *= 1.0 - pct
				"dispersion_en_rafale_pct":
					f["burst"] *= 1.0 + pct
	return f


func paint_piece(gun: Node3D, piece: String, level: int) -> void:
	# Montre le niveau d'une pièce par sa couleur (niveau 1 : couleur d'origine)
	var node := gun.get_node_or_null(piece) as MeshInstance3D
	if node == null:
		return
	if level <= 1:
		node.material_override = null
		return
	var info: Dictionary = pieces_info()["niveaux"][str(level)]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(String(info["couleur"]))
	m.metallic = float(info["metallic"])
	m.roughness = float(info["roughness"])
	m.emission_enabled = true
	m.emission = m.albedo_color
	m.emission_energy_multiplier = float(info["emission"])
	node.material_override = m


func mag_mesh(w: Dictionary, type: String) -> Mesh:
	# Le modèle du chargeur court ou tambour pour cette arme (null = chargeur d'origine)
	if type == "normal" or not w.has("mag_suffix"):
		return null
	var scene := load("res://assets/armes/chargeurs.glb") as PackedScene
	if scene == null:
		return null
	var all := scene.instantiate()
	var node := all.get_node_or_null("chargeur_%s_%s" % [type, w["mag_suffix"]]) as MeshInstance3D
	var mesh: Mesh = node.mesh if node != null else null
	all.free()
	return mesh


func add_piece(piece: String, level: int) -> String:
	if not piece_stock.has(piece):
		return "Pièce inconnue."
	if (piece_stock[piece] as Array).has(level):
		return "Tu as déjà cette pièce."
	(piece_stock[piece] as Array).append(level)
	(piece_stock[piece] as Array).sort()
	_play("mag")
	return ""


func set_piece_level(index: int, piece: String, level: int) -> bool:
	# Monte sur l'arme une pièce d'un autre niveau (il faut l'avoir trouvée)
	var w: Dictionary = weapons[index]
	if not (piece_stock.get(piece, []) as Array).has(level) or lacks(w, piece):
		return false
	var old := _piece_factors(piece, int(w["levels"][piece]))
	var new := _piece_factors(piece, level)
	for stat in ["interval", "recoil", "kick", "spread", "range", "move", "first", "burst"]:
		w[stat] = float(w[stat]) / float(old[stat]) * float(new[stat])
	# Gardé avec ses décimales : on arrondit seulement au moment du tir et de l'affichage
	w["damage"] = float(w["damage"]) / float(old["damage"]) * float(new["damage"])
	w["levels"][piece] = level
	if w.has("glb"):
		paint_piece(w["glb"] as Node3D, piece, level)
	_refresh_hud()
	return true


func lacks(w: Dictionary, part: String) -> bool:
	# Certaines armes n'ont pas toutes les pièces (pas de crosse sur le pistolet, un barillet fixe sur le revolver)
	return (w.get("missing", []) as Array).has(part)


func mag_capacity(w: Dictionary, type: String) -> int:
	var base := float(w["base_mag"])
	if type == "court":
		return int(round(base * 2.0 / 3.0))
	if type == "tambour":
		return int(round(base * 5.0 / 3.0))
	return int(base)


func set_mag_type(index: int, type: String) -> bool:
	# Change le type de chargeur : court (recharge rapide), normal, ou tambour (beaucoup de balles, lent)
	var w: Dictionary = weapons[index]
	if not mag_stock.has(type) or lacks(w, "chargeur"):
		return false
	w["mag_type"] = type
	w["mag"] = mag_capacity(w, type)
	w["reload"] = float(w["base_reload"]) * (0.8 if type == "court" else (1.35 if type == "tambour" else 1.0))
	w["mag_move"] = 1.05 if type == "court" else (0.9 if type == "tambour" else 1.0)
	w["ammo"] = mini(int(w["ammo"]), int(w["mag"]))
	var spare: Array = w["mags"]
	for i in range(spare.size()):
		spare[i] = mini(int(spare[i]), int(w["mag"]))
	if w.has("glb"):
		var node := (w["glb"] as Node3D).get_node_or_null("chargeur") as MeshInstance3D
		if node != null:
			if not w.has("mag_mesh_orig"):
				w["mag_mesh_orig"] = node.mesh
			var mesh := mag_mesh(w, type)
			node.mesh = mesh if mesh != null else (w["mag_mesh_orig"] as Mesh)
	_refresh_hud()
	return true


func _war_cry() -> void:
	# Cri de guerre quand on recharge en plein combat
	if dead or not is_inside_tree():
		return
	var files := ["res://assets/voix/cri_pays_freres.wav", "res://assets/voix/cri_on_lache_pas.wav"]
	var path: String = files[cry_count % files.size()]
	cry_count += 1
	if not ResourceLoader.exists(path):
		return
	var voice := AudioStreamPlayer.new()
	voice.stream = load(path) as AudioStream
	voice.volume_db = -3.0
	add_child(voice)
	voice.play()
	voice.finished.connect(voice.queue_free)


func _in_combat() -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as Node3D
		if enemy and enemy.global_position.distance_to(global_position) < 30.0:
			return true
	return false


func _apply_skin(w: Dictionary, index: int) -> void:
	w["skin"] = index
	var skin: Dictionary = SKINS[index]
	var mats: Dictionary = w["mats"]
	for slot in [1, 2]:
		var key: String = "main" if slot == 1 else "accent"
		for m in (mats[slot] as Array):
			var mat := m as StandardMaterial3D
			mat.albedo_color = skin[key] if skin.has(key) else mat.get_meta("orig")
			if mat.has_meta("orig_tex"):
				# Arme 3D : un camouflage est une vraie image posée sur toute l'arme
				mat.albedo_texture = mat.get_meta("orig_tex")
				var camo := "res://assets/armes/camo_%s_%s.jpg" % [skin.get("camo", ""), w.get("camo_name", "")]
				if skin.has("camo") and ResourceLoader.exists(camo):
					mat.albedo_texture = load(camo) as Texture2D
					mat.albedo_color = mat.get_meta("orig")
	# Le camouflage sapin ajoute de vraies branches sur l'arme (trop grosses pour une arme de poing)
	if index == 5 and not w.has("handgun") and not w.has("branches"):
		var branches := Node3D.new()
		(w["model"] as Node3D).add_child(branches)
		var top: Vector3 = w["top"]
		var muzzle: Vector3 = w["muzzle"]
		var mk := WeaponModels.new()
		mk.mats = {1: [], 2: []}
		for i in range(7):
			var k := float(i) / 6.0
			var at := top.lerp(muzzle, 0.15 + k * 0.6) + Vector3(0.02 * (1 if i % 2 == 0 else -1), -0.01, 0)
			mk.box(branches, at, Vector3(0.006, 0.006, 0.09), Color(0.3, 0.2, 0.1), "wood", 0, Vector3(0.3, 0.6 * (1 if i % 2 == 0 else -1), 0))
			for n in range(4):
				mk.box(branches, at + Vector3(0, 0.004, -0.03 + n * 0.02), Vector3(0.05, 0.003, 0.008), Color(0.1, 0.32, 0.12), "poly", 0, Vector3(0.2, 0.5 + n * 0.4, 0.5 * (1 if i % 2 == 0 else -1)))
		w["branches"] = branches
	if w.has("branches"):
		(w["branches"] as Node3D).visible = index == 5
	_refresh_hud()


func _next_skin(w: Dictionary) -> void:
	# Passe à la peinture suivante pour l'arme en main
	# (seulement parmi les peintures déjà trouvées)
	var next := int(w["skin"])
	for i in range(SKINS.size()):
		next = (next + 1) % SKINS.size()
		if unlocked_skins.has(next):
			break
	_apply_skin(w, next)


func _select(index: int) -> void:
	if index < 0 or index >= weapons.size() or not bool(weapons[index]["owned"]):
		return
	for w in weapons:
		(w["model"] as Node3D).visible = false
		if w["mag_node"] != null:
			(w["mag_node"] as Node3D).visible = true
	current = index
	(weapons[current]["model"] as Node3D).visible = true
	if weapons[current].has("anim"):
		# Retour à la pose de repos (une recharge coupée ne doit pas rester figée)
		var rest_anim := weapons[current]["anim"] as AnimationPlayer
		rest_anim.play("tir")
		rest_anim.advance(rest_anim.get_animation("tir").length)
	if weapons[current].has("scope") and not scope_told and hud:
		scope_told = true
		get_tree().create_timer(2.5).timeout.connect(hud.show_message.bind("Clic droit tenu : viser dans la lunette   ·   Caps Lock : retenir ton souffle 3 secondes"))
	reload_left = 0.0
	shell_step = ""
	cycle_left = 0.0
	cooldown = 0.3
	# L'arme remonte depuis le bas de l'écran
	holder.position = HOLD_POS + (weapons[current]["hold"] as Vector3) + Vector3(0, -0.25, 0)
	_refresh_hud()


func give_weapon(index: int) -> void:
	# Le joueur ramasse une arme : elle devient utilisable et passe en main
	if index < 0 or index >= weapons.size():
		return
	weapons[index]["owned"] = true
	has_weapon = true
	_select(index)
	_play("mag")
	weapon_taken.emit(index)


func _best_mag(w: Dictionary) -> int:
	# Le chargeur de rechange le plus rempli (et plus rempli que celui en place), sinon -1
	var spare: Array = w["mags"]
	var best := -1
	if w.has("tube"):
		# Cartouches : on finit d'abord la boîte la plus vide
		for i in range(spare.size()):
			if int(spare[i]) > 0 and (best < 0 or int(spare[i]) < int(spare[best])):
				best = i
		return best
	var most: int = int(w["ammo"])
	for i in range(spare.size()):
		if int(spare[i]) > most:
			most = int(spare[i])
			best = i
	return best


func weapons_state() -> Array:
	# Ce qu'il faut garder des armes dans la sauvegarde
	var out: Array = []
	for w in weapons:
		out.append({"owned": w["owned"], "mods": w["mod_kinds"], "ammo": w["ammo"], "mags": w["mags"], "skin": w["skin"], "levels": w["levels"], "mag_type": w["mag_type"]})
	return out


func restore_weapon(index: int, state: Dictionary) -> void:
	# Remet une arme comme elle était dans la sauvegarde
	var w: Dictionary = weapons[index]
	w["owned"] = true
	var previous := current
	current = index
	for kind in (state.get("mods", []) as Array):
		apply_mod(String(kind))
	var saved_levels: Dictionary = state.get("levels", {})
	for piece in saved_levels:
		var lvl := int(saved_levels[piece])
		if piece_stock.has(piece) and lvl > 1:
			if not (piece_stock[piece] as Array).has(lvl):
				(piece_stock[piece] as Array).append(lvl)
			set_piece_level(index, String(piece), lvl)
	var saved_type := String(state.get("mag_type", "normal"))
	if saved_type != String(w["mag_type"]) and MAG_TYPES.has(saved_type):
		if not mag_stock.has(saved_type):
			mag_stock.append(saved_type)
		set_mag_type(index, saved_type)
	w["ammo"] = mini(int(state.get("ammo", w["ammo"])), int(w["mag"]))
	if state.has("mags"):
		var spare: Array = []
		for n in (state["mags"] as Array):
			spare.append(int(n))
		w["mags"] = spare
	_apply_skin(w, int(state.get("skin", w["skin"])))
	current = previous
	_refresh_hud()


func rest() -> void:
	# Une nuit de repos : tout revient au plein
	health = MAX_HEALTH
	mana = MAX_MANA
	stamina = MAX_STAMINA
	exhausted = false
	fill_magazines()


func fill_magazines() -> int:
	# Le soir, on remplit tous les chargeurs vides ou entamés. Renvoie combien on en a rempli.
	var filled := 0
	for w in weapons:
		if not bool(w["owned"]):
			continue
		var spare: Array = w["mags"]
		for i in range(spare.size()):
			if int(spare[i]) < int(w["mag"]):
				spare[i] = int(w["mag"])
				filled += 1
		if int(w["ammo"]) < int(w["mag"]):
			w["ammo"] = int(w["mag"])
			filled += 1
	_refresh_hud()
	return filled


func apply_mod(kind: String) -> String:
	# Monte une pièce sur l'arme en main. Renvoie "" si c'est fait, sinon la raison du refus.
	# Pièces à niveaux et chargeur court : elles vont en stock, on les monte à l'établi
	if kind.begins_with("piece_"):
		var bits := kind.split("_")
		return add_piece(bits[1], int(bits[2]))
	if kind.begins_with("plaque"):
		# « plaque » ou « plaque_3 » : des plaques d'armure de rechange
		var count := maxi(1, int(kind.trim_prefix("plaque_")))
		if plates + count > MAX_PLATES:
			return "Pas assez de place : %d plaques au maximum, tu en as %d." % [MAX_PLATES, plates]
		add_plates(count)
		_play("mag")
		return ""
	if kind == "mag_court":
		if mag_stock.has("court"):
			return "Tu as déjà un chargeur court."
		mag_stock.append("court")
		_play("mag")
		return ""
	if not has_weapon:
		return "Il te faut d'abord une arme."
	var w: Dictionary = weapons[current]
	var mods: Array = w["mods"]
	# Canne de peinture ou branche de sapin : une nouvelle peinture pour toutes les armes
	if kind.begins_with("peinture_") or kind == "sapin":
		var skin_index := 5 if kind == "sapin" else int(kind.trim_prefix("peinture_"))
		if unlocked_skins.has(skin_index):
			return "Tu as déjà cette peinture."
		unlocked_skins.append(skin_index)
		_apply_skin(w, skin_index)
		_play("mag")
		return ""
	# Chargeur vide trouvé : un chargeur de plus en stock, à remplir le soir
	if kind == "chargeur_vide":
		(w["mags"] as Array).append(0)
		_play("mag")
		_refresh_hud()
		return ""
	var names := {"viseur": "Viseur", "poignee": "Poignée", "chargeur": "Chargeur long", "silencieux": "Silencieux"}
	if not names.has(kind):
		return "Pièce inconnue."
	if mods.has(names[kind]):
		return "Cette arme a déjà cette pièce."
	if kind == "viseur" and lacks(w, "viseur"):
		return "Cette arme a déjà sa grande lunette. Prends une autre arme en main."
	if kind == "chargeur" and w.has("drum"):
		return "Le revolver garde son barillet de 6 coups. Prends une autre arme en main."
	if w.has("glb"):
		_glb_mod(w, kind)
		mods.append(names[kind])
		(w["mod_kinds"] as Array).append(kind)
		_play("mag")
		_refresh_hud()
		return ""
	var model := w["model"] as Node3D
	var part := Node3D.new()   # à part, pour pouvoir le démonter
	model.add_child(part)
	w["piece_" + kind] = part
	var mk := WeaponModels.new()
	mk.mats = {1: [], 2: []}
	var dark := Color(0.06, 0.06, 0.07)
	match kind:
		"viseur":
			# Viseur point rouge : tirs deux fois plus précis
			w["spread"] = float(w["spread"]) * 0.5
			var t: Vector3 = w["top"]
			mk.box(part, t + Vector3(0, 0.006, 0), Vector3(0.026, 0.012, 0.05), dark, "poly")
			mk.box(part, t + Vector3(-0.014, 0.03, 0), Vector3(0.003, 0.036, 0.04), dark, "poly")
			mk.box(part, t + Vector3(0.014, 0.03, 0), Vector3(0.003, 0.036, 0.04), dark, "poly")
			mk.box(part, t + Vector3(0, 0.049, 0), Vector3(0.031, 0.003, 0.04), dark, "poly")
			mk.box(part, t + Vector3(0, 0.03, -0.01), Vector3(0.003, 0.003, 0.0005), Color(1, 0.1, 0.1), "poly", 0, Vector3.ZERO, 6.0)
		"poignee":
			# Poignée avant : moins de recul
			w["recoil"] = float(w["recoil"]) * 0.6
			w["kick"] = float(w["kick"]) * 0.7
			var u: Vector3 = w["under"]
			mk.box(part, u + Vector3(0, -0.006, 0), Vector3(0.028, 0.012, 0.04), dark, "poly")
			mk.box(part, u + Vector3(0, -0.055, 0.006), Vector3(0.024, 0.09, 0.028), dark, "poly", 0, Vector3(0.12, 0, 0))
		"chargeur":
			# Chargeur long : moitié plus de munitions
			w["mag"] = int(round(float(w["mag"]) * 1.5))
			w["base_mag"] = int(round(float(w["base_mag"]) * 1.5))
			w["ammo"] = w["mag"]
			if w["mag_node"] != null:
				(w["mag_node"] as Node3D).scale *= 1.3
		"silencieux":
			# Silencieux : tir étouffé, sans flamme
			w["silenced"] = true
			var mz: Vector3 = w["muzzle"]
			mk.tube(part, mz + Vector3(0, 0, -0.085), 0.017, 0.17, dark, "steel")
			w["muzzle"] = mz + Vector3(0, 0, -0.17)
	mods.append(names[kind])
	(w["mod_kinds"] as Array).append(kind)
	_play("mag")
	_refresh_hud()
	return ""


func mount_accessory(kind: String) -> bool:
	# Monte sur l'arme en main un accessoire gardé en réserve
	if int(acc_stock.get(kind, 0)) <= 0 or apply_mod(kind) != "":
		return false
	acc_stock[kind] = int(acc_stock[kind]) - 1
	return true


func remove_accessory(kind: String) -> bool:
	# Démonte un accessoire de l'arme en main : il va en réserve et peut servir à une autre arme
	var w: Dictionary = weapons[current]
	if not acc_stock.has(kind) or not (w["mod_kinds"] as Array).has(kind):
		return false
	var tag := "piece_" + kind
	var had_model := w.has(tag)
	if had_model:
		(w[tag] as Node3D).queue_free()
		w.erase(tag)
	match kind:
		"viseur":
			w["spread"] = float(w["spread"]) / 0.5
		"poignee":
			w["recoil"] = float(w["recoil"]) / 0.6
			w["kick"] = float(w["kick"]) / 0.7
		"silencieux":
			w["silenced"] = false
			if had_model:
				w["muzzle"] = (w["muzzle"] as Vector3) + Vector3(0, 0, 0.19 if w.has("glb") else 0.17)
			if w.has("glb"):
				var flash := (w["glb"] as Node3D).get_node_or_null("flash_tir") as Node3D
				if flash != null:
					flash.visible = true
				if had_model and w.has("piece_canon"):
					# Le canon lourd était derrière le silencieux : le tir sort maintenant de lui
					w["muzzle"] = (w["muzzle"] as Vector3) + Vector3(0, 0, -0.17)
					if flash != null:
						flash.position.z -= 0.17
	(w["mods"] as Array).erase({"viseur": "Viseur", "poignee": "Poignée", "silencieux": "Silencieux"}[kind])
	(w["mod_kinds"] as Array).erase(kind)
	acc_stock[kind] = int(acc_stock[kind]) + 1
	_play("mag")
	_refresh_hud()
	return true


# ---------------------------------------------------------------- entrées

func _unhandled_input(event: InputEvent) -> void:
	if frozen:
		return
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and captured:
		var mm := event as InputEventMouseMotion
		var sens := MOUSE_SENS * camera.fov / FOV      # la souris ralentit avec le zoom
		rotate_y(-mm.relative.x * sens)
		camera.rotation.x = clampf(camera.rotation.x - mm.relative.y * sens, -1.5, 1.5)
	elif event.is_action_pressed("ui_cancel"):
		get_parent().call("open_pause")
	elif event is InputEventMouseButton and event.is_pressed() and not captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _update_aim(delta: float) -> void:
	# Clic droit tenu avec une arme à lunette : la vue zoome, puis on voit à travers la lunette
	var w: Dictionary = weapons[current] if has_weapon else {}
	var held := hold_aim or (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed("aim"))
	var ready := held and has_weapon and not frozen and not dead and reload_left <= 0.0 and cast_time < 0.0 and plate_time < 0.0
	var want := ready and w.has("scope")
	var iron := ready and not w.has("scope")
	aim = move_toward(aim, 1.0 if iron else 0.0, delta * 6.0)
	if hud:
		hud.call("set_aim", aim > 0.6)
	if want and w.has("pull") and cooldown > 0.0 and since_shot < 2.0:
		want = false      # il faut manœuvrer la culasse entre deux tirs
	var goal: float = FOV + (7.0 if fast else 0.0)
	if want:
		goal = float(w["scope"])
	elif iron:
		goal = AIM_FOV
	camera.fov = lerpf(camera.fov, goal, minf(1.0, delta * 14.0)) if absf(camera.fov - goal) > 0.05 else goal
	var through := camera.fov < 33.0
	if through != scoped:
		scoped = through
		holder.visible = not scoped
		camera.set_cull_mask_value(11, not scoped)   # pas d'étiquettes d'objets géantes dans la lunette
		if hud:
			hud.call("set_scope", scoped)
	# Petit tremblement  ; un appui sur Caps Lock retient le souffle trois secondes
	var shake := Vector2.ZERO
	if scoped:
		aim_clock += delta
		if Input.is_action_just_pressed("sprint"):
			holding_breath = not holding_breath
		holding_breath = holding_breath and breath > 0.0
		var holding := holding_breath
		breath = maxf(0.0, breath - delta) if holding else minf(BREATH, breath + delta * 0.6)
		if not holding:
			shake = Vector2(sin(aim_clock * 0.9), sin(aim_clock * 1.3)) * 0.0025
	else:
		holding_breath = false
		breath = minf(BREATH, breath + delta * 0.6)
	var next := sway.lerp(shake, minf(1.0, delta * 6.0))
	if next != sway:
		rotate_y(next.x - sway.x)
		camera.rotation.x = clampf(camera.rotation.x + next.y - sway.y, -1.5, 1.5)
		sway = next


func _physics_process(delta: float) -> void:
	_update_aim(delta)
	if dead or frozen:
		_move_clip("repos", 1.0)
		return

	# Déplacement
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	# Courir vide l'endurance ; à zéro, il faut reprendre son souffle
	# Caps Lock est un interrupteur (décidé par Alex) : un appui pour courir, deux appuis rapides pour
	# sprinter, un autre appui pour marcher. Viser fait une pause ; s'arrêter ou s'essouffler coupe la course.
	sprint_ago += delta
	idle = idle + delta if input == Vector2.ZERO else 0.0
	if Input.is_action_just_pressed("sprint") and not scoped:
		if pace < 2 and sprint_ago < DOUBLE_TAP:
			pace = 2
		else:
			pace = 1 if pace == 0 else 0
		sprint_ago = 0.0
		idle = 0.0
	if exhausted or idle > STOP_RUN:
		pace = 0
	var sprinting: bool = pace > 0 and input != Vector2.ZERO and not scoped and aim < 0.3
	fast = sprinting and pace == 2 and input.y < 0.0
	if sprinting:
		stamina = maxf(0.0, stamina - (27.0 if fast else 16.0) * delta)
		if stamina <= 0.0:
			exhausted = true
	else:
		stamina = minf(MAX_STAMINA, stamina + 9.0 * delta)
		if stamina >= 30.0:
			exhausted = false
	if hud:
		hud.call("set_stamina", stamina, exhausted)
	var speed: float = WALK_SPEED
	if sprinting:
		speed = FAST_SPEED if fast else SPRINT_SPEED
	speed *= lerpf(1.0, 0.6, aim)   # on marche moins vite en visant
	if has_weapon:
		# Les pièces lourdes et le tambour ralentissent un peu
		speed *= float(weapons[current]["move"]) * float(weapons[current]["mag_move"])
	if scoped:
		speed *= 0.4
	if plate_time >= 0.0:
		speed *= 0.6   # on marche moins vite en mettant une plaque
	if dir != Vector3.ZERO:
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed)
		velocity.z = move_toward(velocity.z, 0.0, speed)
	move_and_slide()
	var clip := "repos"
	if dir != Vector3.ZERO and is_on_floor():
		clip = "course_visee" if aim > 0.3 or scoped else "course"
		# On relève l'arme pour tirer, recharger ou mettre une plaque
		if fast and since_shot > 0.5 and reload_left <= 0.0 and plate_time < 0.0 and cast_time < 0.0:
			clip = "sprint_poing" if weapons[current]["hold"] == HANDGUN_HOLD else "sprint"
	_move_clip(clip, clampf(speed / (SPRINT_SPEED if clip.begins_with("sprint") else WALK_SPEED), 0.5, 1.4))

	# Régénération lente de la vie après 5 secondes sans dégât
	since_hit += delta
	if since_hit > 5.0 and health < MAX_HEALTH:
		health = minf(MAX_HEALTH, health + 8.0 * delta)
		_refresh_hud()

	# La mana revient toute seule
	if mana < MAX_MANA:
		mana = minf(MAX_MANA, mana + 6.0 * delta)
		_refresh_hud()

	_update_cast(delta)
	_update_plate(delta)
	_update_weapon(delta)


func _move_clip(clip: String, pace: float) -> void:
	move_anim.speed_scale = pace if clip != "repos" else 1.0
	if move_anim.current_animation != clip:
		move_anim.play(clip, 0.12 if since_shot < 0.5 else 0.25)
	if clip == "repos":
		return
	# Un pas au quart et aux trois quarts de l'animation
	var step := int(move_anim.current_animation_position / move_anim.current_animation_length * 2.0 + 0.5) % 2
	if step != last_step:
		last_step = step
		step_sound.stream = Sons.pick("pas_herbe", 4)
		step_sound.pitch_scale = randf_range(0.92, 1.08)
		step_sound.play()


func _update_weapon(delta: float) -> void:
	if not has_weapon:
		return
	var w: Dictionary = weapons[current]
	cooldown = maxf(0.0, cooldown - delta)
	since_shot += delta
	cycle_left = maxf(0.0, cycle_left - delta)

	# Fin du rechargement
	if reload_left > 0.0:
		reload_left -= delta
		if shell_step != "" and Input.is_action_just_pressed("shoot"):
			shell_stop = true
		if reload_left <= 0.0 and shell_step != "":
			_next_shell(w)
		elif reload_left <= 0.0:
			# On échange le chargeur : celui qu'on retire reste en stock avec ses balles
			var best := _best_mag(w)
			if best >= 0:
				var spare: Array = w["mags"]
				var old: int = int(w["ammo"])
				w["ammo"] = int(spare[best])
				spare[best] = old
			_refresh_hud()

	# Changement d'arme
	for i in range(weapons.size()):
		if plate_time < 0.0 and Input.is_action_just_pressed("weapon_%d" % (i + 1)) and i != current:
			_select(i)
			return

	if plate_time >= 0.0:
		# Les deux mains sont prises : ni tir, ni recharge, ni magie
		_animate_weapon(w, delta)
		return
	if Input.is_action_just_pressed("reload"):
		_start_reload(w)
	if Input.is_action_just_pressed("skin"):
		_next_skin(w)

	# Magie : X choisit, E lance (sauf s'il y a quelque chose à prendre ou quelqu'un à qui répondre)
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if Input.is_action_just_pressed("magic_next") and cast_time < 0.0:
		next_magic()
	if Input.is_action_just_pressed("interact") and not _something_near():
		cast_magic()
	# Raccourcis : Q pour l'eau, F pour le cœur
	# Sort d'eau : redonne toute l'énergie (endurance) pour courir
	if Input.is_action_just_pressed("spell_heal") and mana >= HEAL_COST and stamina < MAX_STAMINA:
		if _start_cast("water"):
			mana -= HEAL_COST
	# Sort du cœur : santé et magie au plein, seulement dans un lieu sûr, en 30 secondes
	if Input.is_action_just_pressed("spell_heart") and (health < MAX_HEALTH or mana < MAX_MANA):
		_start_cast("heart")

	# Tir
	var wants: bool = Input.is_action_pressed("shoot") if bool(w["auto"]) else Input.is_action_just_pressed("shoot")
	if captured and wants and cooldown <= 0.0 and reload_left <= 0.0 and cast_time < 0.0:
		if int(w["ammo"]) > 0:
			_fire(w)
		elif _best_mag(w) >= 0:
			_start_reload(w)
		elif Input.is_action_just_pressed("shoot"):
			_play("empty")

	_animate_weapon(w, delta)


func _animate_weapon(w: Dictionary, delta: float) -> void:
	# Le recul de la caméra redescend en partie tout seul
	if recoil_recover > 0.0:
		var step := minf(recoil_recover, delta * 0.25)
		camera.rotation.x -= step
		recoil_recover -= step

	kick = move_toward(kick, 0.0, delta * 0.45)
	flash_light.light_energy = move_toward(flash_light.light_energy, 0.0, delta * 80.0)
	if flash_time > 0.0:
		flash_time -= delta
		flash_mesh.visible = flash_time > 0.0

	# Position et inclinaison de l'arme : le recul (les pas : voir _move_clip)
	var pos := HOLD_POS + (w["hold"] as Vector3) + Vector3(0, 0, kick)
	var rot := Vector3(kick * 1.8, 0, 0)

	# Rechargement : l'arme bascule, le chargeur disparaît puis revient
	var mag_node := w["mag_node"] as Node3D
	if reload_left > 0.0 and not w.has("anim"):
		var p := 1.0 - reload_left / float(w["reload"])
		var dip := sin(p * PI)
		pos.y -= 0.07 * dip
		rot.x += 0.35 * dip
		rot.z += 0.55 * dip
		if mag_node != null and not bool(w["bolt"]):
			mag_node.visible = p < 0.25 or p > 0.6
	elif mag_node != null:
		mag_node.visible = true

	# Arme à verrou : on manœuvre la culasse après chaque tir
	if cycle_left > 0.0:
		var c := sin((1.0 - cycle_left / 0.75) * PI)
		rot.z -= 0.3 * c
		rot.x += 0.08 * c
		pos.z += 0.03 * c

	# Viser : la mire vient se placer juste devant l'œil
	if aim > 0.0:
		var k := smoothstep(0.0, 1.0, aim)
		var eye := Vector3(0, -_sight_height(w), HOLD_POS.z + (w["hold"] as Vector3).z + float(w.get("aim_z", 0.0)))
		eye.z += kick * 0.6
		pos = pos.lerp(eye, k)
		rot = rot.lerp(Vector3(kick * 0.25, 0, 0), k)

	# Pendant un sort, l'arme est rangée vers le bas
	pos.y -= 0.5 * cast_lower
	rot.x -= 0.7 * cast_lower
	rot.z += 0.4 * cast_lower

	var blend := minf(1.0, delta * 16.0)
	holder.position = holder.position.lerp(pos, blend)
	holder.rotation = holder.rotation.lerp(rot, blend)


func _sight_height(w: Dictionary) -> float:
	# Hauteur de la ligne de mire au-dessus du canon ; le viseur point rouge est plus haut
	if (w["mod_kinds"] as Array).has("viseur"):
		return (w["top"] as Vector3).y + (0.036 if w.has("glb") else 0.03)
	return float(w["sight"])


func _start_reload(w: Dictionary) -> void:
	if cast_time >= 0.0:
		return
	if reload_left > 0.0 or int(w["ammo"]) >= int(w["mag"]) or _best_mag(w) < 0:
		return
	if w.has("tube"):
		shell_stop = false
		_shell_anim(w, "debut")
		if _in_combat():
			get_tree().create_timer(0.5).timeout.connect(_war_cry)
		_refresh_hud()
		return
	var time := float(w["reload"])
	reload_left = time
	cycle_left = 0.0
	if w.has("anim"):
		# Arme 3D : animation de recharge ; en plein combat, la recharge avec le cri de guerre
		var player_anim := w["anim"] as AnimationPlayer
		var which := "recharge_combat" if _in_combat() else "recharge_speciale"
		var rate := player_anim.get_animation(which).length / time
		player_anim.stop()
		player_anim.play(which, -1, rate)
		if which == "recharge_combat":
			get_tree().create_timer(2.95 / rate).timeout.connect(_war_cry)
	_play_later("mag", time * 0.25)
	_play_later("mag", time * 0.6)
	_play_later("bolt", time * 0.88)
	_refresh_hud()


func _shell_anim(w: Dictionary, step: String) -> void:
	var anim := w["anim"] as AnimationPlayer
	shell_step = step
	anim.stop()
	anim.play("recharge_" + step)
	reload_left = anim.get_animation("recharge_" + step).length


func _next_shell(w: Dictionary) -> void:
	# Fusil à pompe : une cartouche à la fois, et on peut s'arrêter pour tirer
	if shell_step == "cartouche":
		var box := _best_mag(w)
		if box >= 0:
			(w["mags"] as Array)[box] = int((w["mags"] as Array)[box]) - 1
			w["ammo"] = int(w["ammo"]) + 1
	if shell_step == "fin" or (shell_stop and int(w["ammo"]) > 0):
		shell_step = ""
		reload_left = 0.0
	elif int(w["ammo"]) < int(w["mag"]) and _best_mag(w) >= 0:
		_shell_anim(w, "cartouche")
		_play_later("mag", 0.35)
	else:
		_shell_anim(w, "fin")
		_play_later("bolt", 0.35)
		_play_later("bolt", 0.55)
	_refresh_hud()


func _fire(w: Dictionary) -> void:
	w["ammo"] = int(w["ammo"]) - 1
	cooldown = float(w["interval"])
	kick = float(w["kick"])
	var color: Color = w["tracer"]
	var muzzle: Vector3 = w["muzzle"]
	var silenced := bool(w["silenced"])
	_play("shot_silenced" if silenced else String(w["sound"]))
	if w.has("anim"):
		var shot := w["anim"] as AnimationPlayer
		shot.stop()
		shot.play("tir")

	# Flamme et lueur au bout du canon
	flash_light.position = muzzle + Vector3(0, 0, -0.1)
	flash_light.light_color = color
	flash_light.light_energy = 6.0
	(flash_mesh.mesh as SphereMesh).material = _glow_material(color)
	flash_mesh.position = muzzle + Vector3(0, 0, -0.07)
	flash_mesh.scale = Vector3(rng.randf_range(0.7, 1.3), rng.randf_range(0.7, 1.3), rng.randf_range(1.8, 3.2))
	flash_mesh.rotation.z = rng.randf_range(0.0, TAU)
	flash_mesh.visible = true
	flash_time = 0.04
	if silenced:
		# Avec un silencieux : presque pas de lueur, pas de flamme
		flash_light.light_energy = 0.4
		flash_mesh.visible = false
		flash_time = 0.0

	# La balle part là où on visait, avant que le recul relève la vue
	var cam_basis := camera.global_transform.basis

	# Recul : la caméra monte, et dévie un peu sur le côté
	var up := float(w["recoil"]) * lerpf(1.0, 0.7, aim)
	camera.rotation.x = clampf(camera.rotation.x + up, -1.5, 1.5)
	rotate_y(rng.randf_range(-up, up) * 0.35)
	recoil_recover += up * 0.65

	# Arme à verrou : animation et bruit de la culasse, puis la douille sort
	if bool(w["bolt"]):
		cycle_left = 0.75
		_play_later("bolt", 0.3)
		_play_later("bolt", 0.6)
		if bool(w["shell"]):
			get_tree().create_timer(0.35).timeout.connect(_eject_shell)
	elif bool(w["shell"]):
		_eject_shell()

	for delay in (w.get("after", []) as Array):
		_play_later("bolt", float(delay))

	# Raycast depuis le centre de l'écran, avec une petite dispersion
	var spread := float(w["spread"])
	# Premier tir (après une pause) ou rafale : la détente change la dispersion
	spread *= float(w["first"]) if since_shot > 0.4 else float(w["burst"])
	since_shot = 0.0
	if Vector2(velocity.x, velocity.z).length() > 1.0:
		spread *= 1.25 if w.has("pellets") else 2.0
	spread *= lerpf(1.0, 0.3, aim)   # en visant, les balles sont bien plus groupées
	if scoped:
		spread = 0.0
	var touched := false
	for pellet in range(int(w.get("pellets", 1))):
		touched = _shoot_ray(w, cam_basis, spread, muzzle, color) or touched
	if touched and hud:
		hud.call("show_hit")
	_refresh_hud()


func _shoot_ray(w: Dictionary, cam_basis: Basis, spread: float, muzzle: Vector3, color: Color) -> bool:
	# Une balle, ou un plomb du fusil à pompe. Renvoie vrai si on a touché quelqu'un.
	var touched := false
	var forward := (-cam_basis.z + cam_basis.x * rng.randf_range(-spread, spread) + cam_basis.y * rng.randf_range(-spread, spread)).normalized()
	var from := camera.global_position
	var end_pos := from + forward * float(w["range"])
	var query := PhysicsRayQueryParameters3D.create(from, end_pos)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		end_pos = hit["position"]
		var col: Object = hit["collider"]
		if col != null and col.has_method("take_damage") and not (col as Node).is_in_group("allies"):
			col.call("take_damage", int(round(float(w["damage"]))), end_pos)
			touched = true
		_spawn_impact(end_pos, color)
	_spawn_tracer(holder.to_global(muzzle), end_pos, color)
	return touched


func _eject_shell() -> void:
	# Une douille en laiton saute sur la droite et tombe au sol
	if dead or not is_inside_tree():
		return
	var shell := RigidBody3D.new()
	shell.collision_layer = 0   # invisible pour les tirs
	shell.collision_mask = 1
	shell.mass = 0.02
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.008
	cs.shape = shape
	shell.add_child(cs)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.005
	cm.bottom_radius = 0.006
	cm.height = 0.035
	cm.radial_segments = 8
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.8, 0.6, 0.2)
	m.metallic = 0.9
	m.roughness = 0.3
	cm.material = m
	mi.mesh = cm
	mi.rotation.x = PI / 2.0
	shell.add_child(mi)
	get_parent().add_child(shell)
	shell.global_position = holder.to_global(Vector3(0.03, 0.04, -0.02))
	var cam_basis := camera.global_transform.basis
	shell.linear_velocity = velocity + cam_basis.x * rng.randf_range(1.8, 2.6) + cam_basis.y * rng.randf_range(1.2, 2.0)
	shell.angular_velocity = Vector3(rng.randf_range(-20, 20), rng.randf_range(-20, 20), rng.randf_range(-20, 20))
	get_tree().create_timer(2.5).timeout.connect(shell.queue_free)


# ---------------------------------------------------------------- magie

func _hand_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	bm.material = m
	mi.mesh = bm
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _build_hand(side: float) -> Node3D:
	# side = -1 pour la main gauche, +1 pour la droite. La paume regarde vers l'intérieur.
	var glove := Color(0.52, 0.43, 0.29)
	var pad := Color(0.3, 0.25, 0.17)
	var sleeve := Color(0.2, 0.24, 0.17)
	var hand := Node3D.new()
	_hand_box(hand, Vector3(side * 0.012, -0.02, 0.24), Vector3(0.075, 0.085, 0.36), sleeve)        # avant-bras
	_hand_box(hand, Vector3(side * 0.008, -0.005, 0.06), Vector3(0.062, 0.09, 0.05), pad)           # poignet
	_hand_box(hand, Vector3(0, 0, 0), Vector3(0.03, 0.1, 0.095), glove)                             # paume
	_hand_box(hand, Vector3(side * 0.017, 0, 0), Vector3(0.008, 0.07, 0.06), pad)                   # renfort du dos de la main
	for i in range(4):
		# Doigts : deux phalanges, repliées vers l'intérieur
		var y := 0.037 - i * 0.025
		_hand_box(hand, Vector3(-side * 0.012, y, -0.07), Vector3(0.02, 0.021, 0.055), glove, Vector3(0, side * 0.45, 0))
		_hand_box(hand, Vector3(-side * 0.038, y, -0.105), Vector3(0.018, 0.019, 0.045), glove, Vector3(0, side * 1.0, 0))
	_hand_box(hand, Vector3(-side * 0.02, 0.062, -0.02), Vector3(0.022, 0.022, 0.06), glove, Vector3(0.5, side * 0.6, 0))  # pouce
	hand.rotation = Vector3(0.35, 0, side * 0.2)
	return hand


func _build_hands() -> void:
	hands = Node3D.new()
	hands.visible = false
	camera.add_child(hands)
	hand_left = _build_hand(-1.0)
	hand_right = _build_hand(1.0)
	hands.add_child(hand_left)
	hands.add_child(hand_right)

	# La boule de feu qui grossit entre les mains : un cœur clair dans une enveloppe orange
	charge_ball = MeshInstance3D.new()
	var outer := SphereMesh.new()
	outer.radius = 0.085
	outer.height = 0.17
	var om := _glow_material(Color(1.0, 0.4, 0.05))
	om.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	om.albedo_color.a = 0.7
	outer.material = om
	charge_ball.mesh = outer
	charge_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	charge_ball.position = Vector3(0, 0.03, -0.05)
	charge_ball.visible = false
	hands.add_child(charge_ball)
	var core := MeshInstance3D.new()
	var inner := SphereMesh.new()
	inner.radius = 0.05
	inner.height = 0.1
	inner.material = _glow_material(Color(1.0, 0.9, 0.5))
	core.mesh = inner
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	charge_ball.add_child(core)

	charge_light = OmniLight3D.new()
	charge_light.light_color = Color(1.0, 0.55, 0.2)
	charge_light.omni_range = 6.0
	charge_light.light_energy = 0.0
	charge_light.position = charge_ball.position
	hands.add_child(charge_light)


func next_magic() -> void:
	magic = MAGICS[(MAGICS.find(magic) + 1) % MAGICS.size()]
	_play("mag")
	_refresh_hud()


func _something_near() -> bool:
	# E sert d'abord à prendre, ouvrir ou répondre
	# (le petit délai : l'objet vient peut-être d'être pris avec ce même appui)
	var now := Time.get_ticks_msec()
	if now - busy_at < 250 or (hud and now - int(hud.get("hint_at")) < 250):
		return true
	for a in get_tree().get_nodes_in_group("allies"):
		if bool((a as Node).call("wants_answer")):
			return true
	return false


func cast_magic() -> bool:
	# Lance la magie choisie. Renvoie vrai si le sort commence.
	var cost: float = {"fire": FIREBALL_COST, "water": HEAL_COST, "heart": 0.0, "camp": CAMP_COST}[magic]
	var why := ""
	if mana < cost:
		why = "Pas assez de magie. Elle revient toute seule."
	elif magic == "water" and stamina >= MAX_STAMINA:
		why = "Ton énergie est déjà au plein."
	elif magic == "heart" and health >= MAX_HEALTH and mana >= MAX_MANA:
		why = "Ta santé et ta magie sont déjà au plein."
	elif magic == "camp" and not _is_safe():
		why = "Pas à l'abri : un ennemi est trop près, ou tu viens d'être touché."
	elif magic == "camp" and (get_parent().call("base_spot") as Vector3) == Vector3.INF:
		why = "Pas assez de place ici pour le camp. Trouve un terrain dégagé."
	if why != "":
		if hud:
			hud.call("show_message", why)
		return false
	if not _start_cast(magic):
		return false
	if magic != "camp":
		mana -= cost      # le camp se paye seulement une fois bâti
	return true


func _start_cast(kind: String = "fire") -> bool:
	# Commence le sort : l'arme se range et les mains apparaissent
	if cast_time >= 0.0 or reload_left > 0.0:
		return false
	if kind == "heart" and not _is_safe():
		if hud:
			hud.call("show_message", "Soin impossible : danger tout près. Trouve un lieu sûr.")
		return false
	cast_kind = kind
	cast_grow = {"heart": HEART_TIME, "camp": CAMP_TIME}.get(kind, CAST_GROW)
	# Couleurs de la boule : feu orange ou eau bleue
	var outer_color := Color(1.0, 0.4, 0.05, 0.7)
	var core_color := Color(1.0, 0.9, 0.5)
	if kind == "water":
		outer_color = Color(0.15, 0.5, 1.0, 0.6)
		core_color = Color(0.7, 0.95, 1.0)
	elif kind == "heart":
		outer_color = Color(1.0, 0.15, 0.35, 0.6)
		core_color = Color(1.0, 0.75, 0.8)
	elif kind == "camp":
		outer_color = Color(0.25, 0.9, 0.35, 0.6)
		core_color = Color(0.85, 1.0, 0.75)
	var outer := (charge_ball.mesh as SphereMesh).material as StandardMaterial3D
	outer.albedo_color = outer_color
	outer.emission = Color(outer_color.r, outer_color.g, outer_color.b)
	var core := ((charge_ball.get_child(0) as MeshInstance3D).mesh as SphereMesh).material as StandardMaterial3D
	core.albedo_color = core_color
	core.emission = core_color
	charge_light.light_color = Color(outer_color.r, outer_color.g, outer_color.b)
	cast_time = 0.0
	cast_fired = false
	hands.visible = true
	return true


func _update_cast(delta: float) -> void:
	if cast_time < 0.0:
		cast_lower = move_toward(cast_lower, 1.0 if plate_time >= 0.0 else 0.0, delta * 5.0)
		return
	cast_time += delta
	var t := cast_time

	# Le soin du cœur s'arrête net si le danger revient
	if cast_kind in ["heart", "camp"] and not cast_fired:
		if not _is_safe():
			_cancel_cast("Soin interrompu : danger !" if cast_kind == "heart" else "Camp interrompu : danger !")
			return
		var left := maxf(0.0, CAST_RISE + cast_grow - t)
		if hud:
			hud.call("set_channel", ("Soin du cœur : %d s" if cast_kind == "heart" else "Camp de base : %d s") % int(ceilf(left)))
	var rise := clampf(t / CAST_RISE, 0.0, 1.0)
	var grow := clampf((t - CAST_RISE) / cast_grow, 0.0, 1.0)
	var push := clampf((t - CAST_RISE - cast_grow) / CAST_PUSH, 0.0, 1.0)
	var leave := clampf((t - CAST_RISE - cast_grow - CAST_PUSH) / CAST_LEAVE, 0.0, 1.0)
	cast_lower = rise * (1.0 - leave)

	# Les mains montent, s'écartent quand la boule grossit, puis poussent vers l'avant
	# Le feu est poussé vers l'avant ; l'eau est ramenée vers soi
	var push_dir := 1.0 if cast_kind == "fire" else -1.1
	hands.position = Vector3(0, -0.2 - 0.35 * (1.0 - rise) - 0.4 * leave, -0.42 - 0.14 * push_dir * push * (1.0 - leave))
	var gap := 0.085 + 0.06 * grow + 0.04 * push
	hand_left.position.x = -gap
	hand_right.position.x = gap

	if not cast_fired:
		# La boule grossit petit à petit, en tremblant un peu
		charge_ball.visible = grow > 0.0
		var size := lerpf(0.06, 1.0, grow) * (1.0 + sin(t * 45.0) * 0.05)
		if cast_kind == "heart":
			# La boule bat comme un cœur
			size = lerpf(0.35, 1.0, grow) * (1.0 + 0.14 * pow(absf(sin(t * 3.6)), 6.0))
		charge_ball.scale = Vector3.ONE * size
		charge_light.light_energy = 3.5 * grow
		if push >= 0.6:
			cast_fired = true
			charge_ball.visible = false
			charge_light.light_energy = 0.0
			if cast_kind == "water":
				_apply_water()
			elif cast_kind == "heart":
				_apply_heart()
			elif cast_kind == "camp":
				mana = maxf(0.0, mana - CAMP_COST)
				if hud:
					hud.call("set_channel", "")
				get_parent().call("build_base")
				_refresh_hud()
			else:
				_cast_fireball()

	if leave >= 1.0:
		cast_time = -1.0
		hands.visible = false


func _is_safe() -> bool:
	# Lieu sûr : aucun coup reçu depuis 5 secondes et aucun ennemi à proximité
	if since_hit < 5.0:
		return false
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as Node3D
		if enemy and enemy.global_position.distance_to(global_position) < SAFE_DISTANCE:
			return false
	return true


func _cancel_cast(reason: String) -> void:
	cast_time = -1.0
	cast_fired = false
	hands.visible = false
	charge_ball.visible = false
	charge_light.light_energy = 0.0
	if hud:
		hud.call("set_channel", "")
		hud.call("show_message", reason)


func _apply_water() -> void:
	# L'eau redonne toute l'énergie pour courir
	stamina = MAX_STAMINA
	exhausted = false
	if hud:
		hud.call("flash_heal")
	_refresh_hud()


func _apply_heart() -> void:
	# Le cœur remet la santé et la magie au plein
	health = MAX_HEALTH
	mana = MAX_MANA
	if hud:
		hud.call("set_channel", "")
		hud.call("flash_heart")
		hud.call("show_message", "Santé et magie au plein.")
	_refresh_hud()


func _cast_fireball() -> void:
	# La boule quitte les mains et file vers le centre de l'écran
	since_shot = 0.0
	var ball: Node3D = FireballScript.new()
	var forward := -camera.global_transform.basis.z
	ball.set("direction", forward)
	ball.set("caster_rid", get_rid())
	get_parent().add_child(ball)
	ball.global_position = camera.global_position + forward * 0.7
	_refresh_hud()


func _glow_material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 3.0
	return m


func _spawn_tracer(from: Vector3, to: Vector3, color: Color) -> void:
	var length := from.distance_to(to)
	if length < 0.5:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.012, 0.012, length)
	bm.material = _glow_material(color)
	mi.mesh = bm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(mi)
	var dir := (to - from).normalized()
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	mi.look_at_from_position((from + to) * 0.5, to, up)
	get_tree().create_timer(0.05).timeout.connect(mi.queue_free)


func _spawn_impact(pos: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.04
	sm.height = 0.08
	sm.material = _glow_material(color)
	mi.mesh = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(mi)
	mi.global_position = pos
	get_tree().create_timer(0.3).timeout.connect(mi.queue_free)


# ---------------------------------------------------------------- vie

func layers() -> int:
	# Couches encore sur le gilet (une plaque entamée compte)
	return int(ceilf(armor / PLATE))


func add_plates(count: int) -> int:
	# Range des plaques de rechange. Renvoie combien on a pu en prendre.
	var got := mini(count, MAX_PLATES - plates)
	plates += got
	_refresh_hud()
	return got


func start_plate() -> bool:
	# Touche V : glisse une plaque dans le gilet
	if dead or frozen or plate_time >= 0.0 or cast_time >= 0.0 or reload_left > 0.0:
		return false
	if armor >= PLATE * MAX_LAYERS:
		if hud:
			hud.call("show_message", "Ton gilet a déjà ses 3 couches.")
		return false
	if plates <= 0:
		if hud:
			hud.call("show_message", "Plus de plaque d'armure.\nCherche sur les soldats, dans les coffres ou au magasin.")
		return false
	plate_time = 0.0
	if plate_model == null:
		plate_model = _build_plate()
		camera.add_child(plate_model)
	plate_anim.play("poser_plaque", -1.0, 0.0)
	plate_anim.seek(0.0, true)
	plate_model.visible = true
	return true


func _build_plate() -> Node3D:
	# Les deux mains et la plaque (modèle de l'autre Claude), posés à l'endroit de la caméra
	var model := (load("res://assets/objets/armure_fps.glb") as PackedScene).instantiate() as Node3D
	for m in model.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(m as MeshInstance3D).extra_cull_margin = 2.0   # sinon les bras disparaissent par moments
	plate_anim = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	return model


func _update_plate(delta: float) -> void:
	if Input.is_action_just_pressed("plate"):
		start_plate()
	if plate_time < 0.0:
		return
	var before := plate_time
	plate_time += delta
	# On avance l'animation nous-mêmes : elle reste toujours d'accord avec les règles
	plate_anim.seek(minf(plate_time, PLATE_TIME), true)
	if before < PLATE_IN and plate_time >= PLATE_IN:
		# La plaque vient de disparaître dans la veste : la couche compte
		plates -= 1
		armor = minf(PLATE * MAX_LAYERS, armor + PLATE)
		_play("mag")
		_refresh_hud()
	if plate_time < PLATE_TIME:
		return
	plate_time = -1.0
	plate_model.visible = false
	# Touche gardée enfoncée : on enchaîne avec la plaque suivante
	if Input.is_action_pressed("plate") and plates > 0 and armor < PLATE * MAX_LAYERS:
		start_plate()


func take_damage(amount: int, _hit_pos: Vector3 = Vector3.ZERO) -> void:
	if dead:
		return
	# Les couches d'armure prennent les coups d'abord ; ce qui reste touche la santé
	var before := layers()
	var stopped := minf(armor, float(amount))
	armor -= stopped
	if layers() < before:
		_play("plate_break")
	health = maxf(0.0, health - (float(amount) - stopped))
	since_hit = 0.0
	if hud:
		hud.call("flash_armor" if stopped >= float(amount) else "flash_damage")
	_refresh_hud()
	if health <= 0.0:
		dead = true
		# Mort : on recommence la partie
		get_tree().call_deferred("reload_current_scene")


func _refresh_hud() -> void:
	if hud == null or weapons.is_empty():
		return
	hud.call("set_armor", armor, PLATE, plates)
	hud.call("set_magic", MAGIC_NAMES[magic])
	if has_weapon:
		var extra := String(SKINS[int(weapons[current]["skin"])]["name"])
		var mods: Array = weapons[current]["mods"]
		if not mods.is_empty():
			# Quatre pièces par ligne, pour que le texte ne déborde pas
			for start in range(0, mods.size(), 4):
				extra += ("\nPièces : " if start == 0 else "\n") + ", ".join(PackedStringArray(mods.slice(start, start + 4)))
		# État des chargeurs de rechange
		var full := 0
		var part := 0
		var empty := 0
		var total := 0
		for n in (weapons[current]["mags"] as Array):
			total += int(n)
			if int(n) >= int(weapons[current]["mag"]):
				full += 1
			elif int(n) > 0:
				part += 1
			else:
				empty += 1
		weapons[current]["reserve"] = total
		extra += "\n%s : %d pleins · %d entamés · %d vides" % ["Étuis de cartouches" if weapons[current].has("tube") else "Chargeurs", full, part, empty]
		hud.call("update_status", health, mana, weapons[current], reload_left > 0.0, extra)
	else:
		hud.call("update_status", health, mana, {}, false, "")
