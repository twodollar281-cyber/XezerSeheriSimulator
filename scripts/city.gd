extends RefCounted
## Küçələr və binalar. Eyni rəngli qutular MultiMesh ilə birləşdirilir (telefonda sürətli).
const STEP := 38.0
const WALLS := [Color("d9b98a"), Color("c9785a"), Color("e3d6bd"), Color("8fa7a0"), Color("b9b4ab"), Color("d8a24e")]
const SIGNS := ["MARKET", "ÇÖRƏK", "APTEK", "ÇAYXANA", "BƏRBƏR", "KABAB", "KİTAB"]
var root: Node3D
var batches := {}

func build(parent: Node3D, blockers: Array[Rect2]) -> void:
	root = parent
	for i in range(-5, 6):
		_box(Vector3(11, 0.08, 420), Vector3(i * STEP, 0.02, 0), Color("3a3d42"))
		_box(Vector3(420, 0.08, 11), Vector3(0, 0.025, i * STEP), Color("3a3d42"))
	for i in range(-5, 6):
		for k in range(-5, 5):
			for d in range(3):
				var along := k * STEP + 11.0 + d * 8.0
				_box(Vector3(0.18, 0.02, 3.5), Vector3(i * STEP, 0.07, along), Color("e8e4d8"))
				_box(Vector3(3.5, 0.02, 0.18), Vector3(along, 0.075, i * STEP), Color("e8e4d8"))
		for j in range(-5, 6):
			var c := Vector3(i * STEP, 0.08, j * STEP)
			for s in range(-2, 3):
				for side: float in [-7.0, 7.0]:
					_box(Vector3(0.9, 0.02, 2.4), c + Vector3(s * 2.0, 0, side), Color("f1eee4"))
					_box(Vector3(2.4, 0.02, 0.9), c + Vector3(side, 0, s * 2.0), Color("f1eee4"))
	for bx in range(-5, 5):
		for bz in range(-5, 5):
			_block(Vector3((bx + 0.5) * STEP, 0, (bz + 0.5) * STEP), blockers)
	_flush()

func _block(c: Vector3, blockers: Array[Rect2]) -> void:
	_box(Vector3(27, 0.12, 27), c + Vector3(0, 0.06, 0), Color("b8ab98"))
	blockers.append(Rect2(c.x - 11.0, c.z - 11.0, 22.0, 22.0))
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(22, 14, 22)
	shape.shape = box
	body.position = c + Vector3(0, 7, 0)
	body.add_child(shape)
	root.add_child(body)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_building(c + Vector3(sx * 5.5, 0, sz * 5.5), sx, sz)
		_tree(c + Vector3(sx * 12.4, 0, sx * 6.0))
		_box(Vector3(0.16, 5, 0.16), c + Vector3(sx * 12.8, 2.5, -sx * 11.0), Color("2b2f33"))
		_box(Vector3(0.7, 0.2, 0.4), c + Vector3(sx * 12.8, 5.0, -sx * 11.0), Color("fff0b0"))

func _building(p: Vector3, sx: float, sz: float) -> void:
	var floors := randi_range(2, 4)
	var h := floors * 3.2
	var wall: Color = WALLS.pick_random()
	_box(Vector3(10.8, h, 10.8), p + Vector3(0, h * 0.5, 0), wall)
	_box(Vector3(11.1, 0.3, 11.1), p + Vector3(0, h, 0), wall.darkened(0.35))
	if floors < 4:
		var roof := PrismMesh.new()
		_add(roof, Vector3(11.1, 2.0, 11.1), p + Vector3(0, h + 1.1, 0), Color("a8472f"))
	var awning: Color = [Color("b3261e"), Color("1f6f5b"), Color("24507a"), Color("d08a1c")].pick_random()
	for n: Vector3 in [Vector3(sx, 0, 0), Vector3(0, 0, sz)]:
		var t := Vector3(n.z, 0, n.x).abs()
		var face := p + n * 5.43
		_box(t * 8.5 + n.abs() * 0.1 + Vector3(0, 2.2, 0), face + Vector3(0, 1.2, 0), Color("27404c"))
		_box(t * 9.2 + n.abs() * 1.1 + Vector3(0, 0.18, 0), face + n * 0.5 + Vector3(0, 2.6, 0), awning)
		for f in range(1, floors):
			for col in range(-1, 2):
				var w := face + t * (col * 3.2) + Vector3(0, f * 3.2 + 1.6, 0)
				_box(t * 1.7 + n.abs() * 0.08 + Vector3(0, 1.8, 0), w, Color("f2ead8"))
				_box(t * 1.4 + n.abs() * 0.14 + Vector3(0, 1.5, 0), w, Color("34566b"))
		if randf() < 0.35:
			var board := Label3D.new()
			board.text = SIGNS.pick_random()
			board.font_size = 96
			board.pixel_size = 0.008
			board.outline_size = 24
			board.position = face + n * 0.2 + Vector3(0, 3.15, 0)
			board.rotation.y = atan2(n.x, n.z)
			board.visibility_range_end = 70.0
			root.add_child(board)

func _tree(p: Vector3) -> void:
	_box(Vector3(0.35, 2.4, 0.35), p + Vector3(0, 1.2, 0), Color("5b3d27"))
	var crown := SphereMesh.new()
	crown.radial_segments = 8
	crown.rings = 4
	_add(crown, Vector3(2.8, 3.0, 2.8), p + Vector3(0, 3.3, 0), Color("4f7f35"))

func _box(size: Vector3, pos: Vector3, color: Color) -> void:
	_add(BoxMesh.new(), size, pos, color)

func _add(mesh: PrimitiveMesh, size: Vector3, pos: Vector3, color: Color) -> void:
	var key := [mesh.get_class(), color, floori(pos.x / 95.0), floori(pos.z / 95.0)]
	if not batches.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.9
		mesh.material = mat
		batches[key] = {"mesh": mesh, "list": []}
	batches[key]["list"].append(Transform3D(Basis.from_scale(size), pos))

func _flush() -> void:
	for key in batches:
		var list: Array = batches[key]["list"]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = batches[key]["mesh"]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		root.add_child(node)
