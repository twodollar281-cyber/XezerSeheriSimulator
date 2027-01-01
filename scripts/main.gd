extends Node3D
# Native Android CI parser validation is run before export-template installation.

const PlayerScript = preload("res://scripts/player.gd")
const HumanNPC = preload("res://scripts/animated_civilian.gd")
const City = preload("res://scripts/city.gd")
const Hud = preload("res://scripts/hud.gd")
const Extras = preload("res://scripts/extras.gd")
const Menu = preload("res://scripts/menu.gd")
var extras: Node3D
var menu: Control
var view: Control
var hunger := 100.0
var water := 100.0
var waypoint := Vector3.ZERO
var has_waypoint := false
var goal := Vector3(-6.8, 0, -19)
var has_pizza := false
var marker: MeshInstance3D
var player: CharacterBody3D
var cars: Array[Node3D] = []
var hud: CanvasLayer
var status_label: Label
var money := 500
var day_time := 0.35
var pedestrian_obstacles: Array[Rect2] = []
var traffic_clock := 0.0
var traffic_x_green := true
var traffic_lamps: Dictionary = {}

func _ready() -> void:
	_build_world()
	_spawn_player()
	_build_ui()

func _process(delta: float) -> void:
	_update_traffic_signals(delta)
	_update_ambient_traffic(delta)
	day_time = fmod(day_time + delta / 720.0, 1.0)
	$Sun.light_energy = maxf(0.2, sin(day_time * TAU - 1.0) * 0.5 + 0.5) * 1.3
	marker.position = goal + Vector3(0, 5, 0)
	hunger = maxf(0.0, hunger - delta * 0.15)
	water = maxf(0.0, water - delta * 0.2)
	var here: Vector3 = extras.map_pos()
	if has_waypoint and Vector2(here.x - waypoint.x, here.z - waypoint.z).length() < 6.0:
		has_waypoint = false
	if has_pizza and Vector2(here.x - goal.x, here.z - goal.z).length() < 4.0:
		money += 60
		has_pizza = false
		goal = extras.PIZZA
		extras.coin.play()
		view.say("Sifariş çatdırıldı: +60 AZN")

func start_job() -> void:
	has_pizza = true
	goal = Vector3(randi_range(-3, 3) * 38.0, 0, randi_range(1, 4) * 38.0 + 19.0)
	view.say("Paket götürüldü")

func open_phone() -> void:
	var list := [["Xəritə", menu.open_map], ["Hədəfi sil", func(): has_waypoint = false]]
	if has_pizza:
		list.append(["Sifarişi ləğv et", func():
			has_pizza = false
			goal = extras.PIZZA])
	menu.open("Telefon", list)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F: _toggle_vehicle()
		elif event.keycode == KEY_V: player.toggle_camera()

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.48, 0.82)
	sky_mat.sky_horizon_color = Color(0.72, 0.78, 0.79)
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.66, 0.76)
	environment.ambient_light_energy = 0.8
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = environment
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	add_child(sun)
	add_child(_box("Ground", Vector3(520, 0.4, 520), Vector3(0, -0.3, 0), Color(0.19, 0.3, 0.24)))
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(520, 0.4, 520)
	floor_shape.shape = floor_box
	floor_shape.position.y = -0.12
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	City.new().build(self, pedestrian_obstacles)
	_add_waterfront()
	_build_traffic_signals()
	for i in range(8):
		var lane := float(randi_range(-5, 5)) * 38.0
		var along := randf_range(-185.0, 185.0)
		var direction: Vector3
		var spawn: Vector3
		var yaw := 0.0
		if i % 2 == 0:
			var side := 2.2 if i % 4 == 0 else -2.2
			spawn = Vector3(along, 0.45, lane + side)
			direction = Vector3.RIGHT if i % 4 == 0 else Vector3.LEFT
			yaw = -PI * 0.5 if direction.x > 0.0 else PI * 0.5
		else:
			var side := 2.2 if i % 4 == 1 else -2.2
			spawn = Vector3(lane + side, 0.45, along)
			direction = Vector3.BACK if i % 4 == 1 else Vector3.FORWARD
			yaw = 0.0 if direction.z < 0.0 else PI
		_spawn_car(spawn, yaw, direction)
	_spawn_npcs()

