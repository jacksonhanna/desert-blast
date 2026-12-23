class_name Enemy
extends CharacterBody2D

signal killed(bounty_value: int, at: Vector2, tex: Texture2D, flipped: bool, kind_id: String)

var kind: Dictionary = {}
var target: Player
var heat := 0.0
var hp := 1.0
var max_hp := 1.0
var speed := 40.0
var touch_damage := 8.0
var bounty := 1
var touch_range := 13.0
var touch_cd := 0.0
var shot_cd := 0.6
var shot_wait := 1.5
var dead := false
var flash := 0.0
var squash := 0.0
var knock := Vector2.ZERO
var walk_time := 0.0
var sprite: Sprite2D
var _frames: Array[Texture2D] = []
var _strafe := 1.0
var _arena: ArenaMap
var _sight := true
var _sight_timer := 0.0


func configure(next_kind: Dictionary, next_target: Node2D, heat_value: float) -> void:
	kind = next_kind
	target = next_target
	heat = heat_value
	var hp_scale := 1.0 + heat * 0.13
	var speed_scale := minf(1.0 + heat * 0.03, 1.22)
	max_hp = float(kind["hp"]) * hp_scale
	hp = max_hp
	speed = float(kind["speed"]) * speed_scale
	touch_damage = float(kind["touch"]) * (1.0 + heat * 0.07)
	bounty = int(kind["bounty"])
	touch_range = float(kind["touch_range"])
	shot_wait = float(kind["shot_cd"]) / minf(1.0 + heat * 0.05, 1.45)
	shot_cd = randf_range(0.2, shot_wait)
	_strafe = 1.0 if randf() < 0.5 else -1.0


func _ready() -> void:
	if kind.is_empty():
		queue_free()
		return
	add_to_group("enemies")
	_arena = get_tree().get_first_node_in_group("arena") as ArenaMap
	_sight_timer = randf() * 0.15
	collision_layer = Layers.ENEMY
	collision_mask = Layers.WORLD
	motion_mode = MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.5 * float(kind["scale"])
	shape.shape = circle
	add_child(shape)
	for id in kind["frames"]:
		_frames.append(EnemyDB.texture(int(id)))
	sprite = Sprite2D.new()
	sprite.texture = _frames[0]
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * float(kind["scale"])
	add_child(sprite)


func take_damage(amount: float, knock_vec: Vector2) -> void:
	if dead:
		return
	hp -= amount
	knock = knock_vec
	flash = 0.08
	squash = 1.0
	queue_redraw()
	if hp <= 0.0:
		_die()


func _physics_process(delta: float) -> void:
	if dead or kind.is_empty():
		return
	touch_cd = maxf(0.0, touch_cd - delta)
	shot_cd = maxf(0.0, shot_cd - delta)
	knock = knock.move_toward(Vector2.ZERO, 520.0 * delta)
	var steer := Vector2.ZERO
	if is_instance_valid(target) and not target.dead:
		var to: Vector2 = target.global_position - global_position
		var dist := to.length()
		var dir := to / dist if dist > 0.01 else Vector2.RIGHT
		_sight_timer -= delta
		if _sight_timer <= 0.0:
			_sight_timer = 0.15
			_sight = _arena == null or _arena.clear_line(global_position, target.global_position, 7.0 * float(kind["scale"]))
		if not _sight:
			var path := _arena.flow_dir(global_position)
			steer = path if path != Vector2.ZERO else dir
		elif bool(kind["ranged"]):
			if dist < 72.0:
				steer = -dir
			elif dist < 148.0:
				steer = Vector2(-dir.y, dir.x) * _strafe * 0.55
				if shot_cd <= 0.0:
					_shoot(dir)
					shot_cd = shot_wait
			else:
				steer = dir
		else:
			steer = dir
		if dist < touch_range and touch_cd <= 0.0:
			if target.hurt(touch_damage):
				touch_cd = 0.72
	steer += _separation()
	velocity = steer.limit_length(1.0) * speed + knock
	move_and_slide()


func _process(delta: float) -> void:
	if sprite == null:
		return
	if is_instance_valid(target):
		sprite.flip_h = target.global_position.x < global_position.x
	if velocity.length() > 8.0:
		walk_time += delta * 8.0
		sprite.texture = _frames[int(walk_time) % _frames.size()]
	elif not _frames.is_empty():
		sprite.texture = _frames[0]
	squash = move_toward(squash, 0.0, delta * 6.0)
	var stretch := 1.0 + squash * 0.22
	var base := float(kind["scale"]) if not kind.is_empty() else 1.0
	sprite.scale = Vector2(base * stretch, base * (2.0 - stretch))
	if flash > 0.0:
		flash -= delta
		sprite.modulate = Color(2.4, 2.4, 2.4)
	else:
		sprite.modulate = Color.WHITE
	queue_redraw()


func _draw() -> void:
	if dead or hp >= max_hp - 0.1:
		return
	var width := 16.0 * float(kind.get("scale", 1.0))
	var ratio := clampf(hp / max_hp, 0.0, 1.0)
	draw_rect(Rect2(-width * 0.5, -18, width, 3), Color(0.08, 0.05, 0.1, 0.85))
	draw_rect(Rect2(-width * 0.5, -18, width * ratio, 3), Color("e25b3a"))


func _shoot(dir: Vector2) -> void:
	var host := get_tree().get_first_node_in_group("bullets")
	if host == null:
		return
	var spread := deg_to_rad(randf_range(-8.0, 8.0))
	var shot := Shot.new()
	shot.direction = dir.rotated(spread)
	shot.speed = 165.0
	shot.damage = 10.0 * (1.0 + heat * 0.06)
	shot.pierce = 0
	shot.lifetime = 1.6
	shot.knockback = 0.0
	shot.projectile = 23
	shot.tint = Color("7dcea0")
	shot.hurts_player = true
	host.add_child(shot)
	shot.global_position = global_position + dir * 12.0
	shot.origin = global_position
	shot.use_origin = true
	Sfx.play("shoot-b", -12.0, true)


func _separation() -> Vector2:
	var push := Vector2.ZERO
	for other in get_tree().get_nodes_in_group("enemies"):
		if other == self or not is_instance_valid(other):
			continue
		var off: Vector2 = global_position - other.global_position
		var dist := off.length()
		if dist > 0.1 and dist < 16.0:
			push += off / dist * (16.0 - dist)
	return push * 0.45


func _die() -> void:
	if dead:
		return
	dead = true
	var tex: Texture2D = sprite.texture if sprite else null
	var flipped := sprite.flip_h if sprite else false
	Sfx.play(str(kind["death_sound"]), -6.0, true)
	killed.emit(bounty, global_position, tex, flipped, str(kind["id"]))
	queue_free()
