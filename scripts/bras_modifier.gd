extends SkeletonModifier3D
# Ajuste l'avant-bras gauche en vue du joueur : le coude reste accroché sous l'écran et la
# manche est plus mince. La main ne change pas : elle suit toujours les animations de l'arme.

var camera: Node3D
var elbow: Vector3 = Vector3(0.02, -0.62, -0.3)   # place du coude, vue de la caméra
var thickness: float = 0.68
var follow: float = 0.0        # 0 = coude fixe sous l'écran, 1 = l'avant-bras garde la direction du poignet animé

# --- Main sur le chargeur (hors recharge)
var gun: Node3D
var anim: AnimationPlayer
var magazine: MeshInstance3D
var barrel_grip: Vector3 = Vector3(0, 0, -0.345)   # où l'animation d'origine tient l'arme
var grip_yaw: float = PI * 0.5                     # la main tourne pour serrer le chargeur, qui est en travers
var grip_pitch: float = 0.95                       # poignet tourné vers le bas, dans le sens de la manche
var grip_shift: Vector3 = Vector3(0, -0.004, -0.004)
var open_fingers: float = 0.24                     # doigts ouverts : le chargeur est plus large que le canon
var open_drum: float = 0.42                        # encore plus ouverts pour le tambour
var hold: float = 1.0                              # 1 = main sur le chargeur, 0 = main menée par l'animation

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


func _grip_offset() -> Transform3D:
	# Déplacement (dans le repère de l'arme) qui amène la main du canon jusqu'au chargeur
	var box := magazine.get_aabb()
	var at := magazine.position + box.get_center() + grip_shift
	if box.size.y > 0.06:
		# Tambour : la main le porte par en dessous
		at += Vector3(0, -0.04, 0.004)
	return Transform3D(Basis(Vector3.RIGHT, grip_pitch * hold) * Basis(Vector3.UP, grip_yaw * hold), barrel_grip.lerp(at, hold)) * Transform3D(Basis.IDENTITY, -barrel_grip)


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or camera == null or arm_bone < 0 or hand_bone < 0:
		return
	var arm := sk.get_bone_pose(arm_bone)
	var hand := arm * sk.get_bone_pose(hand_bone)
	if gun != null and magazine != null:
		# Pendant une recharge, c'est l'animation qui mène la main
		var reloading := anim != null and anim.is_playing() and anim.current_animation.begins_with("recharge")
		hold = move_toward(hold, 0.0 if reloading else 1.0, delta * 5.0)
		var to_gun := gun.global_transform.affine_inverse() * sk.global_transform
		var offset := to_gun.affine_inverse() * _grip_offset() * to_gun
		arm = offset * arm
		hand = offset * hand
	var target := sk.global_transform.affine_inverse() * (camera.global_transform * elbow)
	var before := hand.origin - arm.origin
	if follow > 0.0 and before.length() > 0.01:
		# Sinon, quand le poignet tourne beaucoup, on voit l'intérieur creux du gant
		target = target.lerp(hand.origin - before.normalized() * 0.6, follow)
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
	if magazine != null and hold > 0.0:
		var amount := (open_drum if magazine.get_aabb().size.y > 0.06 else open_fingers) * hold
		for bone in range(sk.get_bone_count()):
			if bone == arm_bone or bone == hand_bone:
				continue
			var straight := sk.get_bone_rest(bone).basis.get_rotation_quaternion()
			sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp(straight, amount))


func _scaled(v: Vector3, axis: Vector3, stretch: float) -> Vector3:
	var along := axis * v.dot(axis)
	return along * stretch + (v - along) * thickness
