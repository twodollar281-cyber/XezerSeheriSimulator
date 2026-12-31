extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const HumanNPC = preload("res://scripts/animated_civilian.gd")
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
	day_time = fmod(day_time + delta / 360.0, 1.0)
	$Sun.light_energy = maxf(0.2, sin(day_time * TAU - 1.0) * 0.5 + 0.5) * 1.5
	if player and player.driving:
		status_label.text = "XƏZƏR ŞƏHƏRİ  •  %d ₼  •  SÜRƏT %d km/s" % [money, int(abs(player.car_speed) * 3.6)]
	else:
		status_label.text = "XƏZƏR ŞƏHƏRİ  •  %d ₼  •  ŞƏHƏRİ KƏŞF ET" % money

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		player.camera_yaw -= event.relative.x * 0.003
		player.camera_pitch = clampf(player.camera_pitch - event.relative.y * 0.002, -0.8, 0.35)
	elif event is InputEventScreenDrag and event.position.x > get_viewport().size.x * 0.38:
		player.camera_yaw -= event.relative.x * 0.006
		player.camera_pitch = clampf(player.camera_pitch - event.relative.y * 0.004, -0.8, 0.35)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F: _toggle_vehicle()
		elif event.keycode == KEY_V: player.toggle_camera()

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.3, 0.48)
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
	add_child(sun)
	add_child(_box("Ground", Vector3(520, 0.4, 520), Vector3(0, -0.3, 0), Color(0.19, 0.3, 0.24)))
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(520, 0.4, 520)
	floor_shape.shape = floor_box
	floor_shape.position.y = -0.3
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	for i in range(-5, 6):
		_add_road(Vector3(i * 38.0, 0.02, 0), Vector3(11, 0.08, 520))
		_add_road(Vector3(0, 0.03, i * 38.0), Vector3(520, 0.08, 11))
	for x in range(-4, 5):
		for z in range(-4, 5):
			if abs(x) < 2 and abs(z) < 2: continue
			var h := randf_range(9.0, 31.0)
			var w := randf_range(12.0, 22.0)
			var depth := randf_range(12.0, 22.0)
			var pos := Vector3(x * 38.0 + randf_range(-4, 4), h * 0.5, z * 38.0 + randf_range(-4, 4))
			var color: Color = [Color(0.72,0.68,0.58),Color(0.55,0.64,0.68),Color(0.76,0.72,0.62),Color(0.48,0.55,0.59)].pick_random()
			add_child(_box("Building", Vector3(w,h,depth), pos, color))
			var building_body := StaticBody3D.new()
			building_body.position = pos
			var building_collision := CollisionShape3D.new()
			var building_shape := BoxShape3D.new()
			building_shape.size = Vector3(w, h, depth)
			building_collision.shape = building_shape
			building_collision.position.y = 0.0
			building_body.add_child(building_collision)
			add_child(building_body)
			pedestrian_obstacles.append(Rect2(Vector2(pos.x - w * 0.5 - 2.0, pos.z - depth * 0.5 - 2.0), Vector2(w + 4.0, depth + 4.0)))
			_add_windows(pos, w, h, depth)
	_add_waterfront()
	_build_traffic_signals()
	for i in range(18):
		var x := randf_range(-170,170)
		var z := randf_range(-170,170)
		if absf(x) < 20 or absf(z) < 20: continue
		_add_tree(Vector3(x,0,z))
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

func _add_road(pos: Vector3, size: Vector3) -> void:
	add_child(_box("Asphalt", size, pos, Color(0.105,0.13,0.15)))
	if size.x < size.z:
		for z in range(-240,241,18):
			add_child(_box("LaneMark", Vector3(0.22,0.03,7), Vector3(pos.x,0.09,z), Color(0.86,0.78,0.54)))
	else:
		for x in range(-240,241,18):
			add_child(_box("LaneMark", Vector3(7,0.03,0.22), Vector3(x,0.1,pos.z), Color(0.86,0.78,0.54)))

