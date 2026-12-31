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

func _ready() -> void:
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
	if _wander_timer <= 0.0:
		_pick_direction()

	var walking := _direction.length_squared() > 0.01
	velocity.x = _direction.x * walk_speed
	velocity.z = _direction.z * walk_speed
	velocity.y = -0.15

	if walking:
		var desired_yaw := atan2(_direction.x, _direction.z)
		rotation.y = lerp_angle(rotation.y, desired_yaw, minf(1.0, delta * 5.0))
	else:
		# Natural small head/body turns while waiting instead of frozen statues.
		if _idle_look_timer <= 0.0:
			_idle_look_timer = randf_range(1.8, 4.2)
			_turn_target = randf_range(-0.28, 0.28)
		rotation.y = lerp_angle(rotation.y, rotation.y + _turn_target * delta, delta * 1.4)

	move_and_slide()
	if get_slide_collision_count() > 0 and walking:
		# Choose a new heading after hitting a wall or another pedestrian.
		_wander_timer = 0.0
	_set_motion("Walk" if walking else "Idle")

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
