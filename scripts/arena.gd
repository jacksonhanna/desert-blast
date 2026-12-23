class_name ArenaMap
extends Node2D

const TILE := 16
const WIDTH := 120
const HEIGHT := 84
const LAYOUT_SEED := 4417
const CLEAR_RADIUS := 8

const SAND := 64
# Plateau pieces by band (top edge, body, grass ledge, cliff face, cliff base), each left/middle/right.
const PURPLE_MESA: Array[int] = [0, 1, 2, 18, 19, 20, 36, 37, 38, 54, 55, 56, 72, 73, 74]
const TEAL_MESA: Array[int] = [5, 6, 7, 23, 24, 25, 41, 42, 43, 54, 55, 56, 72, 73, 74]
# Ground patches as 3x3 slices, plus an interior variant.
const PURPLE_PATCH: Array[int] = [90, 91, 92, 108, 109, 110, 126, 127, 128, 129]
const TEAL_PATCH: Array[int] = [95, 96, 97, 113, 114, 115, 131, 132, 133, 134]
const DIRT_PATCH: Array[int] = [154, 155, 156, 172, 173, 174, 190, 191, 192, 193]

enum Zone { SAND, MESA, PURPLE, TEAL, DIRT }

var blocked := PackedByteArray()
var zone := PackedByteArray()
var base := PackedInt32Array()
var deco := PackedInt32Array()
var flow := PackedInt32Array()
var ground: Node2D
var _flow_cell := Vector2i(-999, -999)
var _queue := PackedInt32Array()
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("arena")
	z_index = -5
	var size := WIDTH * HEIGHT
	blocked.resize(size)
	zone.resize(size)
	base.resize(size)
	base.fill(SAND)
	deco.resize(size)
	deco.fill(-1)
	flow.resize(size)
	flow.fill(-1)
	_queue.resize(size)
	_rng.seed = LAYOUT_SEED
	_paint_border()
	_paint_mesas()
	_paint_patches()
	_paint_decor()
	_render()
	_build_walls()


func player_spawn() -> Vector2:
	return _center(WIDTH / 2, HEIGHT / 2)


func cell_of(pos: Vector2) -> Vector2i:
	return Vector2i(int(floor(pos.x / TILE)), int(floor(pos.y / TILE)))


func world_blocked(pos: Vector2) -> bool:
	return cell_blocked(int(floor(pos.x / TILE)), int(floor(pos.y / TILE)))