func _add_windows(pos: Vector3, w: float, h: float, d: float) -> void:
	for floor_i in range(1, int(h / 4.0)):
		for side in [-1,1]:
			for col in range(2):
				var window := _box("Window", Vector3(1.7,1.2,0.12), pos + Vector3((col-0.5)*w*0.48, floor_i*3.1-h*0.5, side*(d*0.5+0.07)), Color(0.13,0.27,0.34))
				add_child(window)

func _add_tree(pos: Vector3) -> void:
	add_child(_box("TreeTrunk", Vector3(0.65,3,0.65), pos + Vector3(0,1.5,0), Color(0.28,0.18,0.11)))
	var crown := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 2.2
	mesh.height = 4.4
	crown.mesh = mesh
	crown.position = pos + Vector3(0,4,0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12,0.32,0.18)
	crown.material_override = mat
	add_child(crown)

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
	# NPCs are created during world construction; attach the live player reference now.
	for resident in get_children():
		if resident is HumanNPC:
			resident.focus_target = player

func _build_ui() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var panel := PanelContainer.new()
	panel.position = Vector2(18,18)
	panel.custom_minimum_size = Vector2(330,54)
	hud.add_child(panel)
	status_label = Label.new()
	status_label.text = "XƏZƏR ŞƏHƏRİ  •  500 ₼"
	status_label.add_theme_font_size_override("font_size",18)
	panel.add_child(status_label)
	var pause_btn := Button.new()
	pause_btn.text = "Ⅱ"
	pause_btn.anchor_left = 1; pause_btn.anchor_right = 1
	pause_btn.position = Vector2(-76,18)
	pause_btn.custom_minimum_size = Vector2(56,52)
	pause_btn.pressed.connect(func(): get_tree().paused = not get_tree().paused)
	hud.add_child(pause_btn)
	var joystick := Control.new()
	joystick.position = Vector2(28,-175)
	joystick.anchor_top = 1; joystick.anchor_bottom = 1
	joystick.custom_minimum_size = Vector2(140,140)
	hud.add_child(joystick)
	var base := ColorRect.new()
	base.position = Vector2(5,5)
	base.size = Vector2(120,120)
	base.color = Color(0.04,0.12,0.18,0.48)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick.add_child(base)
	var stick := Button.new()
	stick.text = "●"
	stick.position = Vector2(38,38)
	stick.custom_minimum_size = Vector2(54,54)
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick.add_child(stick)
	var active_touch := -1
	joystick.gui_input.connect(func(event):
		if event is InputEventScreenTouch:
			if event.pressed: active_touch = event.index
			elif event.index == active_touch: active_touch = -1; player.set_move_input(Vector2.ZERO); stick.position = Vector2(38,38)
		elif event is InputEventScreenDrag and event.index == active_touch:
			var touch_delta: Vector2 = (event.position - joystick.size * 0.5).limit_length(43.0)
			stick.position = Vector2(38,38) + touch_delta
			player.set_move_input(Vector2(touch_delta.x/43.0,touch_delta.y/43.0))
	)
	var actions := HBoxContainer.new()
	actions.anchor_left = 1; actions.anchor_right = 1; actions.anchor_top = 1; actions.anchor_bottom = 1
	actions.position = Vector2(-250,-145)
	actions.add_theme_constant_override("separation",10)
	hud.add_child(actions)
	for data in [["F","MAŞIN"],["V","KAMERA"]]:
		var b := Button.new()
		b.text = data[0] + "\n" + data[1]
		b.custom_minimum_size = Vector2(76,68)
		if data[0] == "F": b.pressed.connect(_toggle_vehicle)
		else: b.pressed.connect(player.toggle_camera)
		actions.add_child(b)

func _toggle_vehicle() -> void:
	if player.driving:
		player.driving = false
		player.current_car = null
		player.car_speed = 0
		player.position += Vector3(2,0,0)
		return
	var nearest: Node3D
	var distance := 6.0
	for car in cars:
		var d := player.global_position.distance_to(car.global_position)
		if d < distance:
			distance = d
			nearest = car
	if nearest:
		player.current_car = nearest
		player.driving = true
		player.global_position = nearest.global_position
	else:
		status_label.text = "Yaxınlıqda avtomobil yoxdur"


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
			var candidate := Vector3(randf_range(-170,170), 0.0, randf_range(-170,170))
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
