extends SkeletonModifier3D
# Ajuste l'avant-bras gauche en vue du joueur : le coude reste accroché sous l'écran et la
# manche est plus mince. La main ne change pas : elle suit toujours les animations de l'arme.

var camera: Node3D
var elbow: Vector3 = Vector3(-0.1, -0.62, -0.3)   # place du coude, vue de la caméra
var thickness: float = 0.68

var arm_bone: int = -1
var hand_bone: int = -1


func setup(cam: Node3D) -> void:
	camera = cam
	var sk := get_parent() as Skeleton3D   # get_skeleton() est vide tant que l'arme n'est pas dans la scène
	if sk == null:
		return
	arm_bone = sk.find_bone("avant_bras")
	hand_bone = sk.find_bone("main")
	if arm_bone >= 0 and hand_bone >= 0:
		# La main est détachée de l'avant-bras, pour ne pas être amincie avec lui
		sk.set_bone_parent(hand_bone, -1)


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or camera == null or arm_bone < 0 or hand_bone < 0:
		return
	var arm := sk.get_bone_pose(arm_bone)
	var hand := arm * sk.get_bone_pose(hand_bone)
	var target := sk.global_transform.affine_inverse() * (camera.global_transform * elbow)
	var before := hand.origin - arm.origin
	var after := hand.origin - target
	if before.length() < 0.01 or after.length() < 0.01:
		return
	# Axe de l'os = du coude au poignet : on l'étire jusqu'au coude et on amincit le reste
	var axis := before.normalized()
	var stretch := after.length() / before.length()
	var squash := Basis(
		_scaled(Vector3.RIGHT, axis, stretch),
		_scaled(Vector3.UP, axis, stretch),
		_scaled(Vector3.BACK, axis, stretch))
	var turn := Basis(Quaternion(axis, after.normalized()))
	sk.set_bone_pose(arm_bone, Transform3D(turn * squash * arm.basis, target))
	sk.set_bone_pose(hand_bone, hand)


func _scaled(v: Vector3, axis: Vector3, stretch: float) -> Vector3:
	var along := axis * v.dot(axis)
	return along * stretch + (v - along) * thickness
