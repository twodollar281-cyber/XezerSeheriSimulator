extends CharacterBody3D
## Detailed procedural civilian character. Articulated limbs, layered clothing,
## facial features, hair variants and lightweight walk cycle for mobile devices.

@export var walk_speed := 1.1
@export var outfit_color := Color(0.16, 0.28, 0.48)
@export var skin_color := Color(0.72, 0.48, 0.34)
@export var hair_color := Color(0.08, 0.06, 0.05)
@export var style_seed := 0

var _phase := 0.0
var _wander_timer := 0.0
var _direction := Vector3.ZERO
var _rig: Node3D
var _head: Node3D
var _upper_arms: Array[Node3D] = []
var _lower_arms: Array[Node3D] = []
var _upper_legs: Array[Node3D] = []
var _lower_legs: Array[Node3D] = []
var _body_bob: Node3D

func _ready() -> void:
	_build_human()
	_pick_direction()

func _physics_process(delta: float) -> void:
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_pick_direction()
	var walking := _direction.length_squared() > 0.01
	velocity.x = _direction.x * walk_speed
	velocity.z = _direction.z * walk_speed
	velocity.y = 0.0
	if walking:
		rotation.y = lerp_angle(rotation.y, atan2(-_direction.x, -_direction.z), delta * 4.5)
	move_and_slide()
	_animate(delta, walking)

func _pick_direction() -> void:
	_wander_timer = randf_range(2.2, 5.5)
	if randf() < 0.25:
		_direction = Vector3.ZERO
	else:
		var a := randf_range(0.0, TAU)
		_direction = Vector3(cos(a), 0.0, sin(a))

func _animate(delta: float, walking: bool) -> void:
	_phase += delta * (7.2 if walking else 1.4)
	var swing := sin(_phase) * (0.48 if walking else 0.018)
	for i in range(2):
		_upper_arms[i].rotation.x = swing if i == 0 else -swing
		_lower_arms[i].rotation.x = -0.12 + absf(swing) * 0.28
		_upper_legs[i].rotation.x = -swing if i == 0 else swing
		_lower_legs[i].rotation.x = maxf(0.0, sin(_phase + (0.0 if i == 0 else PI))) * 0.55
	_body_bob.position.y = 0.025 * absf(sin(_phase * 2.0)) if walking else 0.0

