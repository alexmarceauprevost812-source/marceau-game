extends SkeletonModifier3D
# Quand le soldat vise, son corps se met de profil pour que le canon pointe vers sa cible.
# Ce réglage garde sa tête tournée vers la cible.

var turn: float = 0.0    # angle dont le corps est tourné (radians)
var head: int = -1
var neck: int = -1


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or absf(turn) < 0.01:
		return
	if head < 0:
		head = sk.find_bone("tete")
		neck = sk.find_bone("cou")
	# La moitié de l'angle dans le cou, l'autre dans la tête
	for bone in [neck, head]:
		var pose := sk.get_bone_global_pose(bone)
		pose.basis = Basis(Vector3.UP, turn * 0.5) * pose.basis
		sk.set_bone_global_pose(bone, pose)
