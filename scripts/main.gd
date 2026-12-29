extends Node3D
# Scène principale : touches, ciel, carte, début de partie (tente, sirène, caisse d'armes),
# joueur, infectés, soldats, survivants et affichage.
# La carte est un quartier de 2027 avec trois zones :
#   ouest  = vestiges des années 1940 (brique, bois, sacs de sable)
#   centre = présent, 2027 (route, conteneurs, voitures, béton)
#   est    = avant-poste de 2040 (panneaux blancs, lumières cyan)

const PlayerScript := preload("res://scripts/player.gd")
const EnemyScript := preload("res://scripts/enemy.gd")
const HudScript := preload("res://scripts/hud.gd")
const BookModel := preload("res://assets/magie/livre_magie_fps.glb")
const DomeModel := preload("res://assets/magie/bouclier_camp.glb")
const SpellVoice := preload("res://assets/magie/incantation_bouclier.wav")
const CampBase := preload("res://scripts/camp_base.gd")
const AUTO_CAMP := 14.0 / 12.0    # 20 h : le camp de survie se fait tout seul
const WeaponModels := preload("res://scripts/weapon_models.gd")
const Sfx := preload("res://scripts/sfx.gd")
const HistoireScript := preload("res://scripts/histoire.gd")
const BlindeScript := preload("res://scripts/blinde.gd")
const AllyScript := preload("res://scripts/ally.gd")
const WorldScript := preload("res://scripts/world.gd")
const MapScript := preload("res://scripts/map_view.gd")
const EtabliScript := preload("res://scripts/etabli.gd")
const Decor := preload("res://scripts/decor.gd")
const SoirScript := preload("res://scripts/soir.gd")
const TravailScript := preload("res://scripts/travail.gd")
const TachesScript := preload("res://scripts/taches.gd")
const PatrouillesScript := preload("res://scripts/patrouilles.gd")
const MenuTaches := preload("res://scripts/menu_taches.gd")
const PauseScript := preload("res://scripts/pause.gd")
const Sons := preload("res://scripts/sons.gd")
const VillageoisScript := preload("res://scripts/villageois.gd")
const BatirScript := preload("res://scripts/batir.gd")
const MagasinScript := preload("res://scripts/magasin.gd")
const MAX_ENEMIES := 6

# --- MODE DÉMO : mettre false pour revenir aux vraies journées de 2 heures
const DEMO := true
const DAY_DEMO := 600.0           # 10 minutes réelles
const DAY_FULL := 7200.0          # 2 heures réelles

# --- Ferraille : l'argent des magasins (tous les gains sont ici)
const GAIN := {"infecte": 2, "soldat": 5, "elite": 15, "survivant": 20, "camp": 60, "village": 120}
var player: CharacterBody3D
var hud: CanvasLayer
var score: int = 0
var ally_index: int = 0
var saved: int = 0
var started: bool = false      # la partie commence quand on prend la première arme
var pickups: Array[Dictionary] = []
var siren: AudioStreamPlayer
var siren_fade: Tween
const MORNING_SIREN := 12.0    # durée de la sirène du matin, avant qu'elle s'éteigne doucement
var rng := RandomNumberGenerator.new()

# --- Campagne : les journées, le Camp 54, la sauvegarde
const CAMP_POS := Vector3(0, 1, 38)
const GUARD_POSTS: Array[Vector3] = [Vector3(-5, 1, 34.5), Vector3(5, 1, 34.5), Vector3(-10, 1, 37), Vector3(10, 1, 37)]
const FORT_SPOTS: Array[Vector3] = [
	Vector3(-6, 0, 33.5), Vector3(6, 0, 33.5), Vector3(-9.5, 0, 33.5), Vector3(9.5, 0, 33.5),
	Vector3(-12, 0, 36), Vector3(12, 0, 36), Vector3(-12, 0, 40), Vector3(12, 0, 40),
	Vector3(-12, 0, 44), Vector3(12, 0, 44),
]
const MOON_POS := Vector3(-40, 90, -160)

var day: int = 1
var clock: float = 0.0            # secondes écoulées dans la journée
var day_length: float = DAY_DEMO if DEMO else DAY_FULL    # durée du jour en secondes, pour 12 heures du jeu (6 h à 18 h)
var summary_time: float = 8.0     # durée du menu du soir quand il passe tout seul (tests)
var night_announced: bool = false
var base: Node3D                  # le camp de base bâti par la magie (un seul à la fois)
var sheltered: bool = false      # vrai dans le camp de base, quand personne ne nous voit
var late_told: bool = false
var resting: bool = false         # vrai pendant le camp de survie
var refugees: int = 0             # femmes et enfants à l'abri au Camp 54
var builders: int = 0             # hommes qui solidifient le camp
var guards: int = 0               # hommes qui défendent le camp
var team: int = 0                 # hommes qui suivent le joueur
var fort_built: int = 0
var today_saved: int = 0
var today_kills: int = 0
var today_soldiers: int = 0
var today_villages: Array[String] = []
var found_today: Dictionary = {"coffres": [], "soldats": [], "ailleurs": []}   # ce qu'on a trouvé, pour le journal
var xp: int = 0                   # expérience : monte le niveau personnel
var save_path: String = "user://sauvegarde.json"
var loaded: Dictionary = {}       # sauvegarde lue au démarrage (vide = nouvelle partie)
var sun: DirectionalLight3D
var moon_light: DirectionalLight3D
var moon: MeshInstance3D
var sky_mat: ProceduralSkyMaterial
var env: Environment
var sky_step: int = -1
var camp_sign: Label3D
var world: Node3D                 # la grande carte (villages, forêt, chalets)
var last_village: String = ""
# --- Monde ouvert : ce qu'il y a à trouver dans tout le pays
const LOOT := ["chargeur_vide", "viseur", "poignee", "chargeur", "silencieux", "peinture_2", "chargeur_vide", "peinture_3", "sapin", "peinture_4"]
const LOOT_NAMES := {"chargeur_vide": "un chargeur vide", "viseur": "un viseur", "poignee": "une poignée", "chargeur": "un chargeur long", "silencieux": "un silencieux", "peinture_2": "une canne de peinture désert", "peinture_3": "une canne de peinture or", "peinture_4": "une canne de peinture néon", "sapin": "une branche de sapin"}
var site_state: Array[int] = []      # par survivant : 0 = pas encore vu, 1 = en danger, 2 = trouvé
var site_wait: Array[float] = []
var camp_state: Array[int] = []      # par camp ennemi : 0 = intact, 1 = attaqué, 2 = détruit
var camp_kills: Array[int] = []
var camp_size: Array[int] = []
var discovered: Array[int] = [0]     # numéros des lieux découverts (0 = Camp 54)
var taken: Array[int] = []           # numéros des objets déjà ramassés
var next_pickup_id: int = 0
var won: bool = false
var ferraille: int = 0
var village_state: Array[int] = []   # par village : 0 = ennemi, 1 = combat en cours, 2 = repris (base)
var village_left: Array[int] = []    # ennemis de la garnison encore en vie (-1 = jamais attaqué)
var by_player: bool = true           # le dernier ennemi tombé l'a été par le joueur ou son équipe (pas par l'autre camp)
var here_village: int = -1           # village où se trouve le joueur
var magasin: Control
var patrouilles: Node            # soldats en tournée sur les routes
var taches: Node                 # les gens sauvés et leur tâche (scripts/taches.gd)
var task_menu: Control            # choisir une tâche à la souris
var pause: Control                # menu Échap (scripts/pause.gd)
var travail: Node3D               # bûcher, piocher, clôtures, camion (scripts/travail.gd)
var batir: Node3D                 # maisons réparées, défenses, ferme (scripts/batir.gd)
const BED_TIME := 4.0             # secondes couché pour retrouver toute sa santé
var in_bed: bool = false
var map_view: Control
var soir: Control
var evening_auto: bool = false    # tests : les étapes du soir passent toutes seules
var plan: Array[int] = []         # étapes de la marche, choisies le soir sur la carte (numéros des lieux)
var etabli: Control
var near_bench: bool = false
const PIECE_LABELS := {"ressort": "Ressort", "culasse": "Culasse", "canon": "Canon", "detente": "Détente", "crosse": "Crosse"}
const LEVEL_LABELS := ["", "gris", "bleu", "rouge", "or"]
const LEVEL_COLORS := [Color.WHITE, Color(0.54, 0.55, 0.57), Color(0.12, 0.42, 1.0), Color(0.85, 0.13, 0.1), Color(0.85, 0.64, 0.1)]
# --- Alarmes des villages et renforts d'élite
const ELITE_MODS := {
	"elite_canon": ["Canon lourd", "30 % de dégâts en plus"],
	"elite_detente": ["Détente rapide", "tire 20 % plus vite"],
	"elite_lunette": ["Lunette de précision", "tirs beaucoup plus précis"],
	"elite_crosse": ["Crosse renforcée", "moitié moins de recul"],
}
var alarm_state: Array[int] = []     # par village : 0 = calme, 1 = un guetteur court vers l'alarme, 2 = elle a sonné, 3 = évitée
var alarm_wait: Array[float] = []
var calls: int = 0                    # appels de renforts réussis : un sur deux envoie le blindé
var elite_mods: Dictionary = {}      # numéro d'arme (texte) -> améliorations d'élite montées dessus
var elite_left: int = 0              # soldats d'élite encore en vie dans la vague en cours
var elite_dropped: bool = false
var elite_drop_count: int = 0
var resume_grace: float = 0.0     # après une reprise, quelques secondes pour choisir « nouvelle partie »


func _ready() -> void:
	rng.randomize()
	if get_tree().root.get_meta("test_mode", false):
		save_path = "user://sauvegarde_test.json"
		evening_auto = true
	taches = TachesScript.new()
	taches.set("game", self)
	add_child(taches)
	_load_game()
	_setup_input()
	_build_environment()
	world = WorldScript.new()
	add_child(world)
	world.call("build")
	Decor.maquiller(world)
	Decor.montagnes(world)
	for i in range((world.get("survivor_sites") as Array).size()):
		site_state.append(0)
		site_wait.append(0.0)
	for i in range((world.get("enemy_camps") as Array).size()):
		camp_state.append(0)
		camp_kills.append(0)
		camp_size.append(0)
	for i in range((world.get("alarms") as Array).size()):
		alarm_state.append(0)
		alarm_wait.append(0.0)
	for i in range((world.get("VILLAGES") as Array).size()):
		village_state.append(0)
		village_left.append(-1)
	_apply_loaded_world()

	hud = HudScript.new()
	add_child(hud)

	player = PlayerScript.new()
	player.set("hud", hud)
	player.position = Vector3(0.4, 1.0, 44.0)
	add_child(player)
	player.connect("weapon_taken", _on_weapon_taken)
	travail = TravailScript.new()
	travail.set("game", self)
	add_child(travail)
	batir = BatirScript.new()
	batir.set("game", self)
	add_child(batir)
	travail.call("restore", loaded.get("travail", {}))
	batir.call("restore", loaded.get("batir", {}))
	patrouilles = PatrouillesScript.new()
	patrouilles.set("game", self)
	patrouilles.set("world", world)
	# Les autres tests se passent sans patrouille (elle pourrait passer au milieu)
	patrouilles.set("enabled", not get_tree().root.get_meta("test_mode", false) or get_tree().root.get_meta("patrouilles", false))
	add_child(patrouilles)
	if loaded.has("now") and (loaded["now"] as Dictionary).has("patrols"):
		patrouilles.call("restore", loaded["now"]["patrols"])
	else:
		patrouilles.call("new_day")
	_warm_up()

	# Début de partie : on est dans une tente, la sirène hurle, l'arme est dehors dans la cage
	_build_tent()
	_build_cage()
	_place_pickups()
	_remove_taken()
	_start_siren()
	_build_camp()
	_refresh_campaign()
	hud.call("set_score", score)
	map_view = MapScript.new()
	map_view.set("world", world)
	map_view.set("game", self)
	hud.add_child(map_view)
	map_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_view.visible = false
	etabli = EtabliScript.new()
	etabli.set("player", player)
	hud.add_child(etabli)
	etabli.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	etabli.visible = false
	magasin = MagasinScript.new()
	magasin.set("game", self)
	magasin.set("player", player)
	hud.add_child(magasin)
	magasin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	magasin.visible = false
	soir = SoirScript.new()
	soir.set("game", self)
	soir.set("player", player)
	hud.add_child(soir)
	soir.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	soir.visible = false
	task_menu = MenuTaches.new()
	task_menu.set("game", self)
	hud.add_child(task_menu)
	task_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	task_menu.visible = false
	pause = PauseScript.new()
	pause.set("game", self)
	hud.add_child(pause)
	pause.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause.visible = false
	_refresh_goals()
	if loaded.is_empty():
		_tell_story()
	else:
		# Partie reprise : on se réveille là où on a monté le camp de survie, arme en main
		var at: Array = loaded.get("pos", [])
		if at.size() == 3:
			player.position = Vector3(float(at[0]), float(at[1]) + 0.3, float(at[2]))
		if loaded.has("now"):
			# Sauvegarde faite en pleine journée : même heure, même regard, pas de sirène du matin
			siren.stop()
			player.rotation.y = float(loaded["now"]["yaw"])
			(player.get("camera") as Camera3D).rotation.x = float(loaded["now"]["pitch"])
		resume_grace = 12.0
		_resume.call_deferred()


