class_name ArenaMap
extends Node2D

const TILE := 16
const WIDTH := 120
const HEIGHT := 84

var blocked := PackedByteArray()
var ground: Node2D


func _ready() -> void:
	add_to_group("arena")
	z_index = -5
	blocked.resize(WIDTH * HEIGHT)
	ground = Node2D.new()
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.z_index = -1
	add_child(ground)
	_paint_floor()
	_paint_oasis()
	_paint_cover()
	_paint_wilds()
	_paint_border()
	_build_walls()


func player_spawn() -> Vector2:
	return _center(WIDTH / 2, HEIGHT / 2)


func world_blocked(pos: Vector2) -> bool:
	return cell_blocked(int(floor(pos.x / TILE)), int(floor(pos.y / TILE)))


func cell_blocked(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= WIDTH or y >= HEIGHT:
		return true
	return blocked[y * WIDTH + x] != 0


func spawn_point(rng: RandomNumberGenerator, away: Vector2) -> Vector2:
	var ring: Array[Vector2] = []
	var far: Array[Vector2] = []
	for y in range(2, HEIGHT - 2, 2):
		for x in range(2, WIDTH - 2, 2):
			if blocked[y * WIDTH + x] != 0:
				continue
			var point := _center(x, y)
			var distance := point.distance_to(away)
			if distance < 220.0:
				continue
			far.append(point)
			if distance >= 260.0 and distance <= 540.0:
				ring.append(point)
	var pool: Array[Vector2] = ring if not ring.is_empty() else far
	if pool.is_empty():
		return _center(WIDTH / 2, 4)
	return pool[rng.randi() % pool.size()]


func _paint_floor() -> void:
	var sands := [64, 64, 64, 64, 64, 55, 56, 73]
	var rng := RandomNumberGenerator.new()
	rng.seed = 23023
	for y in HEIGHT:
		for x in WIDTH:
			_stamp(x, y, sands[rng.randi() % sands.size()], false)


func _paint_oasis() -> void:
	var ox := WIDTH / 2 - 25
	var oy := HEIGHT / 2 - 18
	for y in range(30, 34):
		for x in range(4, 10):
			var tile := 95 if (x + y) % 2 == 0 else 96
			_stamp(x + ox, y + oy, tile, false)


func _paint_cover() -> void:
	var ox := WIDTH / 2 - 25
	var oy := HEIGHT / 2 - 18
	var walls: Array[Rect2i] = [
		Rect2i(7, 8, 9, 1),
		Rect2i(18, 8, 8, 1),
		Rect2i(7, 9, 1, 5),
		Rect2i(34, 6, 1, 9),
		Rect2i(34, 17, 1, 8),
		Rect2i(14, 24, 8, 1),
		Rect2i(26, 24, 8, 1),
		Rect2i(14, 25, 1, 4),
		Rect2i(33, 25, 1, 4),
		Rect2i(42, 12, 5, 1),
		Rect2i(42, 20, 5, 1),
	]
	for rect in walls:
		for y in range(rect.position.y, rect.position.y + rect.size.y):
			for x in range(rect.position.x, rect.position.x + rect.size.x):
				_stamp(x + ox, y + oy, 1, true)
	var boulders: Array[Vector2i] = [
		Vector2i(11, 15), Vector2i(21, 14), Vector2i(28, 11), Vector2i(16, 19),
		Vector2i(30, 20), Vector2i(23, 28), Vector2i(10, 21), Vector2i(39, 16),
		Vector2i(37, 27), Vector2i(45, 22),
	]
	for i in boulders.size():
		var cell: Vector2i = boulders[i]
		_stamp(cell.x + ox, cell.y + oy, 58 if i % 2 == 0 else 76, true)
	var cacti: Array[Vector2i] = [
		Vector2i(44, 8), Vector2i(45, 15), Vector2i(41, 24), Vector2i(46, 28),
		Vector2i(11, 12), Vector2i(15, 28), Vector2i(27, 10), Vector2i(8, 20),
		Vector2i(19, 28), Vector2i(40, 9),
	]
	for cell in cacti:
		_stamp(cell.x + ox, cell.y + oy, 63, true)
	for top in [Vector2i(43, 10), Vector2i(9, 14), Vector2i(37, 21), Vector2i(21, 21)]:
		var tx: int = top.x + ox
		var ty: int = top.y + oy
		if _protected(tx, ty) or _protected(tx, ty + 1):
			continue
		_stamp(tx, ty, 62, true)
		_stamp(tx, ty + 1, 80, true)
	for skull in [Vector2i(18, 16), Vector2i(30, 22), Vector2i(12, 26)]:
		var sx: int = skull.x + ox
		var sy: int = skull.y + oy
		if cell_blocked(sx, sy):
			continue
		_stamp(sx, sy, 59, false)


func _paint_wilds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var cx := WIDTH / 2
	var cy := HEIGHT / 2
	for _n in 48:
		var x := rng.randi_range(3, WIDTH - 8)
		var y := rng.randi_range(3, HEIGHT - 6)
		if maxi(absi(x - cx), absi(y - cy)) < 20:
			continue
		var roll := rng.randi() % 5
		if roll == 0:
			var length := rng.randi_range(4, 7)
			var horizontal := rng.randf() < 0.55
			var gap := rng.randi_range(1, length - 2)
			for i in length:
				if i == gap:
					continue
				var wx := x + (i if horizontal else 0)
				var wy := y + (0 if horizontal else i)
				_stamp(wx, wy, 1, true)
		elif roll == 1:
			_stamp(x, y, 58 if rng.randf() < 0.5 else 76, true)
		elif roll == 2:
			_stamp(x, y, 63, true)
		elif roll == 3:
			_stamp(x, y, 62, true)
			_stamp(x, y + 1, 80, true)
		elif not cell_blocked(x, y):
			_stamp(x, y, 59, false)
	for _blob in 3:
		var ox := rng.randi_range(6, WIDTH - 12)
		var oy := rng.randi_range(6, HEIGHT - 10)
		if maxi(absi(ox - cx), absi(oy - cy)) < 16:
			continue
		var w := rng.randi_range(4, 7)
		var h := rng.randi_range(3, 5)
		for yy in h:
			for xx in w:
				if rng.randf() < 0.15:
					continue
				var tile := 95 if (xx + yy) % 2 == 0 else 96
				_stamp(ox + xx, oy + yy, tile, false)


func _paint_border() -> void:
	for x in WIDTH:
		_force(x, 0, 18, true)
		_force(x, HEIGHT - 1, 18, true)
	for y in HEIGHT:
		_force(0, y, 18, true)
		_force(WIDTH - 1, y, 18, true)


func _build_walls() -> void:
	for y in HEIGHT:
		var x := 0
		while x < WIDTH:
			if blocked[y * WIDTH + x] == 0:
				x += 1
				continue
			var start := x
			while x < WIDTH and blocked[y * WIDTH + x] != 0:
				x += 1
			var body := StaticBody2D.new()
			body.collision_layer = Layers.WORLD
			body.collision_mask = 0
			body.position = Vector2(start * TILE, y * TILE)
			var shape := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = Vector2((x - start) * TILE, TILE)
			shape.shape = rect
			shape.position = rect.size * 0.5
			body.add_child(shape)
			add_child(body)


func _stamp(x: int, y: int, index: int, block: bool) -> void:
	if x < 0 or y < 0 or x >= WIDTH or y >= HEIGHT:
		return
	if block and _protected(x, y):
		return
	_force(x, y, index, block)


func _force(x: int, y: int, index: int, block: bool) -> void:
	if x < 0 or y < 0 or x >= WIDTH or y >= HEIGHT:
		return
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/PNG/Tiles/Tiles/tile_%04d.png" % index)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = false
	sprite.position = Vector2(x * TILE, y * TILE)
	ground.add_child(sprite)
	if block:
		blocked[y * WIDTH + x] = 1


func _protected(x: int, y: int) -> bool:
	return maxi(absi(x - WIDTH / 2), absi(y - HEIGHT / 2)) <= 4


func _center(x: int, y: int) -> Vector2:
	return Vector2((x + 0.5) * TILE, (y + 0.5) * TILE)
