extends Control
## Videodakı kimi mobil HUD: xəritə, saat, pul, sürət və çoxbarmaqlı düymələr.
var game: Node3D
var touches := {}
var stick := Vector2.ZERO
var message := ""
var message_time := 0.0

func say(text: String) -> void:
	message = text
	message_time = 3.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _buttons() -> Dictionary:
	var w := size.x
	var h := size.y
	var b := {"use": [Vector2(w - 90, h - 270), 44.0, game.extras.prompt()], "phone": [Vector2(w - 420, 48), 30.0, "TEL"], "pause": [Vector2(w - 330, 48), 30.0, "II"]}
	if game.player.driving:
		b["left"] = [Vector2(100, h - 100), 60.0, "<"]
		b["right"] = [Vector2(245, h - 100), 60.0, ">"]
		b["gas"] = [Vector2(w - 90, h - 110), 68.0, "QAZ"]
		b["brake"] = [Vector2(w - 240, h - 90), 54.0, "ƏYLƏC"]
	return b

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if game.menu.visible: return
			var id := "look"
			var list := _buttons()
			for key in list:
				if event.position.distance_to(list[key][0]) <= list[key][1]:
					id = key
			if id == "look" and not game.player.driving and event.position.x < size.x * 0.4:
				id = "stick"
			touches[event.index] = id
			if id == "use" and not get_tree().paused: game._toggle_vehicle()
			if id == "phone" and not get_tree().paused: game.open_phone()
			if id == "pause": get_tree().paused = not get_tree().paused
		else:
			if touches.get(event.index, "") == "stick": stick = Vector2.ZERO
			touches.erase(event.index)
	elif event is InputEventScreenDrag and not game.menu.visible:
		var id: String = touches.get(event.index, "")
		if id == "stick":
			stick = ((event.position - Vector2(150, size.y - 140)) / 70.0).limit_length(1.0)
		elif id == "look":
			game.player.camera_yaw -= event.relative.x * 0.006
			game.player.camera_pitch = clampf(game.player.camera_pitch - event.relative.y * 0.004, -0.8, 0.35)

func _process(delta: float) -> void:
	message_time -= delta
	var held := touches.values()
	var move := stick
	if game.player.driving:
		move = Vector2(float("right" in held) - float("left" in held), float("brake" in held) - float("gas" in held))
	game.player.set_move_input(move)
	queue_redraw()

func _text(pos: Vector2, text: String, font_size: int, color := Color.WHITE, width := 300.0) -> void:
	var font := ThemeDB.fallback_font
	var at := pos - Vector2(width * 0.5, 0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 6, Color(0, 0, 0, 0.7))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)

func _draw() -> void:
	var list := _buttons()
	for key in list:
		var c: Vector2 = list[key][0]
		var r: float = list[key][1]
		draw_circle(c, r, Color("ffc928") if key in touches.values() else Color(0.06, 0.18, 0.22, 0.82))
		draw_arc(c, r, 0, TAU, 40, Color.WHITE, 3.0, true)
		_text(c + Vector2(0, 8), list[key][2], 44 if key in ["left", "right"] else 20)
	if not game.player.driving:
		draw_circle(Vector2(150, size.y - 140), 80, Color(0, 0, 0, 0.35))
		draw_circle(Vector2(150, size.y - 140) + stick * 55.0, 32, Color("ffc928"))
	else:
		_text(Vector2(size.x * 0.5, size.y - 40), "%d km/s" % int(absf(game.player.car_speed) * 3.6), 38)
	var center := Vector2(105, 105)
	var p: Vector3 = game.extras.map_pos()
	draw_circle(center, 88, Color("3f6b45"))
	for i in range(-5, 6):
		var dx: float = (i * 38.0 - p.x) * 1.3
		var dz: float = (i * 38.0 - p.z) * 1.3
		if absf(dx) < 85:
			var half := sqrt(88.0 * 88.0 - dx * dx)
			draw_line(center + Vector2(dx, -half), center + Vector2(dx, half), Color.WHITE, 6)
		if absf(dz) < 85:
			var half := sqrt(88.0 * 88.0 - dz * dz)
			draw_line(center + Vector2(-half, dz), center + Vector2(half, dz), Color.WHITE, 6)
	var goal: Vector3 = game.waypoint if game.has_waypoint else game.goal
	draw_circle(center + (Vector2(goal.x - p.x, goal.z - p.z) * 1.3).limit_length(80), 9, Color("a545e8"))
	draw_circle(center, 7, Color("ff4038"))
	var minutes := int(game.day_time * 1440.0)
	_text(Vector2(size.x - 120, 40), "%02d:%02d" % [int(minutes / 60.0), minutes % 60], 26)
	_text(Vector2(size.x - 120, 76), "%d AZN" % game.money, 32, Color("7dff7a"))
	var task := "Hədəf" if game.has_waypoint else ("Pizzanı çatdır" if game.has_pizza else "Pizza dükanına get")
	_text(Vector2(size.x * 0.5, 44), "%s · %d m" % [task, int(Vector2(goal.x - p.x, goal.z - p.z).length())], 26, Color("ffe27a"), 500.0)
	_text(Vector2(105, 225), "Tox %d  Su %d" % [int(game.hunger), int(game.water)], 22)
	if message_time > 0.0:
		_text(Vector2(size.x * 0.5, 100), message, 28, Color("7dff7a"), 600.0)