func _tell_story() -> void:
	# Nouvelle partie : l'histoire de la bombe d'abord (une seule fois, pas après chaque mort)
	var top := get_tree().root
	if top.has_meta("story_seen") or (evening_auto and not top.has_meta("show_story")):
		_wake_up()
		return
	top.set_meta("story_seen", true)
	siren.stop()
	player.set("frozen", true)
	var story: Control = HistoireScript.new()
	hud.add_child(story)
	story.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	story.connect("finished", func() -> void:
		player.set("frozen", false)
		_sound_siren()
		_wake_up())


func _wake_up() -> void:
	hud.call("show_message", "La sirène hurle... Sors de la tente et prends l'arme dans la cage.")


# ---------------------------------------------------------------- touches

func _setup_input() -> void:
	# Touches physiques : même position sur le clavier, quelle que soit la langue.
	_key("move_forward", KEY_W)
	_key("move_back", KEY_S)
	_key("move_left", KEY_A)
	_key("move_right", KEY_D)
	_key("jump", KEY_SPACE)
	_key("sprint", KEY_CAPSLOCK)
	_key("reload", KEY_R)
	_key("weapon_1", KEY_1)
	_key("weapon_2", KEY_2)
	_key("weapon_3", KEY_3)
	_key("weapon_4", KEY_4)
	_key("weapon_5", KEY_5)
	_key("weapon_6", KEY_6)
	_key("weapon_7", KEY_7)
	_key("weapon_8", KEY_8)
	_key("magic_next", KEY_X)
	_key("spell_heal", KEY_Q)
	_key("spell_heart", KEY_F)
	_key("skin", KEY_C)
	_key("interact", KEY_E)
	_key("role_build", KEY_B)
	_key("role_guard", KEY_G)
	_key("book", KEY_L)
	_key("new_game", KEY_N)
	_key("map", KEY_M)
	_key("workbench", KEY_T)
	_key("plate", KEY_V)
	_key("save_now", KEY_F5)
	_mouse("shoot", MOUSE_BUTTON_LEFT)
	_mouse("aim", MOUSE_BUTTON_RIGHT)


func _key(action: String, keycode: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)


func _mouse(action: String, button: MouseButton) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------- ciel et lumière

func _build_environment() -> void:
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.42, 0.72)
	sky_mat.sky_horizon_color = Color(0.7, 0.76, 0.82)
	sky_mat.ground_bottom_color = Color(0.15, 0.14, 0.13)
	sky_mat.ground_horizon_color = Color(0.7, 0.76, 0.82)
	var sky := Sky.new()
	sky.sky_material = sky_mat

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.76, 0.82)
	env.fog_density = 0.0028
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	add_child(sun)

	Decor.ciel(env, sky_mat, sun)

	# La lune : une lumière bleutée et un disque dans le ciel, visibles la nuit
	moon_light = DirectionalLight3D.new()
	moon_light.light_color = Color(0.6, 0.7, 1.0)
	moon_light.light_energy = 0.0
	moon_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY   # éteinte le jour, elle ferait une tache noire dans le ciel
	add_child(moon_light)
	moon_light.look_at_from_position(MOON_POS, Vector3.ZERO, Vector3.UP)
	var moon_mat := StandardMaterial3D.new()
	moon_mat.albedo_color = Color(0.95, 0.95, 0.85)
	moon_mat.emission_enabled = true
	moon_mat.emission = Color(0.95, 0.95, 0.85)
	moon_mat.emission_energy_multiplier = 1.6
	moon_mat.disable_fog = true
	var moon_mesh := SphereMesh.new()
	moon_mesh.radius = 11.0
	moon_mesh.height = 22.0
	moon_mesh.material = moon_mat
	moon = MeshInstance3D.new()
	moon.mesh = moon_mesh
	moon.position = MOON_POS
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.visible = false
	add_child(moon)


# ---------------------------------------------------------------- briques de construction

func _mat(color: Color, rough: float = 0.9, metal: float = 0.0, emit: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	return m


func _box(pos: Vector3, size: Vector3, mat: Material, solid: bool = true, rot_y: float = 0.0) -> Node3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	var node: Node3D = mi
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		body.add_child(mi)
		node = body
	node.position = pos
	node.rotation_degrees.y = rot_y
	add_child(node)
	return node


func _cyl(pos: Vector3, radius: float, height: float, mat: Material, solid: bool = true) -> Node3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.material = mat
	mi.mesh = cm
	var node: Node3D = mi
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		cs.shape = shape
		body.add_child(cs)
		body.add_child(mi)
		node = body
	node.position = pos
	add_child(node)
	return node


func _building(center: Vector3, size: Vector3, wall: Material, window: Material) -> void:
	_box(Vector3(center.x, size.y * 0.5, center.z), size, wall)
	_box(Vector3(center.x, size.y + 0.15, center.z), Vector3(size.x + 0.4, 0.3, size.z + 0.4), wall, false)
	var floors := int(size.y / 3.0)
	var nx := int(size.x / 3.0)
	var nz := int(size.z / 3.0)
	for f in range(floors):
		var y := 1.8 + f * 3.0
		if y + 0.8 > size.y:
			break
		for i in range(nx):
			var x := center.x - size.x * 0.5 + (i + 0.5) * size.x / nx
			for side in [-1.0, 1.0]:
				_box(Vector3(x, y, center.z + side * (size.z * 0.5 + 0.02)), Vector3(1.4, 1.4, 0.06), window, false)
		for i in range(nz):
			var z := center.z - size.z * 0.5 + (i + 0.5) * size.z / nz
			for side in [-1.0, 1.0]:
				_box(Vector3(center.x + side * (size.x * 0.5 + 0.02), y, z), Vector3(0.06, 1.4, 1.4), window, false)


func _car(pos: Vector3, rot_y: float, color: Color) -> void:
	var body := _box(pos + Vector3(0, 0.6, 0), Vector3(1.8, 0.7, 4.2), _mat(color, 0.35, 0.5), true, rot_y)
	var glass := _mat(Color(0.08, 0.1, 0.13), 0.1, 0.6)
	var tire := _mat(Color(0.05, 0.05, 0.05), 0.9)
	_child_box(body, Vector3(0, 0.6, -0.2), Vector3(1.6, 0.55, 2.2), glass)
	for sx in [-0.9, 0.9]:
		for sz in [-1.3, 1.3]:
			_child_box(body, Vector3(sx, -0.3, sz), Vector3(0.25, 0.6, 0.6), tire)


func _child_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)


# ---------------------------------------------------------------- début de partie

func _build_tent() -> void:
	# Tente militaire des années 1940, ouverte vers la carte (vers -Z)
	var canvas := _mat(Color(0.3, 0.33, 0.22), 1.0)
	var wood := _mat(Color(0.5, 0.35, 0.2), 0.85)
	var straw := _mat(Color(0.75, 0.65, 0.35), 1.0)
	var steel := _mat(Color(0.2, 0.2, 0.22), 0.5, 0.8)
	var cz := 43.0
	# Deux pans de toile en pente, fond en triangle, tapis de sol, faîtière
	for side in [-1.0, 1.0]:
		var panel := _box(Vector3(side * 1.6, 1.7, cz), Vector3(4.67, 0.06, 7.0), canvas)
		panel.rotation.z = -side * 0.816
	var back := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(6.4, 3.4, 0.06)
	prism.material = canvas
	back.mesh = prism
	back.position = Vector3(0, 1.7, cz + 3.5)
	add_child(back)
	_box(Vector3(0, 1.7, cz + 3.6), Vector3(6.4, 3.4, 0.1), canvas, true).visible = false
	_box(Vector3(0, 0.015, cz), Vector3(5.6, 0.03, 7.0), _mat(Color(0.2, 0.2, 0.16), 1.0), false)
	_box(Vector3(0, 3.36, cz), Vector3(0.08, 0.08, 7.2), wood, false)

	# Lanterne accrochée au plafond
	_box(Vector3(0, 2.75, cz), Vector3(0.14, 0.2, 0.14), _mat(Color(1.0, 0.75, 0.35), 0.5, 0.0, 3.0), false)
	_box(Vector3(0, 3.1, cz), Vector3(0.015, 0.5, 0.015), steel, false)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.6, cz)
	lamp.light_color = Color(1.0, 0.8, 0.5)
	lamp.light_energy = 2.0
	lamp.omni_range = 7.0
	add_child(lamp)

	# Lit de camp et sac, sur le côté
	_box(Vector3(1.7, 0.3, cz + 1.8), Vector3(0.8, 0.08, 2.0), canvas, false)
	_box(Vector3(1.7, 0.15, cz + 1.8), Vector3(0.7, 0.3, 1.9), wood, false)
	_box(Vector3(-1.9, 0.25, cz + 2.4), Vector3(0.5, 0.5, 0.4), _mat(Color(0.35, 0.3, 0.2), 1.0), false)


func _build_cage() -> void:
	# La cage d'armes, dehors, juste devant la tente. Porte ouverte vers le joueur (vers +Z).
	var c := Vector3(2.9, 0, 35.6)
	var steel := _mat(Color(0.28, 0.3, 0.32), 0.45, 0.8)
	var wood := _mat(Color(0.5, 0.35, 0.2), 0.85)
	var straw := _mat(Color(0.75, 0.65, 0.35), 1.0)
	var w := 2.0
	var d := 1.2
	var h := 2.1
	# Plancher, toit et montants
	_box(c + Vector3(0, 0.05, 0), Vector3(w, 0.1, d), wood, false)
	_box(c + Vector3(0, h, 0), Vector3(w + 0.1, 0.05, d + 0.1), steel, false)
	for sx in [-0.5, 0.5]:
		for sz in [-0.5, 0.5]:
			_box(c + Vector3(float(sx) * w, h * 0.5, float(sz) * d), Vector3(0.07, h, 0.07), steel, false)
	# Barreaux : derrière et sur les côtés (avec des murs invisibles pour ne pas passer à travers)
	for k in range(1, 14):
		_box(c + Vector3(-w * 0.5 + k * w / 14.0, h * 0.5, -d * 0.5), Vector3(0.018, h, 0.018), steel, false)
	for k in range(1, 9):
		for sx in [-0.5, 0.5]:
			_box(c + Vector3(float(sx) * w, h * 0.5, -d * 0.5 + k * d / 9.0), Vector3(0.018, h, 0.018), steel, false)
	for y in [0.7, 1.4]:
		var bar_y: float = y
		_box(c + Vector3(0, bar_y, -d * 0.5), Vector3(w, 0.03, 0.03), steel, false)
		for sx in [-0.5, 0.5]:
			_box(c + Vector3(float(sx) * w, bar_y, 0), Vector3(0.03, 0.03, d), steel, false)
	_box(c + Vector3(0, h * 0.5, -d * 0.5), Vector3(w, h, 0.08), steel).visible = false
	for sx in [-0.5, 0.5]:
		_box(c + Vector3(float(sx) * w, h * 0.5, 0), Vector3(0.08, h, d), steel).visible = false
	# La porte, grande ouverte sur la droite
	var hinge := Node3D.new()
	hinge.position = c + Vector3(w * 0.5, 0, d * 0.5)
	hinge.rotation.y = -0.45
	add_child(hinge)
	for y in [0.12, 1.05, 2.0]:
		_child_box(hinge, Vector3(0.45, float(y), 0), Vector3(0.9, 0.04, 0.04), steel)
	for k in range(8):
		_child_box(hinge, Vector3(k * 0.9 / 7.0, 1.06, 0), Vector3(0.018, 1.9, 0.018), steel)
	# L'établi de bois avec de la paille, et l'arme couchée dessus
	_box(c + Vector3(0, 0.45, -0.12), Vector3(1.7, 0.8, 0.7), wood)
	_box(c + Vector3(0, 0.88, -0.12), Vector3(1.6, 0.06, 0.6), straw, false)
	# Lampe et panneau
	_box(c + Vector3(0, h - 0.09, 0.1), Vector3(0.3, 0.06, 0.12), _mat(Color(1.0, 0.85, 0.55), 0.5, 0.0, 4.0), false)
	var lamp := OmniLight3D.new()
	lamp.position = c + Vector3(0, h - 0.3, 0.2)
	lamp.light_color = Color(1.0, 0.85, 0.6)
	lamp.light_energy = 1.6
	lamp.omni_range = 4.0
	add_child(lamp)
	_box(c + Vector3(0, h + 0.2, d * 0.5), Vector3(1.0, 0.32, 0.04), wood, false)
	var plate := Label3D.new()
	plate.text = "ARMES"
	plate.font_size = 64
	plate.pixel_size = 0.004
	plate.outline_size = 10
	plate.position = c + Vector3(0, h + 0.2, d * 0.5 + 0.025)
	add_child(plate)
	_add_pickup(0, c + Vector3(0.05, 0.97, -0.05), false)


func _camp_tent(pos: Vector3, canvas: Material, wood: Material) -> void:
	# Une des 10 tentes du camp : on peut entrer dedans, il y a un lit de camp
	var w := 3.2
	var h := 2.0
	var l := 3.6
	var slope := Vector2(w * 0.5, h).length()
	for side in [-1.0, 1.0]:
		var x: float = side
		var panel := _box(pos + Vector3(x * w * 0.25, h * 0.5, 0), Vector3(slope, 0.05, l), canvas)
		panel.rotation.z = -x * atan2(h, w * 0.5)
	var back := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(w, h, 0.05)
	prism.material = canvas
	back.mesh = prism
	back.position = pos + Vector3(0, h * 0.5, l * 0.5)
	add_child(back)
	_box(pos + Vector3(0, h * 0.5, l * 0.5), Vector3(w * 0.6, h, 0.08), canvas).visible = false
	_box(pos + Vector3(0, h * 0.5, -l * 0.5), Vector3(0.06, h, 0.06), wood, false)
	_box(pos + Vector3(0.6, 0.2, 0.5), Vector3(0.6, 0.08, 1.8), wood, false)
	_box(pos + Vector3(0.6, 0.27, 0.5), Vector3(0.56, 0.06, 1.7), _mat(Color(0.35, 0.33, 0.28), 1.0), false)