func _box(label: String, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.82
	node.material_override = mat
	return node

func _add_waterfront() -> void:
	add_child(_box("CaspianSea", Vector3(520,0.2,48), Vector3(0,-0.08,235), Color(0.04,0.27,0.38)))
	add_child(_box("WaterfrontPromenade", Vector3(520,0.35,12), Vector3(0,0.12,207), Color(0.66,0.62,0.51)))

func _spawn_car(pos: Vector3, yaw: float, traffic_direction: Vector3 = Vector3.ZERO) -> void:
	var car := Node3D.new()
	car.name = "Vehicle"
	car.add_to_group("city_vehicles")
	car.position = pos
	car.rotation.y = yaw
	car.set_meta("traffic_direction", traffic_direction.normalized())
	car.set_meta("traffic_target_direction", Vector3.ZERO)
	car.set_meta("last_junction_position", Vector3(99999.0, 0.0, 99999.0))
	car.set_meta("traffic_speed", randf_range(5.5, 9.0))
	car.set_meta("current_traffic_speed", 0.0)
	var paint: Color = [Color(0.68,0.12,0.09),Color(0.08,0.2,0.32),Color(0.75,0.72,0.65),Color(0.12,0.13,0.14)].pick_random()
	car.add_child(_box("Body", Vector3(2.2,0.75,4.4), Vector3(0,0.55,0), paint))
	car.add_child(_box("Cabin", Vector3(1.75,0.72,2.1), Vector3(0,1.25,-0.15), Color(0.12,0.2,0.24)))
	for x in [-1,1]:
		for z in [-1,1]:
			car.add_child(_box("Wheel", Vector3(0.35,0.65,0.85), Vector3(x*1.05,0.36,z*1.35), Color(0.025,0.03,0.035)))
	add_child(car)
	cars.append(car)

func _update_traffic_signals(delta: float) -> void:
	traffic_clock = fmod(traffic_clock + delta, 24.0)
	traffic_x_green = traffic_clock < 10.0
	var x_green_lamp: MeshInstance3D = traffic_lamps.get("x_green")
	var x_red_lamp: MeshInstance3D = traffic_lamps.get("x_red")
	var z_green_lamp: MeshInstance3D = traffic_lamps.get("z_green")
	var z_red_lamp: MeshInstance3D = traffic_lamps.get("z_red")
	_set_signal_lamp(x_green_lamp, traffic_x_green)
	_set_signal_lamp(x_red_lamp, not traffic_x_green)
	_set_signal_lamp(z_green_lamp, not traffic_x_green)
	_set_signal_lamp(z_red_lamp, traffic_x_green)

func _set_signal_lamp(lamp: MeshInstance3D, enabled: bool) -> void:
	if lamp == null:
		return
	var material := lamp.material_override as StandardMaterial3D
	if material:
		material.albedo_color = Color(0.12, 1.0, 0.22) if enabled else Color(0.035, 0.09, 0.04)
		material.emission = material.albedo_color
		material.emission_energy_multiplier = 1.8 if enabled else 0.0

func _build_traffic_signals() -> void:
	# A visible signalized junction at the central crossing.
	for corner in [Vector2(-1,-1)]:
		var pole := _box("TrafficSignalPole", Vector3(0.18,3.8,0.18), Vector3(corner.x * 7.0,1.9,corner.y * 7.0), Color(0.12,0.14,0.15))
		add_child(pole)
		var head := _box("TrafficSignalHead", Vector3(0.55,1.35,0.42), Vector3(corner.x * 7.0,3.85,corner.y * 7.0), Color(0.035,0.04,0.045))
		add_child(head)
		for axis in ["x","z"]:
			var red := _signal_lamp(Vector3(corner.x * 7.0,4.2,corner.y * 7.0 + (0.24 if axis == "x" else -0.24)), Color(0.8,0.04,0.025))
			var green := _signal_lamp(Vector3(corner.x * 7.0,3.55,corner.y * 7.0 + (0.24 if axis == "x" else -0.24)), Color(0.04,0.8,0.12))
			traffic_lamps[axis + "_red"] = red
			traffic_lamps[axis + "_green"] = green
			add_child(red)
			add_child(green)
	_update_traffic_signals(0.0)

func _signal_lamp(pos: Vector3, color: Color) -> MeshInstance3D:
	var lamp := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.16
	sphere.height = 0.32
	lamp.mesh = sphere
	lamp.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.8
	lamp.material_override = mat
	return lamp

func _update_ambient_traffic(delta: float) -> void:
	for car in cars:
		if not is_instance_valid(car) or (player and player.current_car == car):
			continue
		var direction: Vector3 = car.get_meta("traffic_direction", Vector3.ZERO)
		if direction.length_squared() < 0.1:
			continue
		var target_direction: Vector3 = car.get_meta("traffic_target_direction", Vector3.ZERO)
		if target_direction.length_squared() > 0.1:
			direction = direction.slerp(target_direction, minf(1.0, delta * 2.8)).normalized()
			car.set_meta("traffic_direction", direction)
			car.rotation.y = atan2(-direction.x, -direction.z)
			if direction.dot(target_direction) > 0.995:
				direction = target_direction
				car.set_meta("traffic_direction", direction)
				car.set_meta("traffic_target_direction", Vector3.ZERO)
		var last_junction: Vector3 = car.get_meta("last_junction_position", Vector3(99999.0, 0.0, 99999.0))
		var junction_position := Vector3(roundf(car.global_position.x / 38.0) * 38.0, 0.0, roundf(car.global_position.z / 38.0) * 38.0)
		var distance_to_next_junction := 999.0
		if absf(direction.x) > 0.5:
			junction_position.x = (ceilf(car.global_position.x / 38.0) if direction.x > 0.0 else floorf(car.global_position.x / 38.0)) * 38.0
			distance_to_next_junction = (junction_position.x - car.global_position.x) * signf(direction.x)
		else:
			junction_position.z = (ceilf(car.global_position.z / 38.0) if direction.z > 0.0 else floorf(car.global_position.z / 38.0)) * 38.0
			distance_to_next_junction = (junction_position.z - car.global_position.z) * signf(direction.z)
		if distance_to_next_junction >= -0.5 and distance_to_next_junction <= 1.2 and junction_position.distance_to(last_junction) > 10.0 and car.get_meta("traffic_target_direction", Vector3.ZERO) == Vector3.ZERO:
			car.set_meta("last_junction_position", junction_position)
			var roll := randf()
			if roll < 0.16:
				car.set_meta("traffic_target_direction", direction.rotated(Vector3.UP, PI * 0.5).normalized())
			elif roll < 0.32:
				car.set_meta("traffic_target_direction", direction.rotated(Vector3.UP, -PI * 0.5).normalized())
		var target_speed := float(car.get_meta("traffic_speed", 6.5))
		var current_speed := float(car.get_meta("current_traffic_speed", 0.0))
		var distance_to_junction := 999.0
		if absf(direction.x) > 0.5 and absf(car.global_position.x) < 16.0:
			distance_to_junction = -car.global_position.x * signf(direction.x)
		elif absf(direction.z) > 0.5 and absf(car.global_position.z) < 16.0:
			distance_to_junction = -car.global_position.z * signf(direction.z)
		var has_red_light := (absf(direction.x) > 0.5 and not traffic_x_green) or (absf(direction.z) > 0.5 and traffic_x_green)
		if has_red_light and distance_to_junction > 0.0 and distance_to_junction < 8.0:
			target_speed = 0.0
		# Maintain a safe gap from a slower vehicle travelling in the same lane.
		for other in cars:
			if other == car or not is_instance_valid(other):
				continue
			var other_direction: Vector3 = other.get_meta("traffic_direction", Vector3.ZERO)
			if other_direction.dot(direction) < 0.95:
				continue
			var offset: Vector3 = other.global_position - car.global_position
			var ahead := offset.dot(direction)
			var lateral := (offset - direction * ahead).length()
			if ahead > 0.0 and ahead < 8.0 and lateral < 1.5:
				target_speed = minf(target_speed, float(other.get_meta("current_traffic_speed", 0.0)))
		current_speed = move_toward(current_speed, target_speed, delta * (7.0 if target_speed < current_speed else 2.5))
		car.set_meta("current_traffic_speed", current_speed)
		car.global_position += direction * current_speed * delta
		if direction.x > 0.0 and car.global_position.x > 250.0:
			car.global_position.x = -250.0
		elif direction.x < 0.0 and car.global_position.x < -250.0:
			car.global_position.x = 250.0
		elif direction.z > 0.0 and car.global_position.z > 250.0:
			car.global_position.z = -250.0
		elif direction.z < 0.0 and car.global_position.z < -250.0:
			car.global_position.z = 250.0

func _spawn_player() -> void:
	player = PlayerScript.new()
	player.name = "Player"
	player.position = Vector3(3,0.1,8)
	add_child(player)
	player.blockers = pedestrian_obstacles
	_spawn_bike()
	# NPCs are created during world construction; attach the live player reference now.
	for resident in get_children():
		if resident is HumanNPC:
			resident.focus_target = player

func _build_ui() -> void:
	hud = CanvasLayer.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	extras = Extras.new()
	extras.game = self
	add_child(extras)
	view = Hud.new()
	view.game = self
	hud.add_child(view)
	menu = Menu.new()
	menu.game = self
	hud.add_child(menu)
	var beam := CylinderMesh.new()
	beam.top_radius = 1.2
	beam.bottom_radius = 1.2
	beam.height = 10.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.65, 0.25, 0.9, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.material = mat
	marker = MeshInstance3D.new()
	marker.mesh = beam
	add_child(marker)

func _spawn_bike() -> void:
	var bike := Node3D.new()
	bike.position = Vector3(3, 0.08, 4)
	bike.set_meta("is_bike", true)
	# Modelin önü -X tərəfdədir: -90° döndərib uzunluğu təxminən 2.1 m edirik.
	var model: Node3D = load("res://assets/models/ninja_h2.glb").instantiate()
	model.rotation.y = -PI * 0.5
	model.scale = Vector3.ONE * 0.82
	model.position = Vector3(0.05, 0.07, -0.07)
	bike.add_child(model)
	var red := Color(0.8, 0.07, 0.05)
	bike.add_child(_box("PizzaBox", Vector3(0.6, 0.48, 0.5), Vector3(0, 1.12, 0.78), red))
	add_child(bike)
	cars.append(bike)

func _toggle_vehicle() -> void:
	if extras.interact():
		return
	if player.driving:
		player.position += player.current_car.global_transform.basis.x * 1.0
		player.set_riding(false)
		return
	var nearest: Node3D
	var distance := 6.0
	for car in cars:
		var d := player.global_position.distance_to(car.global_position)
		if d < distance:
			distance = d
			nearest = car
	if nearest:
		nearest.set_meta("traffic_direction", Vector3.ZERO)
		player.current_car = nearest
		player.set_riding(true)

func _spawn_npcs() -> void:
	# Twenty distinct rigged and textured pedestrian archetypes; 24 active crowd slots.
	for i in range(24):
		var npc := HumanNPC.new()
		npc.name = "CityResident_%02d" % i
		npc.model_index = i % 20
		npc.model_scale = randf_range(0.96, 1.04)
		npc.walk_speed = randf_range(0.85, 1.25)
		npc.focus_target = player
		var spawn := Vector3.ZERO
		var found_spot := false
		for attempt in range(40):
			var candidate := Vector3(randf_range(-70,70), 0.0, randf_range(-70,70))
			if absf(candidate.x) < 8.0 or absf(candidate.z) < 8.0:
				continue
			var blocked := false
			for bounds in pedestrian_obstacles:
				if bounds.has_point(Vector2(candidate.x, candidate.z)):
					blocked = true
					break
			if not blocked:
				spawn = candidate
				found_spot = true
				break
		if not found_spot:
			spawn = Vector3(randf_range(-160,160), 0.0, randf_range(-160,160))
		npc.position = spawn
		add_child(npc)
