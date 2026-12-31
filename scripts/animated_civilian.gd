extends CharacterBody3D
## Mobile crowd pedestrian: textured, skinned GLB models with real humanoid animation clips.

const CHARACTER_FILES := [
	"res://assets/characters/casual-man.glb",
	"res://assets/characters/casual-woman.glb",
	"res://assets/characters/business-man.glb",
	"res://assets/characters/business-woman.glb",
	"res://assets/characters/construction-worker.glb",
	"res://assets/characters/soldier.glb",
	"res://assets/characters/doctor.glb",
	"res://assets/characters/runner-woman.glb",
	"res://assets/characters/man-in-hoodie.glb",
	"res://assets/characters/woman-in-summer-dress.glb",
	"res://assets/characters/man-in-shorts-and-cap.glb",
	"res://assets/characters/woman-in-denim-jacket.glb",
	"res://assets/characters/man-in-flannel-shirt.glb",
	"res://assets/characters/woman-in-oversized-sweater.glb",
	"res://assets/characters/older-man-in-cardigan.glb",
	"res://assets/characters/woman-in-puffer-jacket.glb",
	"res://assets/characters/man-with-backpack.glb",
	"res://assets/characters/woman-in-dungarees.glb",
	"res://assets/characters/man-in-polo-shirt.glb",
	"res://assets/characters/woman-in-tracksuit.glb"
]

@export var walk_speed := 1.05
@export_range(0, 19) var model_index := 0
@export var model_scale := 1.0
@export var focus_target: Node3D

var _direction := Vector3.ZERO
var _wander_timer := 0.0
var _animation_player: AnimationPlayer
var _character: Node3D
var _current_motion := ""
var _is_near_player := true
var _idle_look_timer := 0.0
var _turn_target := 0.0
var _idle_behavior_timer := 0.0
var _idle_clip_preference := "Idle"
var _separation_radius := 1.05
var _separation_strength := 1.8
var _vehicle_alert_radius := 7.0

func _ready() -> void:
	add_to_group("city_pedestrians")
	_add_collision()
	_load_character()
	_pick_direction()

func _physics_process(delta: float) -> void:
	if focus_target and global_position.distance_squared_to(focus_target.global_position) > 11025.0:
		if _is_near_player:
			_is_near_player = false
			if _character:
				_character.visible = false
		return
	if not _is_near_player:
		_is_near_player = true
		if _character:
			_character.visible = true

	_wander_timer -= delta
	_idle_look_timer -= delta
	_idle_behavior_timer -= delta
	if _wander_timer <= 0.0:
		_pick_direction()
	if _idle_behavior_timer <= 0.0 and _direction.length_squared() <= 0.01:
		_choose_idle_behavior()

	var crowd_avoidance := _calculate_crowd_avoidance()
	var vehicle_avoidance := _calculate_vehicle_avoidance()
	var travel_direction := (_direction + crowd_avoidance + vehicle_avoidance).normalized()
	var walking := travel_direction.length_squared() > 0.01
	velocity.x = travel_direction.x * walk_speed
	velocity.z = travel_direction.z * walk_speed
	velocity.y = -0.15

	if walking:
		var desired_yaw := atan2(travel_direction.x, travel_direction.z)
		rotation.y = lerp_angle(rotation.y, desired_yaw, minf(1.0, delta * 5.0))
	else:
		# Pedestrians acknowledge a nearby player instead of staring in one direction.
		if focus_target and global_position.distance_squared_to(focus_target.global_position) < 36.0:
			var to_player := focus_target.global_position - global_position
			to_player.y = 0.0
			if to_player.length_squared() > 0.1:
				rotation.y = lerp_angle(rotation.y, atan2(to_player.x, to_player.z), minf(1.0, delta * 2.2))
		elif _idle_look_timer <= 0.0:
			_idle_look_timer = randf_range(1.8, 4.2)
			_turn_target = randf_range(-0.28, 0.28)
		else:
			rotation.y = lerp_angle(rotation.y, rotation.y + _turn_target * delta, delta * 1.4)

	move_and_slide()
	if get_slide_collision_count() > 0 and walking:
		# Choose a new heading after hitting a wall or another pedestrian.
		_wander_timer = 0.0
	_set_motion("Walk" if walking else _idle_clip_preference)