func _add_pickup(index: int, pos: Vector3, spin: bool) -> void:
	var builders := ["build_smg", "build_1940", "build_2027", "build_2040"]
	var model: Node3D
	if index < builders.size():
		var built: Dictionary = WeaponModels.new().call(builders[index])
		model = built["model"] as Node3D
	else:
		# Arme 3D sans les mains ; son fichier commence démontée, on prend la fin du montage
		var file := String((player.get("weapons") as Array)[index]["bench"])
		model = (load("res://assets/armes/%s.glb" % file) as PackedScene).instantiate() as Node3D
		var build := model.get_node("AnimationPlayer") as AnimationPlayer
		build.play("assemblage")
		build.seek(build.get_animation("assemblage").length, true)
		build.free()
	add_child(model)
	model.position = pos
	if spin:
		model.rotation.y = PI / 2.0
	else:
		# Couchée sur le flanc, dans le sens de la longueur de la caisse
		model.rotation = Vector3(0, PI / 2.0, PI / 2.0)
	pickups.append({"node": model, "index": index, "pos": pos, "spin": spin, "mod": "", "label": "", "id": next_pickup_id, "chest": -1})
	next_pickup_id += 1


func _add_mod_pickup(kind: String, label: String, pos: Vector3, color: Color, from: String = "ailleurs") -> void:
	# Une pièce d'arme à trouver : une petite boîte qui tourne, avec son nom au-dessus
	var node := Node3D.new()
	node.position = pos
	add_child(node)
	if kind.begins_with("plaque"):
		# Une plaque d'armure : le vrai modèle, un peu agrandi pour bien le voir
		var plate_model := (load("res://assets/objets/plaque_armure.glb") as PackedScene).instantiate() as Node3D
		plate_model.scale = Vector3.ONE * 1.5
		node.add_child(plate_model)
	else:
		_child_box(node, Vector3.ZERO, Vector3(0.32, 0.2, 0.22), _mat(color, 0.5, 0.3))
		_child_box(node, Vector3(0, 0.105, 0), Vector3(0.34, 0.02, 0.24), _mat(Color(0.1, 0.1, 0.1), 0.5, 0.6))
		_child_box(node, Vector3(0, 0, 0), Vector3(0.05, 0.21, 0.23), _mat(Color(1, 0.9, 0.3), 0.5, 0.0, 1.5))
	var tag := Label3D.new()
	tag.text = label
	tag.position = Vector3(0, 0.4, 0)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 40
	tag.outline_size = 10
	tag.pixel_size = 0.005
	tag.modulate = Color(1, 0.9, 0.4)
	tag.layers = 1 << 10      # couche 11 : cachée dans la lunette (player.gd)
	node.add_child(tag)
	pickups.append({"node": node, "index": -1, "pos": pos, "spin": true, "mod": kind, "label": label, "id": next_pickup_id, "chest": -1, "from": from})
	next_pickup_id += 1


func _place_pickups() -> void:
	# Les autres armes sont à trouver : la carabine dans le premier chalet de chasse,
	# le fusil d'assaut à la station-service, le fusil à impulsion à la clinique.
	var spots: Array = world.get("weapon_spots")
	for i in range(mini(3, spots.size())):
		var at: Vector3 = spots[i]
		if i > 0:
			_box(Vector3(at.x, 0.4, at.z), Vector3(1.0, 0.8, 1.0), _mat(Color(0.55, 0.55, 0.53), 0.9))
		_add_pickup(i + 1, at, true)

	# Dans chaque chalet de chasse : sur l'établi, un outil ou une pièce pour modifier les armes
	var benches: Array = world.get("cabin_benches")
	var tools := [["viseur", "Viseur"], ["poignee", "Poignée"], ["chargeur", "Chargeur long"], ["silencieux", "Silencieux"]]
	for i in range(benches.size()):
		var t: Array = tools[i % tools.size()]
		_add_mod_pickup(t[0], t[1], benches[i], Color(0.2, 0.25, 0.2))
	# Dehors, près des cordes de bois : branche de sapin, chargeurs vides, autres pièces
	var yards: Array = world.get("cabin_yards")
	var outside := [["sapin", "Branche de sapin", Color(0.1, 0.32, 0.12)], ["chargeur_vide", "Chargeur vide", Color(0.2, 0.2, 0.22)], ["poignee", "Poignée", Color(0.4, 0.3, 0.15)], ["chargeur_vide", "Chargeur vide", Color(0.2, 0.2, 0.22)], ["chargeur", "Chargeur long", Color(0.4, 0.3, 0.15)]]
	for i in range(yards.size()):
		var o: Array = outside[i % outside.size()]
		_add_mod_pickup(o[0], o[1], yards[i], o[2])
	# Dans les villages : cannes de peinture et chargeurs vides
	var villages: Array = world.get("item_spots")
	var town := [["chargeur_vide", "Chargeur vide", Color(0.2, 0.2, 0.22)], ["peinture_2", "Canne de peinture désert", Color(0.72, 0.6, 0.4)], ["chargeur_vide", "Chargeur vide", Color(0.2, 0.2, 0.22)], ["peinture_3", "Canne de peinture or", Color(0.9, 0.7, 0.15)], ["chargeur_vide", "Chargeur vide", Color(0.2, 0.2, 0.22)], ["peinture_4", "Canne de peinture néon", Color(0.2, 1.0, 0.4)], ["peinture_6", "Camouflage neige", Color(0.85, 0.88, 0.9)], ["peinture_7", "Camouflage orange", Color(0.95, 0.45, 0.1)]]
	var n := 0
	for i in range(1, villages.size(), 2):
		var v: Array = town[n % town.size()]
		n += 1
		_add_mod_pickup(v[0], v[1], villages[i], v[2])
	# Les caisses de ravitaillement et de munitions
	var crates: Array = world.get("crates")
	for i in range(crates.size()):
		pickups.append({"node": null, "index": -1, "pos": crates[i]["pos"], "spin": false, "mod": String(crates[i]["kind"]), "label": "la caisse", "id": 5000 + i, "chest": -1, "crate": i})
	# Les coffres, partout dans le pays
	var chests: Array = world.get("chests")
	for i in range(chests.size()):
		pickups.append({"node": null, "index": -1, "pos": chests[i]["pos"], "spin": false, "mod": "coffre", "label": "le coffre", "id": next_pickup_id, "chest": i})
		next_pickup_id += 1
	# Les armes de poing. Numéros à part, pour ne pas décaler ceux des anciennes sauvegardes.
	var handguns: Array = world.get("handgun_spots")
	for i in range(mini(handguns.size(), (player.get("weapons") as Array).size() - 4)):
		var spot: Vector3 = handguns[i]
		_box(Vector3(spot.x, 0.4, spot.z), Vector3(0.8, 0.8, 0.8), _mat(Color(0.55, 0.55, 0.53), 0.9))
		_add_pickup(4 + i, spot, true)
		next_pickup_id -= 1
		pickups[-1]["id"] = 6000 + i
	# Les armes longues : fusil à pompe, fusil de précision
	var longs: Array = world.get("long_spots")
	for i in range(mini(longs.size(), (player.get("weapons") as Array).size() - 6)):
		var by: Vector3 = longs[i]
		_box(Vector3(by.x, 0.4, by.z), Vector3(1.4, 0.8, 0.8), _mat(Color(0.55, 0.55, 0.53), 0.9))
		_add_pickup(6 + i, by, true)
		next_pickup_id -= 1
		pickups[-1]["id"] = 6100 + i


func _start_siren() -> void:
	siren = AudioStreamPlayer.new()
	siren.stream = Sfx.siren(9.0, 4.0)
	add_child(siren)
	_sound_siren()


func _sound_siren() -> void:
	# La sirène d'alerte sonne à chaque début de journée
	if siren_fade != null:
		siren_fade.kill()
	siren.volume_db = -8.0
	siren.play()


func _stop_siren(after: float) -> void:
	siren_fade = create_tween()
	siren_fade.tween_interval(maxf(after, 0.01))
	siren_fade.tween_property(siren, "volume_db", -50.0, 5.0)
	siren_fade.tween_callback(siren.stop)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	_update_day(delta)
	resume_grace = maxf(0.0, resume_grace - delta)
	if resume_grace > 0.0 and Input.is_action_just_pressed("new_game"):
		# Efface la sauvegarde et recommence au jour 1
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
		get_tree().root.remove_meta("story_seen")
		get_tree().reload_current_scene()
		return
	if magasin.visible or in_bed or resting or bool(travail.get("busy")):
		return
	_update_base(delta)
	_check_late()
	if Input.is_action_just_pressed("save_now"):
		var refusal := save_now()
		hud.call("show_message", "Partie sauvegardée. Tu reprendras ici même." if refusal == "" else refusal)
	if Input.is_action_just_pressed("book"):
		open_book()
	if Input.is_action_just_pressed("workbench") and not etabli.visible and float(etabli.get("cooldown")) <= 0.0:
		open_bench()
	if Input.is_action_just_pressed("map"):
		map_view.visible = not map_view.visible
		map_view.queue_redraw()
	if shop_near():
		hud.call("set_hint", "E : magasin   ·   T : modifier tes armes")
		if Input.is_action_just_pressed("interact") and not etabli.visible and float(magasin.get("cooldown")) <= 0.0:
			magasin.call("open", int(world.call("village_index_at", player.global_position, 0.0)))
		return
	var bed := _bed_near()
	if bed != null:
		hud.call("set_hint", "E : te coucher et guérir")
		if Input.is_action_just_pressed("interact"):
			lie_down(bed)
		return
	# Le chalet caché : sa porte et sa bibliothèque
	var cabin := world.get("hidden_cabin") as Node3D
	var opening := String(cabin.call("what_near", player.global_position))
	if opening != "":
		if opening == "cachette":
			hud.call("set_hint", "E : tirer le livre qui dépasse")
		else:
			hud.call("set_hint", "E : fermer la porte" if bool(cabin.get("door_open")) else "E : ouvrir la porte")
		if Input.is_action_just_pressed("interact"):
			cabin.call("use", opening)
			if opening == "cachette":
				hud.call("show_message", "Une pièce secrète ! Elle cache des outils spéciaux pour les armes.")
		return
	# Cherche l'arme à ramasser la plus proche
	var nearest := -1
	var best := 2.6
	for i in range(pickups.size()):
		var p: Dictionary = pickups[i]
		if bool(p["spin"]) and p["node"] != null:
			(p["node"] as Node3D).rotate_y(delta * 1.2)
		var d := player.global_position.distance_to(p["pos"] as Vector3)
		if d < best:
			best = d
			nearest = i
	if nearest < 0:
		# Rien à prendre : une maison à réparer, un arbre à bûcher, une roche à piocher ?
		if not bool(batir.call("offer")) and not bool(travail.call("offer")):
			hud.call("set_hint", "")
		return
	var pick: Dictionary = pickups[nearest]
	if String(pick["mod"]) == "coffre":
		hud.call("set_hint", "E : fouiller le coffre")
	elif String(pick["mod"]) == "ravitaillement":
		hud.call("set_hint", "E : ouvrir la caisse de ravitaillement (santé, énergie, magie)")
	elif String(pick["mod"]) == "munitions":
		hud.call("set_hint", "E : ouvrir la caisse de munitions (remplit tes chargeurs)")
	elif _is_item(String(pick["mod"])) or String(pick["mod"]).begins_with("piece_"):
		hud.call("set_hint", "E : prendre %s" % pick["label"])
	elif String(pick["mod"]).begins_with("elite_"):
		hud.call("set_hint", "E : monter %s sur l'arme en main (%s)" % [pick["label"], ELITE_MODS[String(pick["mod"])][1]])
	elif String(pick["mod"]) != "":
		hud.call("set_hint", "E : monter %s sur l'arme en main" % pick["label"])
	else:
		var info: Dictionary = (player.get("weapons") as Array)[int(pick["index"])]
		hud.call("set_hint", "E : prendre %s" % info["name"])
	if Input.is_action_just_pressed("interact"):
		_take_pickup(nearest)


