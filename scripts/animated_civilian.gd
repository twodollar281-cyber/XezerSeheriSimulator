extends CharacterBody3D
## Crowd pedestrian using licensed, skinned GLB characters and embedded animation clips.
## Model pack: vinish.dev, CC BY 4.0 (credit in CREDITS-3D-ASSETS.md).

const CHARACTER_FILES := [
	"res://assets/characters/casual-man.glb",
	"res://assets/characters/casual-woman.glb",
	"res://assets/characters/business-man.glb",
	"res://assets/characters/business-woman.glb",
	"res://assets/characters/construction-worker.glb",
	"res://assets/characters/soldier.glb",
	"res://assets/characters/doctor.glb",
	"res://assets/characters/runner-woman.glb"
]

@export var walk_speed := 1.05
@export var model_index := 0
@export var model_scale := 1.0

var _direction := Vector3.ZERO
var _wander_timer := 0.0
var _animation_player: AnimationPlayer
var _current_motion := ""

func _ready() -> void:
	_add_collision()
	_load_character()
	_pick_direction()

func _physics_process(delta: float) -> void:
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_pick_direction()
	var walking := _direction.length_squared() > 0.01
	velocity.x = _direction.x * walk_speed
	velocity.z = _direction.z * walk_speed
	velocity.y = -0.1
	if walking:
		rotation.y = lerp_angle(rotation.y, atan2(-_direction.x, -_direction.z), delta * 4.0)
	move_and_slide()
	_set_motion("Walk" if walking else "Idle")

func _add_collision() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.27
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
	var character := packed.instantiate()
	character.name = "SkinnedCharacter"
	character.scale = Vector3.ONE * model_scale
	add_child(character)
	_animation_player = _find_animation_player(character)
	if _animation_player:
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
		if animation_name.get_file().to_lower().contains(preferred.to_lower()):
			wanted = animation_name
			break
	if wanted.is_empty():
		for animation_name in _animation_player.get_animation_list():
			if preferred == "Walk" and animation_name.to_lower().contains("run"):
				wanted = animation_name
				break
	if wanted.is_empty() or wanted == _current_motion:
		return
	_current_motion = wanted
	_animation_player.play(wanted)

func _pick_direction() -> void:
	_wander_timer = randf_range(2.5, 6.0)
	if randf() < 0.22:
		_direction = Vector3.ZERO
	else:
		var angle := randf_range(0.0, TAU)
		_direction = Vector3(cos(angle), 0.0, sin(angle))