func _calculate_crowd_avoidance() -> Vector3:
	var push := Vector3.ZERO
	for other in get_tree().get_nodes_in_group("city_pedestrians"):
		if other == self or not is_instance_valid(other):
			continue
		var offset: Vector3 = global_position - other.global_position
		offset.y = 0.0
		var distance_squared := offset.length_squared()
		if distance_squared > 0.001 and distance_squared < _separation_radius * _separation_radius:
			var distance := sqrt(distance_squared)
			push += offset / distance * ((_separation_radius - distance) / _separation_radius)
	return push * _separation_strength

func _calculate_vehicle_avoidance() -> Vector3:
	var push := Vector3.ZERO
	if focus_target == null or not focus_target.get("driving"):
		return push
	var driven_vehicle: Node3D = focus_target.get("current_car")
	if driven_vehicle == null or absf(float(focus_target.get("car_speed"))) < 2.0:
		return push
	var offset := global_position - driven_vehicle.global_position
	offset.y = 0.0
	var distance_squared := offset.length_squared()
	if distance_squared > 0.01 and distance_squared < _vehicle_alert_radius * _vehicle_alert_radius:
		var distance := sqrt(distance_squared)
		var urgency := 1.0 - distance / _vehicle_alert_radius
		push = offset.normalized() * urgency * 3.2
	return push

func _choose_idle_behavior() -> void:
	_idle_behavior_timer = randf_range(3.5, 8.0)
	_idle_clip_preference = "Idle"
	if _animation_player == null:
		return
	var candidates: Array[String] = []
	for animation_name in _animation_player.get_animation_list():
		var key := str(animation_name).to_lower()
		if key.contains("phone") or key.contains("talk") or key.contains("sit"):
			candidates.append(str(animation_name))
	if not candidates.is_empty() and randf() < 0.32:
		_idle_clip_preference = candidates.pick_random()

func _add_collision() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.25
	shape.height = 1.72
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.86
	add_child(collider)

func _load_character() -> void:
	var path: String = CHARACTER_FILES[posmod(model_index, CHARACTER_FILES.size())]
	if not ResourceLoader.exists(path):
		push_warning("Missing civilian model: " + path)
		return
	var packed := load(path) as PackedScene
	if packed == null:
		push_warning("Could not load civilian GLB scene: " + path)
		return
	_character = packed.instantiate() as Node3D
	if _character == null:
		push_warning("Civilian GLB root is not Node3D: " + path)
		return
	_character.name = "SkinnedCharacter"
	_character.scale = Vector3.ONE * model_scale
	add_child(_character)
	_animation_player = _find_animation_player(_character)
	if _animation_player:
		_animation_player.speed_scale = clampf(walk_speed / 1.1, 0.75, 1.2)
		_set_motion("Idle")
	else:
		push_warning("No AnimationPlayer found in " + path)

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null

func _set_motion(preferred: String) -> void:
	if _animation_player == null:
		return
	var wanted := ""
	for animation_name in _animation_player.get_animation_list():
		var lower_name := str(animation_name).to_lower()
		if lower_name.ends_with("/" + preferred.to_lower()) or lower_name == preferred.to_lower():
			wanted = str(animation_name)
			break
		if preferred != "Walk" and lower_name.contains(preferred.to_lower()):
			wanted = str(animation_name)
			break
	if wanted.is_empty():
		for animation_name in _animation_player.get_animation_list():
			var lower_name := str(animation_name).to_lower()
			if preferred == "Walk" and lower_name.contains("run"):
				wanted = str(animation_name)
				break
	if wanted.is_empty() or wanted == _current_motion:
		return
	_current_motion = wanted
	_animation_player.play(wanted, 0.22)

func _pick_direction() -> void:
	_wander_timer = randf_range(2.8, 6.5)
	if randf() < 0.28:
		_direction = Vector3.ZERO
	else:
		var angle := randf_range(0.0, TAU)
		_direction = Vector3(cos(angle), 0.0, sin(angle)).normalized()
