extends CharacterBody3D
## Procedural human NPC. Separate pivots allow simple locomotion animation.

@export var walk_speed: float = 1.15
@export var outfit_color: Color = Color(0.18, 0.28, 0.48)
@export var skin_color: Color = Color(0.72, 0.48, 0.34)
@export var hair_color: Color = Color(0.09, 0.07, 0.06)
@export var style_seed: int = 0

var _phase := 0.0
var _wander_timer := 0.0
var _direction := Vector3.ZERO
var _walking := false
var _left_arm: Node3D
var _right_arm: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _body: Node3D

func _ready() -> void:
	_build_human()
	_pick_direction()

func _physics_process(delta: float) -> void:
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_pick_direction()
	_walking = _direction.length() > 0.1
	if _walking:
		velocity.x = _direction.x * walk_speed
		velocity.z = _direction.z * walk_speed
		rotation.y = lerp_angle(rotation.y, atan2(-_direction.x, -_direction.z), delta * 4.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, delta * 3.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 3.0)
	velocity.y = 0.0
	move_and_slide()
	_animate(delta)

func _pick_direction() -> void:
	_wander_timer = randf_range(2.0, 5.0)
	if randf() < 0.28:
		_direction = Vector3.ZERO
	else:
		var angle := randf_range(0.0, TAU)
		_direction = Vector3(cos(angle), 0.0, sin(angle)).normalized()

func _animate(delta: float) -> void:
	_phase += delta * (7.0 if _walking else 2.0)
	var swing := sin(_phase) * (0.48 if _walking else 0.035)
	_left_arm.rotation.x = swing
	_right_arm.rotation.x = -swing
	_left_leg.rotation.x = -swing
	_right_leg.rotation.x = swing
	_body.position.y = 0.025 * absf(sin(_phase * 2.0)) if _walking else 0.0

func _build_human() -> void:
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.28
	capsule.height = 1.78
	collider.shape = capsule
	collider.position.y = 0.91
	add_child(collider)

	_body = Node3D.new()
	_body.name = "HumanRig"
	add_child(_body)

	_add_capsule(_body, "Torso", Vector3(0, 1.13, 0), Vector3(0.43, 0.68, 0.25), outfit_color)
	_add_capsule(_body, "Neck", Vector3(0, 1.62, 0), Vector3(0.13, 0.19, 0.13), skin_color)
	_add_sphere(_body, "Head", Vector3(0, 1.83, 0), Vector3(0.255, 0.31, 0.235), skin_color)
	_add_sphere(_body, "Hair", Vector3(0, 2.015, 0.025), Vector3(0.26, 0.17, 0.24), hair_color)
	_add_sphere(_body, "Ear_L", Vector3(-0.255, 1.83, 0), Vector3(0.055, 0.085, 0.055), skin_color)
	_add_sphere(_body, "Ear_R", Vector3(0.255, 1.83, 0), Vector3(0.055, 0.085, 0.055), skin_color)
	_add_sphere(_body, "Eye_L", Vector3(-0.085, 1.86, -0.211), Vector3(0.027, 0.032, 0.018), Color(0.035,0.025,0.02))
	_add_sphere(_body, "Eye_R", Vector3(0.085, 1.86, -0.211), Vector3(0.027, 0.032, 0.018), Color(0.035,0.025,0.02))
	_add_sphere(_body, "Nose", Vector3(0, 1.79, -0.235), Vector3(0.045,0.065,0.045), skin_color)
	_add_sphere(_body, "Mouth", Vector3(0, 1.715, -0.222), Vector3(0.055,0.014,0.012), Color(0.22,0.07,0.06))

	_left_arm = _make_limb("LeftArm", Vector3(-0.29, 1.43, 0), outfit_color, 0.105, 0.64)
	_right_arm = _make_limb("RightArm", Vector3(0.29, 1.43, 0), outfit_color, 0.105, 0.64)
	_left_leg = _make_limb("LeftLeg", Vector3(-0.13, 0.78, 0), Color(0.12,0.15,0.2), 0.125, 0.72)
	_right_leg = _make_limb("RightLeg", Vector3(0.13, 0.78, 0), Color(0.12,0.15,0.2), 0.125, 0.72)
	_add_sphere(_body, "Shoe_L", Vector3(-0.13, 0.09, -0.055), Vector3(0.14,0.09,0.23), Color(0.035,0.035,0.04))
	_add_sphere(_body, "Shoe_R", Vector3(0.13, 0.09, -0.055), Vector3(0.14,0.09,0.23), Color(0.035,0.035,0.04))

func _make_limb(label: String, at: Vector3, color: Color, radius: float, length: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = label
	pivot.position = at
	_body.add_child(pivot)
	_add_capsule(pivot, label + "Mesh", Vector3(0,-length*0.48,0), Vector3(radius,length*0.5,radius), color)
	var hand := _add_sphere(pivot, label + "Hand", Vector3(0,-length,0), Vector3(0.085,0.095,0.08), skin_color)
	return pivot

func _add_capsule(parent: Node3D, label: String, at: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = dimensions.x
	mesh.height = dimensions.y * 2.0
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.position = at
	node.material_override = _material(color)
	parent.add_child(node)
	return node

func _add_sphere(parent: Node3D, label: String, at: Vector3, dimensions: Vector3, color: Color) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.position = at
	node.scale = dimensions
	node.material_override = _material(color)
	parent.add_child(node)
	return node

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.88
	return mat
