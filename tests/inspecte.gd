extends SceneTree
# Affiche l'arbre des noeuds et les animations des modèles 3D importés.

func _dump(n: Node, depth: int) -> void:
	var extra := ""
	if n is Node3D:
		var p := (n as Node3D).position
		var sc := (n as Node3D).scale
		extra = "  pos(%.3f, %.3f, %.3f)" % [p.x, p.y, p.z]
		if absf(sc.x - 1.0) > 0.01:
			extra += "  échelle %.3f" % sc.x
		if not (n as Node3D).visible:
			extra += "  caché"
	if n is MeshInstance3D:
		var bb := (n as MeshInstance3D).get_aabb()
		extra += "  taille(%.3f, %.3f, %.3f)" % [bb.size.x, bb.size.y, bb.size.z]
	if n is AnimationPlayer:
		for a in (n as AnimationPlayer).get_animation_list():
			extra += "\n" + "  ".repeat(depth + 2) + "anim %s : %.2f s" % [a, (n as AnimationPlayer).get_animation(a).length]
	if n is Skeleton3D:
		extra += "  %d os" % (n as Skeleton3D).get_bone_count()
	if depth <= 3 or not (n is MeshInstance3D):
		print("  ".repeat(depth), n.name, " [", n.get_class(), "]", extra)
	for c in n.get_children():
		_dump(c, depth + 1)


func _initialize() -> void:
	for f in ["arme_1940_mitraillette_metal_fps", "accessoires_armes", "ameliorations_elite"]:
		print("===== ", f)
		var scene := load("res://assets/armes/%s.glb" % f) as PackedScene
		if scene == null:
			print("IMPOSSIBLE À CHARGER")
			continue
		var inst := scene.instantiate()
		_dump(inst, 0)
		inst.free()
	quit()
