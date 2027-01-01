extends Node3D
## Avaturn skeletli personaj: yerimə və motosiklet pozası kodla verilir.
var skeleton: Skeleton3D
var hip_height := 0.95

func _ready() -> void:
	var model: Node3D = load("res://assets/models/player.glb").instantiate()
	model.rotation.y = PI
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	var hips := skeleton.find_bone("Hips")
	if hips >= 0:
		hip_height = skeleton.get_bone_global_rest(hips).origin.y
	walk(0.0, 0.0)

# delta və parent_delta: sümüyün və valideyninin istirahət pozasından dönməsi (model fəzasında).
func _turn(bone: String, delta: Quaternion, parent_delta := Quaternion.IDENTITY) -> void:
	var i := skeleton.find_bone(bone)
	if i < 0:
		return
	var own := skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
	var parent := skeleton.get_bone_global_rest(skeleton.get_bone_parent(i)).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(i, (parent_delta * parent).inverse() * (delta * own))

func _side(bone: String) -> float:
	var i := skeleton.find_bone(bone)
	return signf(skeleton.get_bone_global_rest(i).origin.x) if i >= 0 else 1.0

func _arm(prefix: String, upper: Vector3, lower: Vector3, torso: Quaternion) -> void:
	var s := _side(prefix + "Arm")
	var from := Vector3(s, 0, 0)
	var a := Quaternion(from, Vector3(s * upper.x, upper.y, upper.z).normalized())
	var b := Quaternion(from, Vector3(s * lower.x, lower.y, lower.z).normalized())
	_turn(prefix + "Arm", a, torso)
	_turn(prefix + "ForeArm", b, a)

func _leg(prefix: String, thigh: float, shin: float) -> void:
	var a := Quaternion(Vector3.RIGHT, thigh)
	var b := Quaternion(Vector3.RIGHT, shin)
	_turn(prefix + "UpLeg", a)
	_turn(prefix + "Leg", b, a)
	_turn(prefix + "Foot", Quaternion.IDENTITY, b)

func walk(phase: float, amount: float) -> void:
	position = Vector3.ZERO
	var swing := sin(phase) * 0.55 * amount
	_turn("Spine", Quaternion.IDENTITY)
	_turn("Head", Quaternion.IDENTITY)
	_leg("Left", swing, swing + maxf(0.0, cos(phase)) * 0.6 * amount)
	_leg("Right", -swing, -swing + maxf(0.0, -cos(phase)) * 0.6 * amount)
	_arm("Left", Vector3(0.18, -1.0, swing * 0.7), Vector3(0.12, -1.0, swing + 0.15), Quaternion.IDENTITY)
	_arm("Right", Vector3(0.18, -1.0, -swing * 0.7), Vector3(0.12, -1.0, -swing + 0.15), Quaternion.IDENTITY)

func ride() -> void:
	position = Vector3(0, 0.92 - hip_height, 0.22)
	var torso := Quaternion(Vector3.RIGHT, 0.6)
	_turn("Spine", torso)
	_turn("Head", Quaternion.IDENTITY, torso)
	for prefix: String in ["Left", "Right"]:
		_leg(prefix, -1.35, 0.25)
		_arm(prefix, Vector3(0.15, -0.6, 0.75), Vector3(-0.05, -0.2, 1.0), torso)
