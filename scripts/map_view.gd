extends "res://scripts/carte_papier.gd"
# La carte du pays (touche M) : le même parchemin que le soir, avec la position du joueur.
# Les lieux pas encore découverts restent cachés (sauf les villages, marqués « ? »).


func _ready() -> void:
	super()
	live = true
	bar.visible = false