func _take_pickup(i: int) -> void:
	var pick: Dictionary = pickups[i]
	var mod := String(pick["mod"])
	if mod.begins_with("elite_"):
		if not bool(player.get("has_weapon")):
			hud.call("show_message", "Il te faut d'abord une arme.")
			return
		var windex := int(player.get("current"))
		if (elite_mods.get(str(windex), []) as Array).has(mod):
			hud.call("show_message", "Cette arme a déjà cette amélioration. Change d'arme (touches 1 à 8) pour la monter.")
			return
		_apply_elite(windex, mod)
		hud.call("show_message", "%s monté : %s." % [ELITE_MODS[mod][0], ELITE_MODS[mod][1]])
		_add_xp(60)
	elif mod == "ravitaillement":
		if float(player.get("health")) >= 100.0 and float(player.get("stamina")) >= 100.0 and float(player.get("mana")) >= 100.0:
			hud.call("show_message", "Tu es déjà en pleine forme. Garde cette caisse pour plus tard.")
			world.call("refuse_container", (world.get("crates") as Array)[int(pick["crate"])]["model"])
			return
		player.set("health", 100.0)
		player.set("stamina", 100.0)
		player.set("mana", 100.0)
		player.set("exhausted", false)
		world.call("open_crate", int(pick["crate"]), _loot_node("ravitaillement"))
		hud.call("show_message", "Ravitaillement : santé, énergie et magie au plein.")
	elif mod == "munitions":
		var filled := int(player.call("fill_magazines"))
		if filled == 0:
			hud.call("show_message", "Tes chargeurs sont déjà pleins. Garde cette caisse pour plus tard.")
			world.call("refuse_container", (world.get("crates") as Array)[int(pick["crate"])]["model"])
			return
		world.call("open_crate", int(pick["crate"]), _loot_node("munitions"))
		hud.call("show_message", "Munitions : %d chargeurs remplis." % filled)
	elif mod == "coffre":
		# Un coffre : on y trouve un objet (un chargeur vide si on avait déjà l'objet prévu)
		var chest_no := int(pick["chest"])
		var loot: String = LOOT[chest_no % LOOT.size()]
		# Un coffre sur quatre cache une pièce d'or (rare) ; quelques-uns un chargeur court
		if chest_no % 4 == 3:
			loot = "piece_%s_4" % String(PIECE_LABELS.keys()[(chest_no / 4) % 5])
		elif chest_no % 7 == 2:
			loot = "mag_court"
		var problem := String(player.call("apply_mod", loot))
		if problem != "" and loot != "chargeur_vide":
			loot = "chargeur_vide"
			problem = String(player.call("apply_mod", loot))
		if problem != "":
			hud.call("show_message", problem)
			world.call("refuse_container", (world.get("chests") as Array)[chest_no]["model"])
			return
		world.call("open_chest", chest_no, _loot_node(loot))
		note_found("coffres", _found_name(loot, ""))
		if loot.begins_with("piece_"):
			hud.call("show_message", "Dans le coffre : une pièce d'OR (%s). Monte-la ce soir, à l'atelier." % PIECE_LABELS[loot.split("_")[1]])
		elif loot == "mag_court":
			hud.call("show_message", "Dans le coffre : un chargeur court. Monte-le ce soir, à l'atelier.")
		else:
			hud.call("show_message", "Dans le coffre : %s." % LOOT_NAMES[loot])
		if int(player.call("add_plates", 1)) > 0:
			note_found("coffres", "plaque d'armure")
			hud.call("show_message", String((hud.get("message_label") as Label).text) + "\nEt une plaque d'armure (V).")
		_add_xp(25)
	elif mod != "" and not mod.begins_with("elite_"):
		# Une pièce : elle reste par terre si l'arme en main ne peut pas la recevoir
		var refusal := String(player.call("apply_mod", mod))
		if refusal != "":
			hud.call("show_message", refusal)
			return
		if mod.begins_with("piece_"):
			hud.call("show_message", "%s : à monter ce soir à l'atelier,\nou au magasin d'un village repris (T)." % pick["label"])
		elif mod.begins_with("plaque"):
			hud.call("show_message", "Plaque d'armure ramassée (%d en réserve). V pour la mettre." % int(player.get("plates")))
		elif mod == "chargeur_vide":
			hud.call("show_message", "Chargeur vide ramassé : tu le rempliras ce soir.")
		elif _is_item(mod):
			hud.call("show_message", "%s : nouveau look pour tes armes (C pour changer)." % pick["label"])
		else:
			hud.call("show_message", "%s monté sur ton arme." % pick["label"])
		_add_xp(25)
	if pick["node"] != null:
		(pick["node"] as Node3D).queue_free()
		if mod != "":
			note_found(String(pick.get("from", "ailleurs")), _found_name(mod, String(pick["label"])))
		elif started:
			note_found("ailleurs", String((player.get("weapons") as Array)[int(pick["index"])]["name"]))
	taken.append(int(pick["id"]))
	pickups.remove_at(i)
	hud.call("set_hint", "")
	if mod == "":
		player.call("give_weapon", int(pick["index"]))


func _loot_node(kind: String) -> Node3D:
	# L'objet qu'on voit sortir d'un coffre ou d'une caisse
	var holder := Node3D.new()
	var part: MeshInstance3D = null
	var gold := false
	var accessories := {"viseur": "viseur_point_rouge", "poignee": "poignee_verticale", "silencieux": "silencieux"}
	var gun: Node = ((player.get("weapons") as Array)[0] as Dictionary).get("glb")
	if accessories.has(kind):
		part = player.call("_take_piece", "accessoires_armes", accessories[kind]) as MeshInstance3D
	elif kind == "mag_court":
		part = player.call("_take_piece", "chargeurs", "chargeur_court_1940") as MeshInstance3D
	elif kind == "chargeur":
		part = player.call("_take_piece", "chargeurs", "chargeur_tambour_1940") as MeshInstance3D
	elif gun != null and (kind == "chargeur_vide" or kind == "munitions" or kind.begins_with("piece_")):
		# Copie de la vraie pièce de la mitraillette ; les pièces des coffres sont en or
		gold = kind.begins_with("piece_")
		var source := gun.get_node_or_null(kind.split("_")[1] if gold else "chargeur") as MeshInstance3D
		if source != null:
			part = MeshInstance3D.new()
			part.mesh = source.mesh
	if part != null:
		if gold:
			part.material_override = _mat(LEVEL_COLORS[4], 0.3, 0.8, 0.5)
		holder.add_child(part)
		# Toutes les pièces à une taille facile à voir, centrées sur le point « contenu »
		var bounds := part.get_aabb()
		var size := 0.45 / maxf(bounds.get_longest_axis_size(), 0.01)
		part.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), -bounds.get_center() * size)
	elif kind.begins_with("peinture_"):
		var skin: Dictionary = (player.get("SKINS") as Array)[int(kind.trim_prefix("peinture_"))]
		var can := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = 0.045
		tube.bottom_radius = 0.045
		tube.height = 0.2
		tube.material = _mat(skin["main"], 0.4, 0.2, 0.3)
		can.mesh = tube
		holder.add_child(can)
		_child_box(holder, Vector3(0, 0.125, 0), Vector3(0.05, 0.05, 0.05), _mat(Color(0.9, 0.9, 0.9), 0.4))
	elif kind == "sapin":
		var needles := _mat(Color(0.1, 0.36, 0.13), 0.9)
		_child_box(holder, Vector3.ZERO, Vector3(0.015, 0.34, 0.015), _mat(Color(0.35, 0.22, 0.12), 0.9))
		for k in range(6):
			_child_box(holder, Vector3(0, -0.1 + k * 0.05, 0), Vector3(0.22 - k * 0.03, 0.012, 0.03), needles)
			_child_box(holder, Vector3(0, -0.08 + k * 0.05, 0), Vector3(0.03, 0.012, 0.22 - k * 0.03), needles)
	else:
		# Trousse de secours
		_child_box(holder, Vector3.ZERO, Vector3(0.3, 0.2, 0.12), _mat(Color(0.95, 0.95, 0.93), 0.6))
		for side in [-0.063, 0.063]:
			_child_box(holder, Vector3(0, 0, float(side)), Vector3(0.12, 0.04, 0.006), _mat(Color(0.85, 0.08, 0.08), 0.6))
			_child_box(holder, Vector3(0, 0, float(side)), Vector3(0.04, 0.12, 0.006), _mat(Color(0.85, 0.08, 0.08), 0.6))
	return holder


func _is_item(kind: String) -> bool:
	return kind.begins_with("plaque") or kind.begins_with("peinture_") or kind == "sapin" or kind == "chargeur_vide"


func level() -> int:
	# Niveau personnel : il monte de plus en plus lentement
	return 1 + int(sqrt(float(xp) / 60.0))


func _add_xp(amount: int) -> void:
	var before := level()
	xp += amount
	if level() > before:
		hud.call("show_message", "Niveau %d atteint !" % level())
	_refresh_campaign()


func _on_weapon_taken(_index: int) -> void:
	if started:
		return
	# Première arme en main : la sirène s'éteint et la mission commence
	started = true
	# (partie reprise : c'est le matin, on laisse la sirène monter d'abord)
	_stop_siren(0.0 if loaded.is_empty() else MORNING_SIREN)
	hud.call("show_message", "Reprends le pays, village par village !\nV : mets tes plaques d'armure   ·   M : la carte")
	_fill_enemies()
	if loaded.is_empty():
		player.call("add_plates", 3)   # le gilet du Camp 54 : trois plaques pour commencer
	_restore_after_start()


# ---------------------------------------------------------------- infectés et soldats

func _warm_up() -> void:
	# La première fois qu'un genre d'objet se dessine, la carte graphique le prépare et l'image se fige
	# (0,15 s au premier survivant). On les montre donc tous, minuscules, pendant le chargement.
	Sfx.prepare()
	var cam: Camera3D = player.get("camera")
	var stage := Node3D.new()
	cam.add_child(stage)
	stage.position = Vector3(0, 0, -2.0)
	stage.scale = Vector3.ONE * 0.002
	for over in [false, true]:
		var tag := Label3D.new()
		tag.text = "E"
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = over
		tag.outline_size = 12
		stage.add_child(tag)
	var radio_tag := Label3D.new()      # « RADIO 12 » des patrouilles, toujours de la même taille à l'écran
	radio_tag.text = "RADIO 0123456789"
	radio_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	radio_tag.no_depth_test = true
	radio_tag.fixed_size = true
	radio_tag.pixel_size = 0.000001
	radio_tag.font_size = 40
	radio_tag.outline_size = 12
	stage.add_child(radio_tag)
	for scene in [EnemyScript.ZombieModel, EnemyScript.SoldierModel, EnemyScript.SoldierGun, TravailScript.HeroModel, BatirScript.CowModel, TravailScript.TruckModel, VillageoisScript.Man, VillageoisScript.Woman]:
		stage.add_child((scene as PackedScene).instantiate())
	stage.add_child(CampBase.new())
	for scene in [BookModel, DomeModel]:
		var magic := (scene as PackedScene).instantiate()
		stage.add_child(magic)
		(magic.get_node("AnimationPlayer") as AnimationPlayer).play("incantation" if scene == BookModel else "tenir")
	# Éclairs, traces de balles, sang et lueurs : sans ombrage, avec ou sans transparence
	for see_through in [false, true]:
		for lit in [false, true]:
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(1, 1, 1, 0.4 if see_through else 1.0)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if see_through else BaseMaterial3D.TRANSPARENCY_DISABLED
			m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL if lit else BaseMaterial3D.SHADING_MODE_UNSHADED
			m.emission_enabled = true
			for mesh in [BoxMesh.new(), SphereMesh.new()]:
				var mi := MeshInstance3D.new()
				mi.mesh = mesh
				mi.material_override = m
				stage.add_child(mi)
	for i in range(8):
		await get_tree().process_frame
	stage.queue_free()


func _make_enemy(pos: Vector3, is_soldier: bool, first_target: Node3D, is_elite: bool = false) -> CharacterBody3D:
	var e: CharacterBody3D = EnemyScript.new()
	e.set("ranged", is_soldier)
	e.set("elite", is_elite)
	e.set("target", first_target)
	e.set("fallback_target", player)
	# Plus les jours passent, plus ils sont rapides
	e.set("speed", minf(5.5, 2.8 + (day - 1) * 0.35 + today_kills * 0.03))
	e.set("blind", resting or sheltered)
	if not is_soldier:
		e.set("health", mini(110 + (day - 1) * 12, 230))   # de plus en plus coriaces
	# Plus on avance dans le jeu, plus ils sont malins (jours 1-2 : 0, 3-4 : 1, 5-6 : 2, 7 et plus : 3)
	e.set("smart", clampi((day - 1) / 2 + (1 if is_elite else 0), 0, 3))
	e.position = pos
	e.add_to_group("enemies")
	add_child(e)
	# Toujours connecté en premier : les autres fonctions se servent de « by_player »
	e.connect("died", _on_any_enemy_down.bind(e, "elite" if is_elite else ("soldat" if is_soldier else "infecte")))
	if is_soldier:
		e.connect("died", _on_soldier_down.bind(e, is_elite))
	return e


func _free_spot(center: Vector3, min_dist: float, max_dist: float) -> Vector3:
	# Cherche autour d'un point un endroit libre (pas dans une maison ni dans un arbre)
	var shape := SphereShape3D.new()
	shape.radius = 0.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	var space := get_world_3d().direct_space_state
	var spot := center
	for attempt in range(12):
		var ang := rng.randf() * TAU
		var dist := rng.randf_range(min_dist, max_dist)
		spot = center + Vector3(cos(ang) * dist, 1.0, sin(ang) * dist)
		spot.x = clampf(spot.x, -550.0, 550.0)
		spot.z = clampf(spot.z, -1090.0, 55.0)
		spot.y = 1.0
		query.transform = Transform3D(Basis.IDENTITY, spot)
		if space.intersect_shape(query, 1).is_empty():
			break
	return spot


func _spawn_enemy() -> void:
	# Les ennemis qui rôdent arrivent de tous les côtés, autour du joueur
	var pos := _free_spot(player.global_position, 30.0, 70.0)
	for attempt in range(6):
		if not _in_base(pos):
			break
		pos = _free_spot(player.global_position, 45.0, 85.0)
	# De plus en plus de soldats au fil des jours
	# (presque jamais dans un secteur repris)
	var odds := 0.04 if secured(player.global_position) else minf(0.5, 0.15 + day * 0.05)
	var e := _make_enemy(pos, rng.randf() < odds, player)
	e.connect("died", _on_enemy_died)


