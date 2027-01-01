extends Control
## Dialoq, market, telefon və böyük xəritə pəncərələri.
var game: Node3D
var map_mode := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func open(title: String, options: Array) -> void:
	_reset()
	var box := VBoxContainer.new()
	box.position = Vector2((size.x - 640.0) * 0.5, 90)
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size = Vector2(640, 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.add_theme_font_size_override("font_size", 28)
	box.add_child(label)
	for option in options + [["Bağla", Callable()]]:
		var button := Button.new()
		button.text = option[0]
		button.custom_minimum_size = Vector2(640, 62)
		button.add_theme_font_size_override("font_size", 24)
		var action: Callable = option[1]
		button.pressed.connect(func():
			close()
			if action.is_valid(): action.call())
		box.add_child(button)

func open_map() -> void:
	_reset()
	map_mode = true

func close() -> void:
	hide()
	get_tree().paused = false

func _reset() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	map_mode = false
	game.view.touches.clear()
	game.view.stick = Vector2.ZERO
	get_tree().paused = true
	show()
	queue_redraw()

func _map_scale() -> float:
	return (size.y - 40.0) / 420.0

func _gui_input(event: InputEvent) -> void:
	if map_mode and event is InputEventMouseButton and event.pressed:
		var at: Vector2 = (event.position - size * 0.5) / _map_scale()
		if absf(at.x) <= 210.0 and absf(at.y) <= 210.0:
			game.waypoint = Vector3(at.x, 0, at.y)
			game.has_waypoint = true
		close()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.08, 0.1, 0.9))
	if not map_mode:
		return
	var c := size * 0.5
	var k := _map_scale()
	draw_rect(Rect2(c - Vector2.ONE * 210.0 * k, Vector2.ONE * 420.0 * k), Color("b8d3a0"))
	for i in range(-5, 6):
		var o := i * 38.0 * k
		draw_line(c + Vector2(o, -210.0 * k), c + Vector2(o, 210.0 * k), Color.WHITE, 11.0 * k)
		draw_line(c + Vector2(-210.0 * k, o), c + Vector2(210.0 * k, o), Color.WHITE, 11.0 * k)
	var me: Vector3 = game.extras.map_pos()
	for mark in [[game.extras.MARKET, Color("1f9e55"), "Market"], [game.extras.PIZZA, Color("e0561f"), "Pizza"], [game.goal, Color("a545e8"), "Hədəf"], [me, Color("ff3030"), "Sən"]]:
		var at: Vector2 = c + Vector2(mark[0].x, mark[0].z) * k
		draw_circle(at, 10, mark[1])
		draw_string(ThemeDB.fallback_font, at + Vector2(12, 6), mark[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.BLACK)
	draw_string(ThemeDB.fallback_font, Vector2(20, 40), "Hədəf qoymaq üçün xəritəyə toxun", HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
