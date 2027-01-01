extends CharacterBody3D
const Avatar = preload("res://scripts/avatar.gd")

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
var blockers: Array[Rect2] = []
var figure: Node3D
var step := 0.0

func _ready() -> void:
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	collider.shape = capsule
	collider.position.y = 0.9
	add_child(collider)
	_build_figure()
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
	step += delta * basis_dir.length() * speed * 1.8
	figure.walk(step, minf(basis_dir.length(), 1.0))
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
	var bike: bool = current_car.has_meta("is_bike")
	var top := 20.0 if bike else 22.0
	var target := -throttle * (top if throttle < 0.0 else 5.0)
	car_speed = move_toward(car_speed, target, delta * (18.0 if throttle > 0.0 else 9.0))
	if absf(car_speed) > 0.5:
		current_car.rotate_y(-steer * delta * signf(car_speed) * minf(absf(car_speed) / 6.0, 1.0) * 1.6)
	var next := current_car.position - current_car.transform.basis.z * car_speed * delta
	var hit := false
	for r in blockers:
		if r.grow(1.3 if bike else 1.6).has_point(Vector2(next.x, next.z)):
			hit = true
	if hit:
		car_speed *= -0.2
	else:
		current_car.position = next
	var lean := -steer * clampf(car_speed / top, 0.0, 1.0) * 0.35 if bike else 0.0
	current_car.rotation.z = lerpf(current_car.rotation.z, lean, delta * 6.0)
	global_position = current_car.global_position
	rotation = current_car.rotation
	figure.visible = bike
	camera_yaw = lerp_angle(camera_yaw, current_car.rotation.y, delta * 3.0)
	_update_camera(delta)

func _update_camera(delta: float) -> void:
	pivot.rotation.y = camera_yaw
	pivot.rotation.x = camera_pitch
	if driving and first_person:
		camera.position = Vector3(0, 1.15, -0.25)
		camera.rotation = Vector3.ZERO
	else:
		camera.position = camera.position.lerp(Vector3(0, 1.6, 5.0 if not driving else 6.0), delta * 5.0)
		camera.look_at(global_position + Vector3.UP * 1.1, Vector3.UP)

func _read_keyboard_movement() -> Vector2:
	var horizontal := float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	var vertical := float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	return Vector2(horizontal, vertical).limit_length(1.0)

func set_move_input(value: Vector2) -> void:
	move_input = value

func toggle_camera() -> void:
	first_person = not first_person

func set_riding(on: bool) -> void:
	driving = on
	car_speed = 0.0
	figure.visible = true
	if on:
		figure.ride()
		camera_yaw = current_car.rotation.y
	else:
		figure.walk(0.0, 0.0)
		current_car.rotation.z = 0.0
		current_car = null
		rotation = Vector3(0, rotation.y, 0)

func _build_figure() -> void:
	figure = Avatar.new()
	add_child(figure)