func _enemy_target() -> int:
	# Nombre d'ennemis voulu : il monte chaque jour, et encore plus la nuit
	# Le jour 1 est plus calme
	var count := MAX_ENEMIES + (day - 1) * 2
	if day == 1:
		count = 2 + int(clampf(clock / day_length, 0.0, 1.0) * 5.0)
	if clock >= day_length * AUTO_CAMP:
		return 0      # après 20 h, plus personne n'arrive : on finit le combat, puis on campe
	if clock >= day_length:
		count += 3
	# Un village repris est une base : plus personne n'y rôde
	if is_instance_valid(player) and _in_base(player.global_position):
		return 0
	# Secteur repris : on peut y travailler, les infectés y viennent rarement (décidé par Alex)
	if is_instance_valid(player) and secured(player.global_position):
		return 1 if clock < day_length else 3
	# Les villages attirent plus d'ennemis, et de plus en plus chaque jour
	if is_instance_valid(player) and String(world.call("village_at", player.global_position)) != "":
		count += 2 + day
	return mini(count, 24)


func _fill_enemies() -> void:
	if not started or resting:
		return
	var missing := _enemy_target() - get_tree().get_nodes_in_group("enemies").size()
	for i in range(missing):
		_spawn_enemy()


func _on_enemy_died() -> void:
	_add_score()
	get_tree().create_timer(2.5).timeout.connect(_fill_enemies)


func _add_score() -> void:
	if not by_player:
		return
	score += 1
	today_kills += 1
	_add_xp(10)
	hud.call("set_score", score)


# ---------------------------------------------------------------- alliés

func _activate_site(i: int) -> void:
	# Le joueur approche d'un survivant : il est attaqué par deux infectés
	var pos := _free_spot((world.get("survivor_sites") as Array)[i], 0.0, 3.0)
	var kinds := ["homme", "femme", "homme", "enfant", "femme", "homme"]
	site_state[i] = 1
	var ally: CharacterBody3D = AllyScript.new()
	ally.set("player", player)
	ally.set("kind", kinds[i % kinds.size()])
	ally.set_meta("site", i)
	ally.position = pos
	add_child(ally)
	var attackers: Array = []
	# Le jour 1, un seul infecté l'attaque ; ensuite deux
	var offsets := [Vector3(5, 0, 3), Vector3(-4, 0, 5)]
	if day == 1:
		offsets = [Vector3(5, 0, 3)]
	for offset in offsets:
		var e := _make_enemy(_free_spot(pos + offset, 0.0, 2.0), false, ally)
		e.set_meta("camp", -2)
		e.connect("died", _add_score)
		attackers.append(e)
	ally.set("attackers", attackers)
	_connect_ally(ally)
	var who := {"homme": "Un homme", "femme": "Une femme", "enfant": "Un enfant"}
	hud.call("show_message", "%s est en danger tout près ! Élimine les infectés qui l'attaquent." % who[kinds[i % kinds.size()]])


func _activate_camp(i: int) -> void:
	# Le joueur approche d'un camp ennemi : ses soldats le défendent
	var pos: Vector3 = (world.get("enemy_camps") as Array)[i]["pos"]
	camp_state[i] = 1
	camp_kills[i] = 0
	camp_size[i] = 3 if day == 1 else mini(4 + day, 8)
	for k in range(camp_size[i]):
		var e := _make_enemy(_free_spot(pos, 3.0, 12.0), true, player)
		e.set_meta("camp", i)
		e.connect("died", _on_camp_soldier_died.bind(i))
	hud.call("show_message", "Camp ennemi en vue : %d soldats le défendent." % camp_size[i])


func _on_camp_soldier_died(i: int) -> void:
	_add_score()
	camp_kills[i] += 1
	if camp_state[i] == 1 and camp_kills[i] >= camp_size[i]:
		camp_state[i] = 2
		world.call("camp_cleared", i)
		hud.call("show_message", "Camp ennemi détruit ! Le drapeau du pays flotte de nouveau.")
		_add_xp(150)
		_gain("camp")
		_refresh_goals()


# ---------------------------------------------------------------- villages repris, bases et ferraille

func _on_any_enemy_down(e: CharacterBody3D, kind: String) -> void:
	# Zombies et soldats se battent entre eux : pas de récompense pour un ennemi tué par l'autre camp
	by_player = not bool(e.get("killed_by_rival"))
	if by_player:
		_gain(kind)


func _gain(what: String) -> void:
	ferraille += int(GAIN[what])
	_refresh_campaign()


func _in_base(p: Vector3) -> bool:
	var i := int(world.call("village_index_at", p, 0.0))
	return i >= 0 and i < village_state.size() and village_state[i] == 2


func secured(p: Vector3) -> bool:
	# Les alentours d'un village repris ; ceux du Camp 54 une fois Sainte-Aurore reprise
	var i := int(world.call("village_index_at", p, 70.0))
	if i >= 0 and village_state[i] == 2:
		return true
	return village_state[0] == 2 and p.distance_to(CAMP_POS) < 130.0


func village_survivors_left(i: int) -> int:
	# Les trois premiers survivants de la liste sont ceux du village 0, les trois suivants ceux du village 1...
	var left := 0
	for k in range(3):
		if site_state[i * 3 + k] != 2:
			left += 1
	return left


func village_state_named(title: String) -> int:
	var villages: Array = world.get("VILLAGES")
	for i in range(villages.size()):
		if String(villages[i]["name"]) == title:
			return village_state[i]
	return 0


func freed_count() -> int:
	return village_state.count(2)


func _check_villages(here: Vector3) -> void:
	here_village = int(world.call("village_index_at", here, 15.0))
	for i in range(village_state.size()):
		if village_state[i] == 1:
			var c: Vector3 = (world.get("VILLAGES") as Array)[i]["center"]
			if c.distance_to(here) > 170.0:
				# On est reparti : le reste de la garnison attend notre retour
				village_state[i] = 0
				for e in get_tree().get_nodes_in_group("enemies"):
					if int((e as Node).get_meta("village", -1)) == i:
						(e as Node).remove_from_group("enemies")
						(e as Node).queue_free()
				_refresh_goals()
			else:
				_try_free_village(i)
	if here_village >= 0 and village_state[here_village] == 0 and not resting:
		_activate_village(here_village)


func _activate_village(i: int) -> void:
	# La garnison du village. Des soldats, dès le jour 1.
	# Pas de mélange : zombies et soldats se battraient entre eux.
	village_state[i] = 1
	if village_left[i] < 0:
		village_left[i] = 4 if day == 1 else mini(3 + day, 10)
	var village: Dictionary = (world.get("VILLAGES") as Array)[i]
	for k in range(village_left[i]):
		var e := _make_enemy(_free_spot(village["center"], 12.0, 45.0), true, player)
		e.set_meta("camp", -4)
		e.set_meta("village", i)
		e.connect("died", _on_garrison_died.bind(i))
	hud.call("show_message", "%s est aux mains de l'ennemi.\nPour le reprendre : %d ennemis à éliminer, %d survivants à sauver." % [village["name"], village_left[i], village_survivors_left(i)])
	_refresh_goals()


func _on_garrison_died(i: int) -> void:
	_add_score()
	village_left[i] = maxi(0, village_left[i] - 1)
	if village_left[i] == 0 and village_survivors_left(i) > 0:
		hud.call("show_message", "La garnison est éliminée. Reste à sauver : %d survivants." % village_survivors_left(i))
	_refresh_goals()
	_try_free_village(i)


func _try_free_village(i: int) -> void:
	if village_state[i] != 1 or village_left[i] != 0 or village_survivors_left(i) > 0:
		return
	village_state[i] = 2
	world.call("village_freed", i)
	today_villages.append(String((world.get("VILLAGES") as Array)[i]["name"]))
	_gain("village")
	_add_xp(200)
	_refresh_goals()
	if not won:
		hud.call("show_message", "%s EST LIBRE !\nLe village devient une base : achète et modifie tes armes au magasin, près du drapeau." % String((world.get("VILLAGES") as Array)[i]["name"]).to_upper())


func _bed_near() -> Node3D:
	# Le lit de l'hôpital le plus proche, s'il est à portée de main
	var best: Node3D = null
	var limit := 1.7
	for b in (world.get("hospital_beds") as Array):
		var d := (b as Node3D).global_position - player.global_position
		d.y = 0.0
		if d.length() < limit:
			limit = d.length()
			best = b
	return best


func lie_down(bed: Node3D) -> void:
	# On se couche, la santé remonte au plein en quelques secondes, puis on se relève.
	# Un coup reçu réveille tout de suite.
	if in_bed or resting:
		return
	if float(player.get("health")) >= 100.0:
		hud.call("show_message", "Tu es déjà en pleine santé.")
		return
	if not bool(player.call("_is_safe")):
		hud.call("show_message", "Trop dangereux de te coucher : l'ennemi est tout près.")
		return
	in_bed = true
	player.set("frozen", true)
	player.velocity = Vector3.ZERO
	hud.call("set_hint", "")
	var cam: Camera3D = player.get("camera")
	var holder: Node3D = player.get("holder")
	holder.visible = false
	var standing := cam.transform
	var up := cam.global_transform
	var head := bed.to_global(Vector3(0, 0.88, -0.72))
	var lying := Transform3D(Basis.IDENTITY, head).looking_at(bed.to_global(Vector3(0, 1.75, 0.9)), Vector3.UP)
	var down := create_tween()
	down.tween_property(cam, "global_transform", lying, 1.0).from(up).set_trans(Tween.TRANS_SINE)
	await down.finished
	var step := (100.0 - float(player.get("health"))) / BED_TIME
	var hurt := false
	while float(player.get("health")) < 100.0:
		await get_tree().physics_frame
		if float(player.get("since_hit")) < 5.0:
			hurt = true
			break
		player.set("health", minf(100.0, float(player.get("health")) + step * get_physics_process_delta_time()))
		player.call("_refresh_hud")
		hud.call("set_channel", "Tu te reposes...  %d %%" % int(player.get("health")))
	hud.call("set_channel", "")
	if hurt:
		hud.call("show_message", "On t'attaque ! Debout !")
	else:
		hud.call("flash_heal")
		hud.call("show_message", "Tu es en pleine santé.")
	var rise := create_tween()
	rise.tween_property(cam, "transform", standing, 0.2 if hurt else 0.8).set_trans(Tween.TRANS_SINE)
	await rise.finished
	cam.transform = standing
	holder.visible = true
	player.set("frozen", false)
	in_bed = false


func shop_near() -> bool:
	var spots: Array = world.get("shop_spots")
	for i in range(spots.size()):
		if village_state[i] == 2 and (spots[i] as Vector3).distance_to(player.global_position) < 3.2:
			return true
	return false


func buy_weapon(index: int) -> void:
	player.call("give_weapon", index)
	_remove_weapon_pickups(index)


func _remove_weapon_pickups(index: int) -> void:
	for i in range(pickups.size() - 1, -1, -1):
		if int(pickups[i]["index"]) == index:
			(pickups[i]["node"] as Node3D).queue_free()
			pickups.remove_at(i)


# ---------------------------------------------------------------- alarmes et renforts d'élite

func _apply_elite(windex: int, kind: String) -> void:
	# Les meilleures améliorations, prises aux soldats d'élite. Une de chaque sorte par arme.
	var w: Dictionary = (player.get("weapons") as Array)[windex]
	match kind:
		"elite_canon":
			w["damage"] = float(w["damage"]) * 1.3
		"elite_detente":
			w["interval"] = float(w["interval"]) * 0.8
		"elite_lunette":
			w["spread"] = float(w["spread"]) * 0.4
		"elite_crosse":
			w["recoil"] = float(w["recoil"]) * 0.5
			w["kick"] = float(w["kick"]) * 0.6
	(w["mods"] as Array).append(ELITE_MODS[kind][0])
	player.call("attach_elite", windex, kind)
	if not elite_mods.has(str(windex)):
		elite_mods[str(windex)] = []
	(elite_mods[str(windex)] as Array).append(kind)
	player.call("_refresh_hud")


func _check_alarms(here: Vector3) -> void:
	# À partir du jour 2 : quand le joueur entre dans un village, un guetteur ennemi
	# court vers le poste d'alarme pour appeler des renforts. On peut l'arrêter avant.
	var alarms: Array = world.get("alarms")
	var villages: Array = world.get("VILLAGES")
	for i in range(alarms.size()):
		if alarm_state[i] == 1:
			alarm_wait[i] -= 1.0
			if alarm_wait[i] <= 0.0:
				_sound_alarm(i)   # personne ne l'a arrêté à temps
			continue
		var c: Vector3 = villages[i]["center"]
		if village_state[i] == 2 or alarm_state[i] != 0 or day < 2 or resting or absf(here.x - c.x) > 55.0 or absf(here.z - c.z) > 58.0:
			continue
		alarm_state[i] = 1
		alarm_wait[i] = 40.0
		var post: Vector3 = alarms[i]["pos"]
		# Le guetteur part du côté opposé au joueur, sur le trottoir (jamais dans une maison)
		var away := 1.0 if post.z > here.z else -1.0
		var start := _free_spot(Vector3(c.x - 5.0, 1.0, post.z + away * 32.0), 0.0, 2.5)
		var runner := _make_enemy(start, true, player)
		runner.set_meta("camp", -3)
		var way: Array[Vector3] = alarms[i]["way"]
		runner.set("errand", [way[0], way[1], way[0]] as Array[Vector3])
		runner.set("on_errand", true)
		runner.set("speed", 4.6)
		var tag := Label3D.new()
		tag.text = "GUETTEUR"
		tag.font_size = 48
		tag.pixel_size = 0.006
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.modulate = Color(1.0, 0.8, 0.1)
		tag.no_depth_test = true
		tag.position = Vector3(0, 1.5, 0)
		runner.add_child(tag)
		runner.connect("errand_done", _sound_alarm.bind(i))
		runner.connect("died", _on_runner_died.bind(i))
		hud.call("show_message", "Un guetteur court vers le téléphone, dans une maison !\nArrête-le avant qu'il appelle des renforts.")


