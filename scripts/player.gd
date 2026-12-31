extends CharacterBody3D

@export var walk_speed := 5.0
@export var sprint_speed := 8.0
@export var gravity := 22.0
var move_input := Vector2.ZERO
var camera_yaw := 0.0
var camera_pitch := -0.22
var driving := false
var current_car: Node3D
var car_speed := 0.0
var camera: Camera3D
var pivot: Node3D
var first_person := false

func _ready() -> void:
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	collider.shape = capsule
	collider.position.y = 0.9
	add_child(collider)
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.42
	mesh.height = 1.8
	body.mesh = mesh
	body.position.y = 0.9
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.34, 0.62)
	body.material_override = mat
	add_child(body)
	pivot = Node3D.new()
	pivot.position.y = 1.55
	add_child(pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 2.4, 6.5)
	camera.current = true
	pivot.add_child(camera)

func _physics_process(delta: float) -> void:
	if driving:
		_update_car(delta)
		return
	var input_dir := move_input
	if input_dir.length() < 0.05:
		input_dir = _read_keyboard_movement()
	var basis_dir := Vector3(input_dir.x, 0, input_dir.y).rotated(Vector3.UP, camera_yaw)
	var speed := sprint_speed if Input.is_key_pressed(KEY_SHIFT) else walk_speed
	velocity.x = basis_dir.x * speed
	velocity.z = basis_dir.z * speed
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0
	if basis_dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-basis_dir.x, -basis_dir.z), delta * 9.0)
	move_and_slide()
	_update_camera(delta)

func _update_car(delta: float) -> void:
	if current_car == null:
		driving = false
		return
	var throttle := move_input.y
	if Input.is_key_pressed(KEY_W): throttle = -1.0
	if Input.is_key_pressed(KEY_S): throttle = 1.0
	var steer := move_input.x
	if Input.is_key_pressed(KEY_A): steer = -1.0
	if Input.is_key_pressed(KEY_D): steer = 1.0
	car_speed = move_toward(car_speed, -throttle * 22.0, delta * 13.0)
	if abs(car_speed) > 0.5:
		current_car.rotate_y(-steer * delta * sign(car_speed) * min(abs(car_speed) / 8.0, 1.5))
	current_car.translate(Vector3(0, 0, -car_speed * delta))
	current_car.position.y = 0.45
	global_position = current_car.global_position
	_update_camera(delta)

func _update_camera(delta: float) -> void:
	pivot.rotation.y = camera_yaw
	pivot.rotation.x = camera_pitch
	if driving and first_person:
		camera.position = Vector3(0, 1.15, -0.25)
		camera.rotation = Vector3.ZERO
	else:
		camera.position = camera.position.lerp(Vector3(0, 2.4, 7.0 if not driving else 10.0), delta * 5.0)
		camera.look_at(global_position + Vector3.UP * 1.1, Vector3.UP)

func _read_keyboard_movement() -> Vector2:
	var horizontal := float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	var vertical := float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	return Vector2(horizontal, vertical).limit_length(1.0)

func set_move_input(value: Vector2) -> void:
	move_input = value

func toggle_camera() -> void:
	first_person = not first_person