func cell_blocked(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= WIDTH or y >= HEIGHT:
		return true
	return blocked[y * WIDTH + x] != 0


func clear_line(from: Vector2, to: Vector2, radius: float) -> bool:
	var delta := to - from
	var length := delta.length()
	if length < 1.0:
		return true
	var side := Vector2(-delta.y, delta.x) / length * radius
	var steps := int(ceil(length / 6.0))
	for step in steps + 1:
		var point := from + delta * (float(step) / float(steps))
		if world_blocked(point) or world_blocked(point + side) or world_blocked(point - side):
			return false
	return true


func update_flow(target: Vector2) -> void:
	var cell := cell_of(target)
	if cell == _flow_cell or cell_blocked(cell.x, cell.y):
		return
	_flow_cell = cell
	flow.fill(-1)
	var start := cell.y * WIDTH + cell.x
	flow[start] = 0
	_queue[0] = start
	var head := 0
	var tail := 1
	while head < tail:
		var index := _queue[head]
		head += 1
		var next_distance := flow[index] + 1
		for neighbor in [index - 1, index + 1, index - WIDTH, index + WIDTH]:
			if blocked[neighbor] != 0 or flow[neighbor] >= 0:
				continue
			flow[neighbor] = next_distance
			_queue[tail] = neighbor
			tail += 1


func flow_dir(pos: Vector2) -> Vector2:
	var cell := cell_of(pos)
	if cell.x <= 0 or cell.y <= 0 or cell.x >= WIDTH - 1 or cell.y >= HEIGHT - 1:
		return Vector2.ZERO
	var here := flow[cell.y * WIDTH + cell.x]
	var best := here if here >= 0 else 1 << 30
	var pick := Vector2i(-1, -1)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			var nx := cell.x + dx
			var ny := cell.y + dy
			if cell_blocked(nx, ny):
				continue
			var diagonal := dx != 0 and dy != 0
			if diagonal and (cell_blocked(cell.x + dx, cell.y) or cell_blocked(cell.x, cell.y + dy)):
				continue
			var value := flow[ny * WIDTH + nx]
			if value < 0:
				continue
			if value < best or (value == best and diagonal and pick != Vector2i(-1, -1)):
				best = value
				pick = Vector2i(nx, ny)
	if pick.x < 0:
		return Vector2.ZERO
	return (_center(pick.x, pick.y) - pos).normalized()


func spawn_point(rng: RandomNumberGenerator, away: Vector2) -> Vector2:
	var ring: Array[Vector2] = []
	var far: Array[Vector2] = []
	for y in range(2, HEIGHT - 2, 2):
		for x in range(2, WIDTH - 2, 2):
			var index := y * WIDTH + x
			if blocked[index] != 0 or flow[index] < 0:
				continue
			var point := _center(x, y)
			var distance := point.distance_to(away)
			if distance < 220.0:
				continue
			far.append(point)
			if distance <= 540.0:
				ring.append(point)
	var pool: Array[Vector2] = ring if not ring.is_empty() else far
	if pool.is_empty():
		return _center(WIDTH / 2, 6)
	return pool[rng.randi() % pool.size()]


func _paint_border() -> void:
	for y in HEIGHT:
		for x in WIDTH:
			var tile := -1
			if y <= 3:
				tile = [19, 37, 55, 73][y]
			elif y >= HEIGHT - 2:
				tile = 1 if y == HEIGHT - 2 and x > 1 and x < WIDTH - 2 else 19
			elif x <= 1:
				tile = 20 if x == 1 else 19
			elif x >= WIDTH - 2:
				tile = 18 if x == WIDTH - 2 else 19
			if tile >= 0:
				_put(x, y, tile, Zone.MESA, true)


func _paint_mesas() -> void:
	var cx := WIDTH / 2
	var cy := HEIGHT / 2
	var fixed: Array[Rect2i] = [
		Rect2i(cx - 17, cy - 13, 7, 5),
		Rect2i(cx + 11, cy - 12, 6, 6),
		Rect2i(cx - 16, cy + 9, 5, 5),
		Rect2i(cx + 12, cy + 8, 8, 5),
		Rect2i(cx - 3, cy - 19, 6, 5),
		Rect2i(cx - 2, cy + 14, 5, 5),
	]
	for i in fixed.size():
		_try_mesa(fixed[i], i % 3 == 1)
	var placed := 0
	for _attempt in 600:
		if placed >= 34:
			break
		var w := _rng.randi_range(3, 9)
		var h := _rng.randi_range(5, 8)
		var rect := Rect2i(_rng.randi_range(5, WIDTH - w - 5), _rng.randi_range(7, HEIGHT - h - 5), w, h)
		if _try_mesa(rect, _rng.randf() < 0.3):
			placed += 1


func _try_mesa(rect: Rect2i, teal: bool) -> bool:
	if not _area_is(rect.grow(3), [Zone.SAND]) or _touches_clear(rect.grow(2)):
		return false
	var set := TEAL_MESA if teal else PURPLE_MESA
	for row in rect.size.y:
		var band := 1
		if row == 0:
			band = 0
		elif row == rect.size.y - 3:
			band = 2
		elif row == rect.size.y - 2:
			band = 3
		elif row == rect.size.y - 1:
			band = 4
		for col in rect.size.x:
			var side := 1
			if col == 0:
				side = 0
			elif col == rect.size.x - 1:
				side = 2
			_put(rect.position.x + col, rect.position.y + row, set[band * 3 + side], Zone.MESA, true)
	return true


func _paint_patches() -> void:
	var kinds := [
		{"zone": Zone.TEAL, "tiles": TEAL_PATCH, "count": 7},
		{"zone": Zone.PURPLE, "tiles": PURPLE_PATCH, "count": 10},
		{"zone": Zone.DIRT, "tiles": DIRT_PATCH, "count": 16},
	]
	for entry in kinds:
		var placed := 0
		for _attempt in 400:
			if placed >= int(entry["count"]):
				break
			var w := _rng.randi_range(3, 9)
			var h := _rng.randi_range(3, 6)
			var rect := Rect2i(_rng.randi_range(3, WIDTH - w - 3), _rng.randi_range(5, HEIGHT - h - 3), w, h)
			if not _area_is(rect.grow(1), [Zone.SAND]):
				continue
			_patch(rect, entry["tiles"], int(entry["zone"]))
			placed += 1


func _patch(rect: Rect2i, tiles: Array[int], patch_zone: int) -> void:
	for row in rect.size.y:
		var band := 1
		if row == 0:
			band = 0
		elif row == rect.size.y - 1:
			band = 2
		for col in rect.size.x:
			var side := 1
			if col == 0:
				side = 0
			elif col == rect.size.x - 1:
				side = 2
			var tile := tiles[band * 3 + side]
			if band == 1 and side == 1 and _rng.randf() < 0.07:
				tile = tiles[9]
			_put(rect.position.x + col, rect.position.y + row, tile, patch_zone, false)


func _paint_decor() -> void:
	for y in range(5, HEIGHT - 3):
		for x in range(3, WIDTH - 3):
			var index := y * WIDTH + x
			var here := zone[index]
			var roll := _rng.randf()
			if here == Zone.SAND:
				if roll < 0.016:
					_blocker(x, y, 63 if _rng.randf() < 0.6 else 81)
				elif roll < 0.026:
					_blocker(x, y, 58 if _rng.randf() < 0.5 else 76)
				elif roll < 0.032 and not _touches_clear(Rect2i(x, y, 1, 1)):
					deco[index] = 82 if _rng.randf() < 0.5 else 83
			elif here == Zone.TEAL and _interior(x, y):
				if roll < 0.12:
					_blocker(x, y, 62 if _rng.randf() < 0.5 else 80)
				elif roll < 0.2:
					deco[index] = 44
			elif here == Zone.PURPLE and _interior(x, y):
				if roll < 0.05:
					_blocker(x, y, 75)
				elif roll < 0.13:
					deco[index] = 39
	for _attempt in 60:
		var x := _rng.randi_range(6, WIDTH - 8)
		var y := _rng.randi_range(8, HEIGHT - 6)
		var rect := Rect2i(x, y, 2, 2)
		if not _area_is(rect.grow(2), [Zone.SAND]) or _touches_clear(rect.grow(1)) or _any_blocked(rect.grow(2)):
			continue
		var bones := [66, 67, 84, 85]
		for i in 4:
			var cell := Vector2i(x + i % 2, y + int(i / 2.0))
			deco[cell.y * WIDTH + cell.x] = bones[i]
			blocked[cell.y * WIDTH + cell.x] = 1


func _blocker(x: int, y: int, tile: int) -> void:
	var rect := Rect2i(x, y, 1, 1)
	if _touches_clear(rect) or _any_blocked(rect.grow(2)):
		return
	deco[y * WIDTH + x] = tile
	blocked[y * WIDTH + x] = 1


func _interior(x: int, y: int) -> bool:
	var here := zone[y * WIDTH + x]
	return zone[y * WIDTH + x - 1] == here and zone[y * WIDTH + x + 1] == here \
		and zone[(y - 1) * WIDTH + x] == here and zone[(y + 1) * WIDTH + x] == here


func _area_is(rect: Rect2i, allowed: Array) -> bool:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if x < 0 or y < 0 or x >= WIDTH or y >= HEIGHT:
				return false
			if not allowed.has(zone[y * WIDTH + x]):
				return false
	return true


func _any_blocked(rect: Rect2i) -> bool:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if cell_blocked(x, y):
				return true
	return false


func _touches_clear(rect: Rect2i) -> bool:
	var clear := Rect2i(WIDTH / 2 - CLEAR_RADIUS, HEIGHT / 2 - CLEAR_RADIUS, CLEAR_RADIUS * 2 + 1, CLEAR_RADIUS * 2 + 1)
	return clear.intersects(rect)


func _put(x: int, y: int, tile: int, cell_zone: int, block: bool) -> void:
	var index := y * WIDTH + x
	base[index] = tile
	zone[index] = cell_zone
	blocked[index] = 1 if block else 0


func _render() -> void:
	ground = Node2D.new()
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.z_index = -1
	add_child(ground)
	var textures := {}
	for y in HEIGHT:
		for x in WIDTH:
			var index := y * WIDTH + x
			_sprite(textures, base[index], x, y)
			if deco[index] >= 0:
				_sprite(textures, deco[index], x, y)


func _sprite(textures: Dictionary, tile: int, x: int, y: int) -> void:
	if not textures.has(tile):
		textures[tile] = load("res://assets/PNG/Tiles/Tiles/tile_%04d.png" % tile)
	var sprite := Sprite2D.new()
	sprite.texture = textures[tile]
	sprite.centered = false
	sprite.position = Vector2(x * TILE, y * TILE)
	ground.add_child(sprite)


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


func _center(x: int, y: int) -> Vector2:
	return Vector2((x + 0.5) * TILE, (y + 0.5) * TILE)
