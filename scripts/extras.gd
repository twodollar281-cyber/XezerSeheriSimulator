extends Node3D
## Dükanların içi, satıcılar, alış-veriş və səslər.
const MARKET := Vector3(6.8, 0, 19)
const PIZZA := Vector3(-6.8, 0, -19)
const ROOMS := [Vector3(600, 0, 0), Vector3(700, 0, 0)]
var game: Node3D
var inside := -1
var engine: AudioStreamPlayer
var coin: AudioStreamPlayer

func _ready() -> void:
	_door(MARKET, 1.0, "MARKET", Color("1f9e55"))
	_door(PIZZA, -1.0, "PİZZA", Color("c93a1c"))
	_room(0, Color("e8e4da"), Color("d9d2c0"))
	_room(1, Color("b5543a"), Color("e9d9b0"))
	for row: float in [-3.5, 3.5]:
		for level in 3:
			_box(ROOMS[0] + Vector3(row, 0.4 + level * 0.6, 0), Vector3(1.0, 0.08, 6), Color("f4f4f4"))
			for n in 12:
				_box(ROOMS[0] + Vector3(row, 0.65 + level * 0.6, -2.75 + n * 0.5), Vector3(0.6, 0.4, 0.3), Color.from_hsv(randf(), 0.75, 0.85))
	for n in 4:
		_box(ROOMS[1] + Vector3(-1.8 + n * 1.2, 1.1, -3.6), Vector3(0.8, 0.08, 0.8), Color("e8a83a"))
	for x: float in [-3.5, 3.5]:
		for z: float in [-0.5, 2.5]:
			_box(ROOMS[1] + Vector3(x, 0.75, z), Vector3(1.6, 0.1, 1.2), Color("7a4a28"))
			_box(ROOMS[1] + Vector3(x, 0.35, z), Vector3(0.2, 0.7, 0.2), Color("3a2a1c"))
	engine = _sound(70.0, 0.2, true)
	coin = _sound(1200.0, 0.15, false)

func _box(at: Vector3, dim: Vector3, color: Color, solid := false) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dim
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	add_child(node)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = dim
		shape.shape = box
		body.add_child(shape)
		node.add_child(body)

func _door(at: Vector3, side: float, title: String, color: Color) -> void:
	_box(at + Vector3(side * 1.15, 1.3, 0), Vector3(0.15, 2.6, 2.2), color)
	var label := Label3D.new()
	label.text = title
	label.font_size = 160
	label.pixel_size = 0.008
	label.outline_size = 32
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = at + Vector3(0, 3.6, 0)
	add_child(label)

func _room(i: int, wall: Color, ground: Color) -> void:
	var o: Vector3 = ROOMS[i]
	_box(o + Vector3(0, -0.1, 0), Vector3(12, 0.2, 12), ground, true)
	_box(o + Vector3(0, 1.3, -6), Vector3(12, 2.6, 0.2), wall, true)
	_box(o + Vector3(0, 0.2, 6), Vector3(12, 0.4, 0.2), wall)
	var stop := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(12, 3, 0.2)
	shape.shape = box
	stop.position = o + Vector3(0, 1.5, 6.2)
	stop.add_child(shape)
	add_child(stop)
	for x: float in [-6.0, 6.0]:
		_box(o + Vector3(x, 1.3, 0), Vector3(0.2, 2.6, 12), wall, true)
	_box(o + Vector3(0, 0.55, -3.5), Vector3(5, 1.1, 1), Color("8a5a34"), true)
	_box(o + Vector3(0, 1.2, -4.6), Vector3(0.6, 0.9, 0.35), Color("f1efe8"))
	_box(o + Vector3(0, 1.85, -4.6), Vector3(0.4, 0.4, 0.4), Color("c48a62"))

func map_pos() -> Vector3:
	if inside < 0:
		return game.player.global_position
	return MARKET if inside == 0 else PIZZA

func prompt() -> String:
	var p: Vector3 = game.player.global_position
	if game.player.driving:
		return "DÜŞ"
	if inside >= 0:
		var local: Vector3 = p - ROOMS[inside]
		if local.z < -1.5: return "DANIŞ"
		return "ÇIX" if local.z > 3.0 else "..."
	if p.distance_to(MARKET) < 3.0 or p.distance_to(PIZZA) < 3.0:
		return "GİR"
	return "MİN"

func interact() -> bool:
	var action := prompt()
	if action == "GİR":
		inside = 0 if game.player.global_position.distance_to(MARKET) < 3.0 else 1
		game.player.global_position = ROOMS[inside] + Vector3(0, 0.1, 4)
		game.player.camera_yaw = 0.0
	elif action == "ÇIX":
		game.player.global_position = map_pos() + Vector3(0, 0.15, 0)
		inside = -1
	elif action == "DANIŞ":
		if inside == 0: _market()
		else: _pizza()
	return action in ["GİR", "ÇIX", "DANIŞ", "..."]

func _market() -> void:
	var list := []
	for item in [["Sandviç", 15, 45, 0], ["Su", 2, 0, 35], ["Kola", 6, 5, 25], ["Alma", 5, 20, 10]]:
		list.append(["%s · %d AZN" % [item[0], item[1]], _buy.bind(item)])
	game.menu.open("Market — xoş gəldin! Nə alacaqsan? (%d AZN)" % game.money, list)

func _buy(item: Array) -> void:
	if game.money < item[1]:
		game.view.say("Pul çatmır")
	else:
		game.money -= item[1]
		game.hunger = minf(100.0, game.hunger + item[2])
		game.water = minf(100.0, game.water + item[3])
		game.view.say("%s alındı" % item[0])
		coin.play()
	_market()

func _pizza() -> void:
	if game.has_pizza:
		game.menu.open("Usta: Paket səndədir, tez apar, soyumasın!", [])
	else:
		game.menu.open("Usta: Bir sifariş var, 60 AZN. Götürürsən?", [
			["İşə başla", game.start_job],
			["Biraz söhbət edək", func(): game.menu.open("Usta: Bu şəhərdə motosikleti yaxşı sürən ac qalmaz.", [])]])

func _sound(freq: float, length: float, loop: bool) -> AudioStreamPlayer:
	var rate := 22050
	var count := int(rate * length)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / rate
		var v := (fmod(t * freq, 1.0) - 0.5) * 0.25 if loop else sin(TAU * freq * t) * 0.4 * (1.0 - t / length)
		data.encode_s16(i * 2, int(v * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = count
	var audio := AudioStreamPlayer.new()
	audio.stream = wav
	add_child(audio)
	return audio

func _process(_delta: float) -> void:
	if game.player.driving:
		engine.pitch_scale = 1.0 + absf(game.player.car_speed) / 12.0
		if not engine.playing: engine.play()
	else:
		engine.stop()