func _on_runner_died(i: int) -> void:
	_add_score()
	if alarm_state[i] == 1:
		alarm_state[i] = 3
		hud.call("show_message", "Guetteur éliminé : l'alarme n'a pas sonné.")
		if by_player:
			_add_xp(40)


func _sound_alarm(i: int) -> void:
	if alarm_state[i] != 1:
		return
	alarm_state[i] = 2
	world.call("set_alarm", i, true)
	var horn := AudioStreamPlayer.new()
	horn.stream = Sfx.siren(1.5, 5.0)
	horn.volume_db = -10.0
	add_child(horn)
	horn.play()
	get_tree().create_timer(8.0).timeout.connect(horn.queue_free)
	hud.call("show_message", "L'ALARME SONNE ! Des renforts d'élite arrivent.")
	calls += 1
	get_tree().create_timer(5.0).timeout.connect(_send_help.bind(i, calls % 2 == 1))


func _send_help(i: int, armored: bool) -> void:
	# Un appel sur deux, c'est le blindé (le premier toujours) ; sinon le camion.
	# Le véhicule entre par le bout du village le plus loin du joueur et s'arrête près du centre
	var c: Vector3 = (world.get("VILLAGES") as Array)[i]["center"]
	var side := -1.0 if player.global_position.z > c.z else 1.0
	var from := c + Vector3(1.7, 0, side * 62.0)
	var stop := c + Vector3(1.7, 0, side * 20.0)
	if armored:
		var tank: Node3D = BlindeScript.new()
		tank.set("player", player)
		tank.set("stop", c + Vector3(0, 0, side * 30.0))
		tank.position = c + Vector3(0, 0, side * 66.0)
		tank.connect("arrived", _unload_truck.bind(tank))
		tank.connect("destroyed", _on_tank_destroyed)
		add_child(tank)
		hud.call("show_message", "UN BLINDÉ ARRIVE ! Reste à l'abri de sa tourelle.\nSon point faible : le moteur, à l'arrière. La boule de feu marche bien aussi.")
		return
	var truck: Node3D = world.call("make_truck", from, 0.0 if side > 0.0 else PI)
	var drive := create_tween()
	drive.tween_property(truck, "position", stop, 4.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	drive.tween_callback(_unload_truck.bind(truck))
	# Le camion repart plus tard (il disparaît quand le joueur est loin, au changement de jour)
	get_tree().create_timer(240.0).timeout.connect(truck.queue_free)


func _on_tank_destroyed() -> void:
	ferraille += 60
	_add_xp(100)
	_refresh_campaign()
	hud.call("show_message", "BLINDÉ DÉTRUIT !   +60 ferraille")


func _unload_truck(vehicle: Node3D, how_many: int = 0) -> void:
	# Le camion se vide sur le côté, le blindé par ses portes arrière
	var tank := vehicle.is_in_group("vehicles")
	var out := vehicle.global_position + (vehicle.global_basis.z * 6.0 if tank else Vector3(3.5, 0, 0))
	var count := how_many if how_many > 0 else mini(3 + day / 2, 7)
	elite_left = count
	elite_dropped = false
	for k in range(count):
		var e := _make_enemy(_free_spot(out, 0.0, 3.0) if tank else _free_spot(out + Vector3.UP, 1.0, 7.0), true, player, true)
		e.set_meta("camp", -3)
		e.connect("died", _on_elite_died.bind(e))
	hud.call("show_message", "%d soldats d'élite descendent du %s. Ils portent les meilleures améliorations." % [count, "blindé" if tank else "camion"])


func _on_elite_died(e: CharacterBody3D) -> void:
	_add_score()
	if by_player:
		_add_xp(20)
	elite_left -= 1
	# Environ un sur deux laisse tomber une amélioration ; au moins une par vague
	if rng.randf() < 0.5 or (elite_left <= 0 and not elite_dropped):
		elite_dropped = true
		var kinds: Array = ELITE_MODS.keys()
		var kind: String = kinds[elite_drop_count % kinds.size()]
		elite_drop_count += 1
		var at := e.global_position
		_add_mod_pickup(kind, String(ELITE_MODS[kind][0]), Vector3(at.x, 1.0, at.z), Color(1.0, 0.75, 0.1), "soldats")
	if elite_left <= 0:
		hud.call("show_message", "Renforts d'élite éliminés !")


# ---------------------------------------------------------------- établi et pièces à niveaux

func open_bench() -> void:
	# Décidé par Alex : le jour, seulement au magasin d'un village repris ; le soir, à l'atelier
	if not shop_near():
		hud.call("show_message", "Modifie tes armes au magasin d'un village repris,\nou ce soir à l'atelier.")
	elif not bool(player.get("has_weapon")):
		hud.call("show_message", "Il te faut d'abord une arme.")
	else:
		etabli.call("open")


func _drop_piece(at: Vector3, level: int) -> bool:
	# Laisse tomber une pièce de ce niveau que le joueur n'a pas encore
	var stock: Dictionary = player.get("piece_stock")
	var missing: Array = []
	for piece in stock:
		if not (stock[piece] as Array).has(level):
			missing.append(piece)
	if missing.is_empty():
		return false
	var piece_name: String = missing[rng.randi_range(0, missing.size() - 1)]
	_add_mod_pickup("piece_%s_%d" % [piece_name, level], "%s niveau %s" % [PIECE_LABELS[piece_name], LEVEL_LABELS[level]], Vector3(at.x, 1.0, at.z), LEVEL_COLORS[level], "soldats")
	return true


func _on_soldier_down(e: CharacterBody3D, is_elite: bool) -> void:
	if by_player:
		today_soldiers += 1
	# Souvent une plaque d'armure ; toujours pour les soldats d'élite
	if is_elite or rng.randf() < 0.35:
		_add_mod_pickup("plaque", "Plaque d'armure", Vector3(e.global_position.x - 0.7, 1.0, e.global_position.z - 0.5), Color(0.3, 0.42, 0.55), "soldats")
	# Soldats ordinaires : parfois une pièce bleue. Soldats d'élite : souvent une pièce rouge.
	if rng.randf() < (0.4 if is_elite else 0.15):
		_drop_piece(e.global_position + Vector3(0.8, 0, 0.5), 3 if is_elite else 2)


func found_count() -> int:
	return site_state.count(2)


func cleared_count() -> int:
	return camp_state.count(2)


func _refresh_goals() -> void:
	var goals := "Villages repris : %d / %d\n" % [freed_count(), village_state.size()]
	if here_village >= 0 and village_state[here_village] == 1:
		goals += "%s : reste %d ennemis, %d survivants\n" % [(world.get("VILLAGES") as Array)[here_village]["name"], village_left[here_village], village_survivors_left(here_village)]
	hud.call("set_saved", goals + "Survivants trouvés : %d / %d\nCamps ennemis détruits : %d / %d\nLieux découverts : %d / %d" % [found_count(), site_state.size(), cleared_count(), camp_state.size(), discovered.size(), (world.get("places") as Array).size()])
	if not won and village_state.size() > 0 and freed_count() == village_state.size():
		won = true
		hud.call("show_summary", "LE PAYS EST LIBRE\n\nTous les villages sont repris.\n\nPour notre pays, pour nos frères.\nBravo, soldat.")
		get_tree().create_timer(12.0).timeout.connect(func() -> void: hud.call("hide_summary"))


func _connect_ally(ally: CharacterBody3D) -> void:
	ally.connect("died", _on_ally_died.bind(ally))
	ally.connect("role_chosen", _on_ally_role.bind(ally))
	ally.connect("arrived", _on_ally_arrived)


func _on_ally_role(role: String, ally: CharacterBody3D) -> void:
	saved += 1
	today_saved += 1
	if ally.has_meta("site"):
		site_state[int(ally.get_meta("site"))] = 2
	_add_xp(50)
	_gain("survivant")
	_refresh_goals()
	ally.set_meta("person", int(taches.call("add", String(ally.get("kind")), role)))
	_count_people()
	ally.set("destination", _guard_post(guards - 1) if role == "garde" else CAMP_POS)
	var who := String((taches.call("find", int(ally.get_meta("person"))) as Dictionary)["name"])
	hud.call("show_message", "%s rejoint ton équipe et combat à tes côtés." % who if role == "equipe" else "%s : %s. En route vers le Camp 54." % [who, String(TachesScript.JOBS[role][0]).to_lower()])
	_refresh_campaign()


func _on_ally_arrived(role: String) -> void:
	if role == "batisseur" and fort_built < builders:
		_add_fortification()
	_refresh_campaign()


func _on_ally_died(ally: CharacterBody3D) -> void:
	var role := String(ally.get("role"))
	if role == "equipe":
		_lose(ally)
		hud.call("show_message", "Un membre de ton équipe est tombé...")
	elif role == "garde":
		_lose(ally)
		hud.call("show_message", "Un garde du Camp 54 est tombé...")
	else:
		hud.call("show_message", "Un survivant est tombé... Reviens plus tard, il y en a peut-être un autre.")
		if ally.has_meta("site"):
			var site := int(ally.get_meta("site"))
			site_state[site] = 0
			site_wait[site] = 40.0
	_refresh_campaign()


# ---------------------------------------------------------------- Camp 54

func _build_camp() -> void:
	# Le camp des réfugiés, autour de la tente de départ
	var canvas := _mat(Color(0.3, 0.33, 0.22), 1.0)
	var wood := _mat(Color(0.5, 0.35, 0.2), 0.85)
	# Dix tentes : deux de chaque côté de la nôtre, six derrière
	for spot in [Vector3(-7, 0, 44), Vector3(7, 0, 44), Vector3(-7, 0, 39), Vector3(7, 0, 39),
			Vector3(-7, 0, 49.5), Vector3(0, 0, 50.5), Vector3(7, 0, 49.5),
			Vector3(-7, 0, 55), Vector3(0, 0, 56), Vector3(7, 0, 55)]:
		_camp_tent(spot, canvas, wood)
	# Feu de camp
	_cyl(Vector3(-3.5, 0.1, 38.5), 0.5, 0.2, _mat(Color(0.25, 0.25, 0.25)), false)
	_box(Vector3(-3.5, 0.3, 38.5), Vector3(0.3, 0.3, 0.3), _mat(Color(1.0, 0.5, 0.1), 0.5, 0.0, 3.0), false)
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.6, 0.3)
	fire.light_energy = 1.5
	fire.omni_range = 9.0
	fire.position = Vector3(-3.5, 1.0, 38.5)
	add_child(fire)
	# Panneau d'entrée
	_box(Vector3(-3.2, 1.6, 33.5), Vector3(0.15, 3.2, 0.15), wood)
	_box(Vector3(3.2, 1.6, 33.5), Vector3(0.15, 3.2, 0.15), wood)
	_box(Vector3(0, 3.0, 33.5), Vector3(6.6, 0.9, 0.1), wood, false)
	camp_sign = Label3D.new()
	camp_sign.text = "CAMP 54"
	camp_sign.font_size = 120
	camp_sign.pixel_size = 0.005
	camp_sign.outline_size = 16
	camp_sign.position = Vector3(0, 3.0, 33.44)
	camp_sign.rotation.y = PI
	add_child(camp_sign)
	# Fortifications et gardes déjà gagnés (partie reprise)
	for i in range(builders):
		_add_fortification()


func _add_fortification() -> void:
	# Chaque bâtisseur ajoute un mur de sacs de sable et une barrière autour du camp
	if fort_built >= FORT_SPOTS.size():
		return
	var spot := FORT_SPOTS[fort_built]
	fort_built += 1
	var sand := _mat(Color(0.62, 0.55, 0.4), 1.0)
	var steel := _mat(Color(0.2, 0.2, 0.22), 0.5, 0.8)
	var along_x := absf(spot.x) < 11.0
	var size := Vector3(3.4, 0.45, 0.7) if along_x else Vector3(0.7, 0.45, 3.4)
	for layer in range(3):
		_box(spot + Vector3(0, 0.225 + layer * 0.45, 0), size * (1.0 - layer * 0.06), sand)
	var post := Vector3(1.5, 0, 0) if along_x else Vector3(0, 0, 1.5)
	_box(spot + post + Vector3(0, 1.0, 0), Vector3(0.08, 2.0, 0.08), steel, false)
	_box(spot - post + Vector3(0, 1.0, 0), Vector3(0.08, 2.0, 0.08), steel, false)
	_box(spot + Vector3(0, 1.9, 0), Vector3(3.2, 0.04, 0.04) if along_x else Vector3(0.04, 0.04, 3.2), steel, false)


func open_tasks(ally: CharacterBody3D) -> void:
	task_menu.call("open", ally)


func _lose(ally: CharacterBody3D) -> void:
	taches.call("remove", int(ally.get_meta("person", -1)))
	_count_people()


func _count_people() -> void:
	refugees = int(taches.call("count", "refugie"))
	builders = int(taches.call("count", "batisseur"))
	guards = int(taches.call("count", "garde"))
	team = int(taches.call("count", "equipe"))


func _guard_post(n: int) -> Vector3:
	return GUARD_POSTS[n % GUARD_POSTS.size()] + Vector3(0, 0, 1.8) * (n / GUARD_POSTS.size())