func _build_human() -> void:
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.29
	capsule.height = 1.82
	collider.shape = capsule
	collider.position.y = 0.91
	add_child(collider)

	_rig = Node3D.new()
	_rig.name = "CharacterRig"
	add_child(_rig)
	_body_bob = Node3D.new()
	_body_bob.name = "BodyMotion"
	_rig.add_child(_body_bob)

	# Torso, waist and layered shirt
	_sphere(_body_bob, "Chest", Vector3(0,1.23,0), Vector3(0.31,0.39,0.19), outfit_color)
	_sphere(_body_bob, "Shoulders", Vector3(0,1.43,0), Vector3(0.39,0.17,0.19), outfit_color)
	_sphere(_body_bob, "Waist", Vector3(0,0.91,0), Vector3(0.255,0.19,0.16), Color(0.12,0.14,0.18))
	_sphere(_body_bob, "Belt", Vector3(0,0.91,-0.005), Vector3(0.26,0.045,0.17), Color(0.07,0.06,0.05))
	_sphere(_body_bob, "BeltBuckle", Vector3(0,0.91,-0.178), Vector3(0.045,0.04,0.012), Color(0.72,0.58,0.25))
	_sphere(_body_bob, "Collar", Vector3(0,1.52,-0.015), Vector3(0.14,0.075,0.13), outfit_color.darkened(0.12))

	# Neck and expressive head assembly
	_head = Node3D.new()
	_head.position = Vector3(0,1.55,0)
	_body_bob.add_child(_head)
	_sphere(_head, "Neck", Vector3(0,0.12,0), Vector3(0.105,0.17,0.105), skin_color)
	_sphere(_head, "Face", Vector3(0,0.39,-0.005), Vector3(0.205,0.275,0.19), skin_color)
	_sphere(_head, "Jaw", Vector3(0,0.255,-0.015), Vector3(0.17,0.14,0.17), skin_color)
	_sphere(_head, "EarLeft", Vector3(-0.205,0.39,0), Vector3(0.052,0.085,0.055), skin_color)
	_sphere(_head, "EarRight", Vector3(0.205,0.39,0), Vector3(0.052,0.085,0.055), skin_color)
	_sphere(_head, "HairCap", Vector3(0,0.585,0.012), Vector3(0.213,0.125,0.195), hair_color)
	_sphere(_head, "HairBack", Vector3(0,0.45,0.105), Vector3(0.19,0.19,0.12), hair_color)
	_sphere(_head, "BrowLeft", Vector3(-0.075,0.455,-0.177), Vector3(0.065,0.018,0.014), hair_color)
	_sphere(_head, "BrowRight", Vector3(0.075,0.455,-0.177), Vector3(0.065,0.018,0.014), hair_color)
	_sphere(_head, "EyeLeft", Vector3(-0.073,0.405,-0.184), Vector3(0.026,0.032,0.018), Color(0.94,0.91,0.82))
	_sphere(_head, "EyeRight", Vector3(0.073,0.405,-0.184), Vector3(0.026,0.032,0.018), Color(0.94,0.91,0.82))
	_sphere(_head, "PupilLeft", Vector3(-0.073,0.405,-0.201), Vector3(0.012,0.017,0.009), Color(0.035,0.025,0.018))
	_sphere(_head, "PupilRight", Vector3(0.073,0.405,-0.201), Vector3(0.012,0.017,0.009), Color(0.035,0.025,0.018))
	_sphere(_head, "Nose", Vector3(0,0.345,-0.205), Vector3(0.042,0.065,0.04), skin_color.lightened(0.04))
	_sphere(_head, "Mouth", Vector3(0,0.265,-0.177), Vector3(0.052,0.012,0.009), Color(0.25,0.075,0.065))

	# Articulated arms with elbows, forearms and hands
	for side in [-1,1]:
		var arm := Node3D.new()
		arm.position = Vector3(side*0.34,1.43,0)
		_body_bob.add_child(arm)
		_upper_arms.append(arm)
		_sphere(arm,"UpperSleeve",Vector3(0,-0.17,0),Vector3(0.115,0.22,0.115),outfit_color)
		var elbow := Node3D.new()
		elbow.position = Vector3(0,-0.36,0)
		arm.add_child(elbow)
		_lower_arms.append(elbow)
		_sphere(elbow,"Forearm",Vector3(0,-0.145,0),Vector3(0.085,0.19,0.085),outfit_color.lightened(0.05))
		_sphere(elbow,"Hand",Vector3(0,-0.32,-0.005),Vector3(0.075,0.09,0.065),skin_color)

	# Separate trouser legs, knees, shins and shoes
	for side in [-1,1]:
		var leg := Node3D.new()
		leg.position = Vector3(side*0.135,0.83,0)
		_body_bob.add_child(leg)
		_upper_legs.append(leg)
		_sphere(leg,"Thigh",Vector3(0,-0.18,0),Vector3(0.135,0.25,0.145),Color(0.12,0.15,0.2))
		var knee := Node3D.new()
		knee.position = Vector3(0,-0.39,0)
		leg.add_child(knee)
		_lower_legs.append(knee)
		_sphere(knee,"Shin",Vector3(0,-0.17,0),Vector3(0.105,0.23,0.115),Color(0.105,0.13,0.18))
		_sphere(knee,"Shoe",Vector3(0,-0.37,-0.065),Vector3(0.12,0.085,0.22),Color(0.035,0.035,0.04))
		_sphere(knee,"Sole",Vector3(0,-0.425,-0.07),Vector3(0.12,0.025,0.22),Color(0.012,0.012,0.014))

	_add_outfit_detail()

func _add_outfit_detail() -> void:
	# Small details make clothing read as garments rather than one coloured blob.
	for side in [-1,1]:
		_sphere(_body_bob,"ShirtSeam",Vector3(side*0.19,1.23,-0.16),Vector3(0.012,0.22,0.012),outfit_color.darkened(0.2))
	_sphere(_body_bob,"ShirtButton1",Vector3(0,1.37,-0.188),Vector3(0.012,0.012,0.008),Color(0.82,0.78,0.65))
	_sphere(_body_bob,"ShirtButton2",Vector3(0,1.27,-0.188),Vector3(0.012,0.012,0.008),Color(0.82,0.78,0.65))
	_sphere(_body_bob,"ShirtButton3",Vector3(0,1.17,-0.188),Vector3(0.012,0.012,0.008),Color(0.82,0.78,0.65))

func _sphere(parent: Node3D, label: String, at: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 12
	mesh.rings = 8
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.position = at
	node.scale = dimensions
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	node.material_override = mat
	parent.add_child(node)
	return node
