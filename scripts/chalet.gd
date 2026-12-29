extends Node3D
# Le chalet caché des montagnes (modèle de l'autre Claude, assets/batiments/) :
# une porte qui s'ouvre, et une bibliothèque qui cache la pièce des outils spéciaux.
# Ce que feront les outils reste à décider par Alex : pour l'instant ils sont exposés.

const Model := preload("res://assets/batiments/chalet_montagne.glb")
const PLAN := "res://assets/batiments/chalet_montagne.json"
const LIGHTS := {
	"lumiere_feu": [Color(1.0, 0.55, 0.25), 2.2, 7.0],
	"lumiere_salon": [Color(1.0, 0.85, 0.65), 1.6, 8.0],
	"lumiere_cachette": [Color(1.0, 0.8, 0.55), 1.6, 6.0],
}

var door_anim: AnimationPlayer      # la porte
var shelf_anim: AnimationPlayer     # la bibliothèque secrète (à part, pour bouger en même temps)
var door_open: bool = false
var shelf_open: bool = false
var blocks: Dictionary = {}         # "porte" et "bibliotheque_secrete" : collisions qu'on enlève
var marks: Dictionary = {}


func _ready() -> void:
	var model := Model.instantiate()
	add_child(model)
	# Le rond de neige jure avec le gazon vert autour ; on garde celle du toit
	var snow := model.find_child("neige_sol", true, false) as Node3D
	if snow != null:
		snow.visible = false
	door_anim = model.get_node("AnimationPlayer") as AnimationPlayer
	shelf_anim = door_anim.duplicate() as AnimationPlayer
	model.add_child(shelf_anim)
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	marks = plan["reperes"]
	var walls := StaticBody3D.new()
	add_child(walls)
	for c in plan["collisions"]:
		var shape := BoxShape3D.new()
		shape.size = _vec(c["taille"])
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = _vec(c["centre"])
		walls.add_child(cs)
		if bool(c["mobile"]):
			blocks[String(c["nom"])] = cs
	for key in LIGHTS:
		var light := OmniLight3D.new()
		light.position = _vec(marks[key])
		light.light_color = LIGHTS[key][0]
		light.light_energy = LIGHTS[key][1]
		light.omni_range = LIGHTS[key][2]
		light.distance_fade_enabled = true
		light.distance_fade_begin = 60.0
		add_child(light)


static func _vec(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func what_near(pos: Vector3) -> String:
	# Ce que le joueur peut ouvrir d'où il est : "porte", "cachette" ou rien
	var here := to_local(pos)
	here.y = 0.0
	if here.distance_to(_vec(marks["devant_bibliotheque_secrete"])) < 1.1 and not shelf_open:
		return "cachette"
	if here.distance_to(Vector3(0, 0, -0.15)) < 1.9:
		return "porte"
	return ""


func use(what: String) -> void:
	if what == "cachette":
		shelf_open = true
		shelf_anim.play("ouvrir_cachette")
		(blocks["bibliotheque_secrete"] as CollisionShape3D).set_deferred("disabled", true)
	elif what == "porte":
		door_open = not door_open
		if door_open:
			door_anim.play("ouvrir_porte")
		else:
			door_anim.play_backwards("ouvrir_porte")
		(blocks["porte"] as CollisionShape3D).set_deferred("disabled", door_open)