func sync_people() -> void:
	# Après le journal ou une reprise : chacun est là où sa tâche le demande
	_count_people()
	var there: Array[int] = []
	for a in get_tree().get_nodes_in_group("allies"):
		if String(a.get("role")) == "":
			continue
		var id := int(a.get_meta("person", -1))
		var p: Dictionary = taches.call("find", id)
		if p.is_empty() or String(p["job"]) != String(a.get("role")):
			(a as Node).queue_free()
		else:
			there.append(id)
	var near := 0
	var post := 0
	for p in (taches.get("people") as Array):
		var job := String(p["job"])
		if job == "equipe":
			near += 1
			if not there.has(int(p["id"])):
				_spawn_member(p, player.global_position + Vector3(0.5 + near, 0.2, -1.5))
		elif job == "garde":
			if not there.has(int(p["id"])):
				_spawn_member(p, _guard_post(post))
			post += 1
	while fort_built < mini(builders, FORT_SPOTS.size()):
		_add_fortification()
	_refresh_campaign()


func _spawn_member(person: Dictionary, pos: Vector3) -> void:
	# Quelqu'un déjà sauvé : garde ou membre de l'équipe
	var ally: CharacterBody3D = AllyScript.new()
	ally.set("player", player)
	ally.set("kind", String(person["kind"]))
	ally.set("role", String(person["job"]))
	ally.set_meta("person", int(person["id"]))
	ally.position = pos
	add_child(ally)
	_connect_ally(ally)


func _refresh_campaign() -> void:
	if hud == null:
		return
	var t := clock / day_length
	var phase := "Nuit"
	if t < 0.5:
		phase = "Matin"
	elif t < 0.84:
		phase = "Après-midi"
	elif t < 1.0:
		phase = "Soir"
	hud.call("set_day", "Jour %d  ·  %s  ·  %s  ·  Niveau %d%s" % [day, game_time(), phase, level(), "  ·  DÉMO" if DEMO else ""])
	hud.call("set_camp", "Camp 54 : %d à l'abri · %d au travail · %d à la garde\nÉquipe : %d   ·   Ferraille : %d%s" % [refugees, int(taches.call("working")), guards, team, ferraille, travail.call("stock_text") if travail != null else ""])
	if camp_sign:
		camp_sign.text = "CAMP 54"


# ---------------------------------------------------------------- jour et nuit

func game_time() -> String:
	# L'horloge du jeu : le jour commence à 6 h ; 12 heures du jeu passent en day_length secondes
	var minutes := int(6.0 * 60.0 + clock / day_length * 720.0) % 1440
	return "%02d h %02d" % [minutes / 60, minutes % 60]


func _update_day(delta: float) -> void:
	if started and not resting:
		clock += delta
	var t := clampf(clock / day_length, 0.0, 1.0)
	var night := smoothstep(0.72, 1.0, t)
	# Le soleil descend et faiblit, la lune se lève
	sun.rotation_degrees.x = lerpf(-55.0, -6.0, t * t)
	sun.light_energy = lerpf(1.3, 0.0, night)
	sun.light_color = Color(1.0, 0.95, 0.86).lerp(Color(1.0, 0.55, 0.3), sin(night * PI))
	moon_light.light_energy = 0.45 * night
	moon.visible = night > 0.5
	# Le ciel ne change que par petits paliers (c'est coûteux à recalculer)
	var step := int(night * 30.0)
	if step != sky_step:
		sky_step = step
		var dusk := sin(night * PI)
		var horizon := Color(0.7, 0.76, 0.82).lerp(Color(0.95, 0.5, 0.3), dusk * 0.8).lerp(Color(0.05, 0.07, 0.14), night * night)
		sky_mat.sky_top_color = Color(0.22, 0.42, 0.72).lerp(Color(0.015, 0.025, 0.07), night)
		sky_mat.sky_horizon_color = horizon
		Decor.nuit(sky_mat, night)
		sky_mat.ground_horizon_color = horizon
		env.fog_light_color = horizon
		env.ambient_light_energy = lerpf(1.0, 2.2, night)
	if started and not resting and int(clock) != int(clock - delta):
		_refresh_campaign()
		_every_second()
		if day == 1 and int(clock) % 60 == 0:
			_fill_enemies()
	if started and clock >= day_length and not night_announced:
		night_announced = true
		hud.call("show_message", "18 h, la nuit tombe : les infectés sont plus nombreux. L : camp de survie.\nSinon il se fera tout seul à 20 h, une fois le combat fini.")
		_fill_enemies()
		_refresh_campaign()


func _every_second() -> void:
	var here := player.global_position
	# Les ennemis laissés très loin derrière disparaissent ; d'autres viendront près du joueur
	var removed := false
	for e in get_tree().get_nodes_in_group("enemies"):
		var enemy := e as Node3D
		var far := enemy.global_position.distance_to(here)
		if far > 130.0 and not enemy.has_meta("camp"):
			enemy.remove_from_group("enemies")
			enemy.queue_free()
			removed = true
		elif far > 190.0:
			enemy.remove_from_group("enemies")
			enemy.queue_free()
	if removed:
		_fill_enemies()
	# Les survivants : ils apparaissent quand on s'approche de l'endroit où ils se cachent
	var sites: Array = world.get("survivor_sites")
	for i in range(sites.size()):
		site_wait[i] = maxf(0.0, site_wait[i] - 1.0)
		var d := (sites[i] as Vector3).distance_to(here)
		if site_state[i] == 0 and site_wait[i] <= 0.0 and d < 70.0 and not resting:
			_activate_site(i)
		elif site_state[i] == 1 and d > 200.0:
			# On est reparti sans le sauver : il se cache de nouveau
			for a in get_tree().get_nodes_in_group("allies"):
				if (a as Node).has_meta("site") and int((a as Node).get_meta("site")) == i and String((a as Node).get("role")) == "":
					(a as Node).queue_free()
			site_state[i] = 0
	var at_bench := shop_near()
	if at_bench and not near_bench:
		hud.call("show_message", "Magasin : E pour acheter, T pour modifier tes armes.")
	near_bench = at_bench
	_check_alarms(here)
	# Les camps ennemis
	var camps: Array = world.get("enemy_camps")
	for i in range(camps.size()):
		var d2 := (camps[i]["pos"] as Vector3).distance_to(here)
		if camp_state[i] == 0 and d2 < 95.0 and not resting:
			_activate_camp(i)
		elif camp_state[i] == 1 and d2 > 200.0:
			camp_state[i] = 0   # on a fui : le camp se reforme
	# Les lieux qu'on découvre en s'approchant
	var places: Array = world.get("places")
	for i in range(places.size()):
		if not discovered.has(i) and (places[i]["pos"] as Vector3).distance_to(here) < 60.0:
			discovered.append(i)
			hud.call("show_message", "Lieu découvert : %s" % places[i]["name"])
			_add_xp(20)
			_refresh_goals()
	_check_villages(here)
	# Boussole : vers où on regarde, et où est le Camp 54
	var names := ["nord", "nord-est", "est", "sud-est", "sud", "sud-ouest", "ouest", "nord-ouest"]
	var facing := -player.global_transform.basis.z
	var head := int(round(atan2(facing.x, -facing.z) / (PI / 4.0)))
	var to_camp := CAMP_POS - here
	var camp_dir := int(round(atan2(to_camp.x, -to_camp.z) / (PI / 4.0)))
	var compass := "Tu regardes vers le %s   ·   Camp 54 : %d m au %s" % [names[posmod(head, 8)], int(to_camp.length()), names[posmod(camp_dir, 8)]]
	# Le plan de marche choisi la veille : on suit les étapes une par une
	if not plan.is_empty():
		var stop: Vector3 = places[plan[0]]["pos"]
		if Vector2(stop.x - here.x, stop.z - here.z).length() < 45.0:
			var reached := String(places[plan[0]]["name"])
			plan.remove_at(0)
			hud.call("show_message", "Étape atteinte : %s.  %s" % [reached, "Ta marche est terminée." if plan.is_empty() else "Prochaine : %s." % places[plan[0]]["name"]])
	if not plan.is_empty():
		var to_stop := (places[plan[0]]["pos"] as Vector3) - here
		to_stop.y = 0.0
		var stop_dir := int(round(atan2(to_stop.x, -to_stop.z) / (PI / 4.0)))
		compass += "\n► %s : %d m au %s" % [places[plan[0]]["name"], int(to_stop.length()), names[posmod(stop_dir, 8)]]
	for side in ["est", "ouest"]:
		compass = compass.replace("vers le %s " % side, "vers l'%s " % side)
		compass = compass.replace(" au %s\n" % side, " à l'%s\n" % side)
		if compass.ends_with(" au " + side):
			compass = compass.trim_suffix(" au " + side) + " à l'" + side
	hud.call("set_compass", compass)


# ---------------------------------------------------------------- camp de survie, sauvegarde

func _check_late() -> void:
	# 20 h (demandé par Alex) : dès que le combat est fini, le camp de survie se fait tout seul
	if not started or clock < day_length * AUTO_CAMP:
		late_told = false
		return
	if not late_told:
		late_told = true
		if not bool(player.call("_is_safe")):
			hud.call("show_message", "20 h : termine le combat, le camp se fera tout seul.")
	if etabli.visible or bool(player.get("frozen")) or float(player.get("cast_time")) >= 0.0 or not bool(player.call("_is_safe")):
		return
	open_book()


func base_spot() -> Vector3:
	# Un endroit dégagé près du joueur pour le camp de base ; INF s'il n'y a pas de place
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.4, 1.6, 6.0)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.exclude = [(player as CharacterBody3D).get_rid()]
	var space := get_world_3d().direct_space_state
	for turn in [0.0, 0.7, -0.7, 1.5, -1.5, 2.4, -2.4, PI]:
		var yaw: float = player.rotation.y + float(turn)
		var spot := player.global_position + Vector3(-sin(yaw), 0, -cos(yaw)) * 4.6
		spot.y = 0.0
		var facing := Basis(Vector3.UP, yaw)
		query.transform = Transform3D(facing, spot + Vector3(0, 1.1, 0) + facing * Vector3(0, 0, -1.2))
		if space.intersect_shape(query, 1).is_empty():
			return spot
	return Vector3.INF


func build_base(at: Vector3 = Vector3.INF, told: bool = true) -> void:
	# La magie du camp : le nouveau camp remplace l'ancien
	var spot := base_spot() if at == Vector3.INF else at
	if spot == Vector3.INF:
		return
	if is_instance_valid(base):
		base.queue_free()
	base = CampBase.new()
	base.position = spot
	var away := spot - player.global_position
	base.rotation.y = atan2(-away.x, -away.z)
	add_child(base)
	if told:
		hud.call("show_message", "Camp de base bâti ! À l'intérieur, les ennemis ne te voient pas et tu reprends des forces.\nSi tu tires, tu trahis ta place quelques secondes.")


func _update_base(delta: float) -> void:
	var inside := is_instance_valid(base) and bool(base.call("holds", player.global_position))
	var quiet := float(player.get("since_shot")) > 6.0
	if is_instance_valid(base):
		base.call("set_shield", quiet)
	if (inside and quiet) != sheltered:
		sheltered = inside and quiet
		for e in get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("vehicles"):
			(e as Node).set("blind", sheltered)
	if sheltered:
		if float(player.get("health")) < 100.0:
			player.set("health", minf(100.0, float(player.get("health")) + 6.0 * delta))
			player.call("_refresh_hud")
		if float(player.get("mana")) < 100.0:
			player.set("mana", minf(100.0, float(player.get("mana")) + 6.0 * delta))


func open_book() -> void:
	# La nuit, le livre crée un bouclier qui cache le joueur et son équipe.
	# La partie est sauvegardée, puis on regarde la lune et le résumé de la journée.
	if not started or resting:
		return
	if clock < day_length:
		hud.call("show_message", "Le livre ne s'ouvre qu'à la nuit tombée.")
		return
	resting = true
	map_view.visible = false
	hud.call("set_hint", "")
	player.set("frozen", true)
	for e in get_tree().get_nodes_in_group("enemies"):
		(e as Node).set("blind", true)
	for v in get_tree().get_nodes_in_group("vehicles"):
		(v as Node).set("blind", true)
	hud.call("show_message", "« Lumière des anciens, garde notre camp jusqu'au lever du soleil ! »")
	var cam: Camera3D = player.get("camera")
	var holder: Node3D = player.get("holder")
	holder.visible = false   # l'arme est rangée pendant le repos

	# Le livre de magie en main, l'incantation, puis le bouclier (modèles et voix de l'autre Claude)
	var book := BookModel.instantiate() as Node3D
	cam.add_child(book)
	var book_anim := book.get_node("AnimationPlayer") as AnimationPlayer
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.75, 0.35)
	glow.light_energy = 0.0
	glow.omni_range = 1.2
	glow.position = Vector3(-0.1, -0.12, -0.36)
	book.add_child(glow)
	var dome := DomeModel.instantiate() as Node3D
	add_child(dome)
	# Deux mètres devant : la colonne de lumière monte devant nous
	var ahead := -player.global_transform.basis.z
	dome.global_position = Vector3(player.global_position.x + ahead.x * 2.0, 0.03, player.global_position.z + ahead.z * 2.0)
	dome.scale = Vector3.ONE * 9.0
	var dome_anim := dome.get_node("AnimationPlayer") as AnimationPlayer
	var level_out := create_tween()
	level_out.tween_property(cam, "rotation:x", 0.0, 0.8)
	book_anim.play("sortir_livre")
	await get_tree().create_timer(1.2).timeout
	book_anim.play("incantation")
	book_anim.queue("tenir_livre")
	var voice := AudioStreamPlayer.new()
	voice.stream = SpellVoice
	add_child(voice)
	voice.play()
	voice.finished.connect(voice.queue_free)
	create_tween().tween_property(glow, "light_energy", 1.6, 2.5)
	await get_tree().create_timer(2.9).timeout
	dome_anim.play("ouvrir")
	dome_anim.queue("tenir")
	var shield_sound := AudioStreamPlayer.new()
	shield_sound.stream = Sons.stream("bouclier_ouvre")
	shield_sound.volume_db = -4.0
	dome.add_child(shield_sound)
	shield_sound.play()
	shield_sound.finished.connect(func() -> void:
		shield_sound.stream = Sons.stream("bouclier_bourdonne_boucle")
		shield_sound.volume_db = -20.0
		shield_sound.play(), CONNECT_ONE_SHOT)
	await get_tree().create_timer(2.6).timeout

	# Sauvegarde : la partie reprendra au matin du jour suivant
	xp += 100   # une journée de plus de survie
	travail.call("collect_all")
	taches.call("work_day")
	batir.call("night")
	var report := _day_report()
	save_game(day + 1)

	# On lève les yeux vers la lune
	var to_moon := (MOON_POS - cam.global_position).normalized()
	var yaw_from: float = player.rotation.y
	var yaw_to := atan2(-to_moon.x, -to_moon.z)
	var pitch_from := cam.rotation.x
	var pitch_to := asin(to_moon.y) - 0.46   # la lune reste en haut, le résumé s'écrit dessous
	var look := create_tween()
	look.tween_method(func(k: float) -> void:
		player.rotation.y = lerp_angle(yaw_from, yaw_to, k)
		cam.rotation.x = lerpf(pitch_from, pitch_to, k), 0.0, 1.0, 2.0).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(2.2).timeout
	# Le menu du soir : journal, atelier des armes, chargeurs, puis la carte au laser
	await soir.run(report, summary_time / 4.0 if evening_auto else 0.0)
	sync_people()        # les tâches changées dans le journal
	save_game(day + 1)   # avec les armes modifiées et le plan de marche

	# Le matin se lève : nouvelle journée, plus dure que la précédente
	day += 1
	clock = 0.0
	travail.call("morning")
	patrouilles.call("new_day")
	night_announced = false
	for i in range(alarm_state.size()):
		if alarm_state[i] != 0:
			world.call("set_alarm", i, false)
		alarm_state[i] = 0
	# Au matin, les blindés et les épaves ont disparu
	for v in get_tree().get_nodes_in_group("vehicles"):
		(v as Node).queue_free()
	today_saved = 0
	today_kills = 0
	today_soldiers = 0
	today_villages.clear()
	found_today = {"coffres": [], "soldats": [], "ailleurs": []}
	player.call("rest")
	var back := create_tween()
	back.tween_property(cam, "rotation:x", 0.0, 0.8)
	# Le soleil se lève : le bouclier se referme, le livre est rangé
	dome_anim.play("fermer")
	shield_sound.stream = Sons.stream("bouclier_ferme")
	shield_sound.volume_db = -4.0
	shield_sound.play()
	get_tree().create_timer(2.0).timeout.connect(dome.queue_free)
	book_anim.play("ranger_livre")
	create_tween().tween_property(glow, "light_energy", 0.0, 0.8)
	await get_tree().create_timer(1.0).timeout
	book.queue_free()
	for e in get_tree().get_nodes_in_group("enemies"):
		(e as Node).set("blind", false)
	sheltered = false   # recalculé tout de suite si on est dans le camp de base
	holder.visible = true
	player.set("frozen", false)
	resting = false
	_fill_enemies()
	_refresh_campaign()
	_sound_siren()
	_stop_siren(MORNING_SIREN)
	hud.call("show_message", "La sirène hurle : jour %d. Les infectés sont plus nombreux et plus rapides." % day)


func note_found(where: String, what: String) -> void:
	# Pour la page de droite du journal : ce qu'on a trouvé, et où
	(found_today[where] as Array).append(what)


func _found_name(mod: String, label: String) -> String:
	# Le nom écrit à la main dans le journal
	if mod.begins_with("piece_"):
		var bits := mod.split("_")
		var female := bits[1] in ["culasse", "detente", "crosse"]
		var color: String = ["", "grise" if female else "gris", "bleue" if female else "bleu", "rouge", "en or"][int(bits[2])]
		return "%s %s" % [String(PIECE_LABELS[bits[1]]).to_lower(), color]
	if mod == "mag_court":
		return "chargeur court"
	if LOOT_NAMES.has(mod):
		return String(LOOT_NAMES[mod]).trim_prefix("une ").trim_prefix("un ")
	return label.to_lower()


func _day_report() -> Dictionary:
	# Le rapport de la journée, pour le journal (page de gauche : 18 lignes au maximum)
	var beaten := int(patrouilles.get("beaten"))
	var lines: Array[String] = [
		"Le soir, au camp de survie.",
		"",
		"Infectés éliminés : %d" % (today_kills - today_soldiers),
		"Soldats éliminés : %d%s" % [today_soldiers, ["", "  (1 patrouille)"][beaten] if beaten < 2 else "  (%d patrouilles)" % beaten],
		"Survivants sauvés : %d" % today_saved,
	]
	for title in today_villages:
		lines.append("Village repris : %s" % title)
	lines.append_array(taches.get("lines"))
	lines.append_array(batir.call("report"))
	lines.append_array([
		"Villages libres : %d sur %d" % [freed_count(), village_state.size()],
		"Camps ennemis détruits : %d sur %d" % [cleared_count(), camp_state.size()],
		"Ferraille : %d   ·   Niveau %d" % [ferraille, level()],
		"",
		"Camp 54 : %d à l'abri," % refugees,
		"%d au travail, %d à la garde" % [int(taches.call("working")), guards],
		"Mon équipe : %d" % team,
		"",
		"La nuit, personne ne nous voit.",
		"Pour notre pays, pour nos frères.",
	])
	while lines.size() > 18 and lines.has(""):
		lines.erase("")      # beaucoup à raconter : on serre les lignes
	var tomorrow := ""
	if not plan.is_empty():
		tomorrow = String((world.get("places") as Array)[plan[0]]["name"])
	return {"titre": "Jour %d" % day, "jour": "\n".join(PackedStringArray(lines.slice(0, 18))), "trouve": found_today, "demain": tomorrow}


func open_pause() -> void:
	if resting:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE      # pas de menu pendant la nuit
	elif not pause.visible:
		pause.call("open")


func save_now() -> String:
	# Sauvegarder quand on veut (demandé par Alex). Renvoie la raison si ce n'est pas le moment.
	if not started:
		return "Prends d'abord l'arme dans la cage : la partie n'est pas commencée."
	if resting or in_bed or bool(player.get("dead")) or bool(travail.get("busy")) or bool(batir.get("busy")):
		return "Attends une seconde, puis essaie encore."
	save_game(day, true)
	return ""


func _today_state() -> Dictionary:
	# Ce qui change pendant la journée, gardé seulement par la sauvegarde à tout moment
	return {
		"time": clock / day_length, "yaw": player.rotation.y, "pitch": (player.get("camera") as Camera3D).rotation.x,
		"health": player.get("health"), "mana": player.get("mana"), "stamina": player.get("stamina"),
		"weapon": player.get("current"), "magic": player.get("magic"), "village_left": village_left, "alarms": alarm_state, "calls": calls,
		"saved": today_saved, "kills": today_kills, "soldiers": today_soldiers, "villages": today_villages, "found": found_today,
		"patrols": patrouilles.call("state"),
	}


func _restore_today() -> void:
	# (appelé une fois les armes rendues)
	var now: Dictionary = loaded["now"]
	player.set("health", clampf(float(now["health"]), 25.0, 100.0))   # jamais mourant au réveil
	player.set("mana", float(now["mana"]))
	player.set("stamina", float(now["stamina"]))
	player.set("magic", String(now["magic"]))
	player.call("_select", int(now["weapon"]))
	player.call("_refresh_hud")


func save_game(next_day: int, in_day: bool = false) -> void:
	var data := {
		"day": next_day, "score": score, "saved": saved,
		"refugees": refugees, "builders": builders, "guards": guards, "team": team,
		"xp": xp, "skins": player.get("unlocked_skins"),
		"pos": [player.global_position.x, player.global_position.y, player.global_position.z],
		"base": [base.position.x, base.position.z] if is_instance_valid(base) else [],
		"sites": site_state, "camps": camp_state, "villages": village_state, "ferraille": ferraille, "plan": plan, "discovered": discovered, "taken": taken,
		"weapons": player.call("weapons_state"), "elite_mods": elite_mods,
		"gens": taches.call("state"),
		"travail": travail.call("state"), "batir": batir.call("state"),
		"piece_stock": player.get("piece_stock"), "mag_stock": player.get("mag_stock"), "acc_stock": player.get("acc_stock"), "armor": player.get("armor"), "plates": player.get("plates"),
	}
	if in_day:
		data["now"] = _today_state()
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()


func _apply_loaded_world() -> void:
	# Partie reprise : survivants déjà trouvés, camps déjà détruits, lieux déjà découverts
	if loaded.is_empty():
		return
	var sites: Array = loaded.get("sites", [])
	for i in range(mini(sites.size(), site_state.size())):
		site_state[i] = 2 if int(sites[i]) == 2 else 0
	var camps: Array = loaded.get("camps", [])
	for i in range(mini(camps.size(), camp_state.size())):
		if int(camps[i]) == 2:
			camp_state[i] = 2
			world.call("camp_cleared", i)
	var freed: Array = loaded.get("villages", [])
	for i in range(mini(freed.size(), village_state.size())):
		if int(freed[i]) == 2:
			village_state[i] = 2
			world.call("village_freed", i)
	if loaded.has("now"):
		for i in range(mini((loaded["now"]["village_left"] as Array).size(), village_left.size())):
			village_left[i] = int(loaded["now"]["village_left"][i])
		for i in range(mini((loaded["now"]["alarms"] as Array).size(), alarm_state.size())):
			alarm_state[i] = int(loaded["now"]["alarms"][i]) if int(loaded["now"]["alarms"][i]) >= 2 else 0
	won = freed_count() == village_state.size()   # déjà gagné : on ne le redit pas à chaque reprise
	discovered.clear()
	for n in (loaded.get("discovered", [0]) as Array):
		discovered.append(int(n))
	for n in (loaded.get("plan", []) as Array):
		if int(n) >= 0 and int(n) < (world.get("places") as Array).size():
			plan.append(int(n))
	for n in (loaded.get("taken", []) as Array):
		taken.append(int(n))


func _remove_taken() -> void:
	# Les objets déjà ramassés ne reviennent pas ; les coffres déjà fouillés restent ouverts
	for i in range(pickups.size() - 1, -1, -1):
		if taken.has(int(pickups[i]["id"])):
			if pickups[i]["node"] != null:
				(pickups[i]["node"] as Node3D).queue_free()
			if int(pickups[i]["chest"]) >= 0:
				world.call("open_chest", int(pickups[i]["chest"]), null, true)
			if pickups[i].has("crate"):
				world.call("open_crate", int(pickups[i]["crate"]), null, true)
			pickups.remove_at(i)


func _resume() -> void:
	var states: Array = loaded.get("weapons", [])
	var first := 0
	for index in range(states.size()):
		if bool((states[index] as Dictionary).get("owned", false)):
			first = index
			break
	player.call("give_weapon", first)
	hud.call("show_message", "Partie reprise : jour %d, %s.  (N dans les 10 secondes : nouvelle partie)" % [day, game_time()])


func _load_game() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	loaded = parsed
	day = int(loaded.get("day", 1))
	score = int(loaded.get("score", 0))
	saved = int(loaded.get("saved", 0))
	taches.call("restore", loaded)
	_count_people()
	xp = int(loaded.get("xp", 0))
	ferraille = int(loaded.get("ferraille", 0))
	if loaded.has("now"):
		var now: Dictionary = loaded["now"]
		clock = float(now["time"]) * day_length
		night_announced = clock >= day_length
		calls = int(now["calls"])
		today_saved = int(now["saved"])
		today_kills = int(now["kills"])
		today_soldiers = int(now["soldiers"])
		for title in now["villages"]:
			today_villages.append(String(title))
		for where in now["found"]:
			found_today[String(where)] = now["found"][where]


func _restore_after_start() -> void:
	# Partie reprise : on retrouve ses armes, leurs pièces et son équipe
	if loaded.is_empty():
		return
	var skins: Array = []
	for n in (loaded.get("skins", [0, 1]) as Array):
		skins.append(int(n))
	player.set("unlocked_skins", skins)
	# Pièces à niveaux et chargeurs déjà trouvés
	var stock: Dictionary = player.get("piece_stock")
	var saved_stock: Dictionary = loaded.get("piece_stock", {})
	for piece in saved_stock:
		var levels: Array = []
		for n in (saved_stock[piece] as Array):
			levels.append(int(n))
		stock[String(piece)] = levels
	var where: Array = loaded.get("base", [])
	if where.size() == 2:
		build_base(Vector3(float(where[0]), 0, float(where[1])), false)
	player.set("armor", clampf(float(loaded.get("armor", 0.0)), 0.0, 150.0))
	player.set("plates", clampi(int(loaded.get("plates", 0)), 0, 5))
	for kind in (loaded.get("acc_stock", {}) as Dictionary):
		(player.get("acc_stock") as Dictionary)[String(kind)] = int(loaded["acc_stock"][kind])
	if loaded.has("mag_stock"):
		player.set("mag_stock", loaded["mag_stock"])
	var states: Array = loaded.get("weapons", [])
	for index in range(states.size()):
		var state: Dictionary = states[index]
		if not bool(state.get("owned", false)):
			continue
		player.call("restore_weapon", index, state)
		for kind in (loaded.get("elite_mods", {}) as Dictionary).get(str(index), []):
			_apply_elite(index, String(kind))
		_remove_weapon_pickups(index)
	if loaded.has("now"):
		_restore_today()
	else:
		player.call("fill_magazines")   # reprise un matin : chargeurs pleins
	sync_people()
