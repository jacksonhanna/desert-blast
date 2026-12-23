class_name Player
extends CharacterBody2D

signal health_changed(current: float, maximum: float, from_damage: bool)
signal died
signal weapon_changed(weapon: Dictionary)
signal ammo_changed

const SPEED := 120.0
const FRAME_IDS := [4, 5, 6]

var max_hp := 100.0
var hp := 100.0
var dead := false
var weapon: Dictionary = {}
var mag := 0
var reserve := 0
var reload_left := 0.0
var cooldown := 0.0
var hurt_lock := 0.0
var flash := 0.0
var shake := 0.0
var gun_kick := 0.0
var walk_time := 0.0

var body_sprite: Sprite2D
var gun_pivot: Node2D
var gun_sprite: Sprite2D
var muzzle: Marker2D
var cam: Camera2D
var _frames: Array[Texture2D] = []


func _ready() -> void:
	add_to_group("player")
	collision_layer = Layers.PLAYER
	collision_mask = Layers.WORLD
	motion_mode = MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	add_child(shape)

	for id in FRAME_IDS:
		_frames.append(load("res://assets/PNG/Players/Tiles/tile_%04d.png" % id))
	body_sprite = Sprite2D.new()
	body_sprite.texture = _frames[0]
	body_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(body_sprite)

	gun_pivot = Node2D.new()
	add_child(gun_pivot)
	gun_sprite = Sprite2D.new()
	gun_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gun_pivot.add_child(gun_sprite)
	muzzle = Marker2D.new()
	muzzle.position = Vector2(18, 0)
	gun_pivot.add_child(muzzle)

	cam = Camera2D.new()
	cam.anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	cam.drag_horizontal_enabled = false
	cam.drag_vertical_enabled = false
	cam.zoom = Vector2(3, 3)
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = ArenaMap.WIDTH * ArenaMap.TILE
	cam.limit_bottom = ArenaMap.HEIGHT * ArenaMap.TILE
	add_child(cam)
	cam.make_current()

	equip(WeaponDB.starter())
	health_changed.emit(hp, max_hp, false)


func equip(next_weapon: Dictionary) -> void:
	weapon = next_weapon.duplicate()
	gun_sprite.texture = WeaponDB.texture(int(weapon["sprite"]))
	gun_sprite.rotation = deg_to_rad(float(weapon["sprite_rot"]))
	cooldown = 0.16
	reload_left = 0.0
	if weapon["kind"] == "melee":
		mag = 0
		reserve = 0
	else:
		mag = int(weapon["mag"])
		reserve = int(weapon["reserve"])
	weapon_changed.emit(weapon)
	ammo_changed.emit()


func heal(amount: float) -> bool:
	if dead or hp >= max_hp:
		return false
	hp = minf(max_hp, hp + amount)
	health_changed.emit(hp, max_hp, false)
	return true


func add_ammo(amount: int) -> bool:
	if dead or weapon.is_empty() or weapon["kind"] != "gun":
		return false
	var cap := int(weapon["reserve_max"])
	if reserve >= cap:
		return false
	reserve = mini(cap, reserve + amount)
	ammo_changed.emit()
	return true


func hurt(amount: float) -> bool:
	if dead or hurt_lock > 0.0:
		return false
	hp = maxf(0.0, hp - amount * (1.0 - WeaponDB.guard(weapon)))
	hurt_lock = 0.1
	flash = 0.12
	shake = maxf(shake, 4.0)
	Sfx.play("hurt-e", -5.0, true)
	health_changed.emit(hp, max_hp, true)
	if hp <= 0.0:
		dead = true
		died.emit()
	return true


func add_shake(amount: float) -> void:
	shake = maxf(shake, amount)


func _physics_process(delta: float) -> void:
	if dead:
		velocity = Vector2.ZERO
		return
	hurt_lock = maxf(0.0, hurt_lock - delta)
	cooldown = maxf(0.0, cooldown - delta)
	if reload_left > 0.0:
		reload_left = maxf(0.0, reload_left - delta)
		if reload_left <= 0.0:
			_finish_reload()
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = move * SPEED
	move_and_slide()
	var aim := _aim()
	if Input.is_action_just_pressed("reload"):
		_start_reload()
	if Input.is_action_pressed("fire") and cooldown <= 0.0 and reload_left <= 0.0:
		if weapon["kind"] == "melee":
			_attack(aim)
			cooldown = float(weapon["cooldown"])
		elif mag > 0:
			_attack(aim)
			mag -= 1
			cooldown = float(weapon["cooldown"])
			ammo_changed.emit()
			if mag <= 0:
				_start_reload()
		elif reserve > 0:
			_start_reload()
		else:
			Sfx.play("error-a", -6.0, false)
			cooldown = 0.22


func _process(delta: float) -> void:
	var aim := _aim()
	var aiming_left := aim.x < 0.0
	body_sprite.flip_h = aiming_left
	gun_pivot.position = Vector2(-8.0 if aiming_left else 8.0, 1.0)
	gun_pivot.rotation = aim.angle()
	gun_sprite.flip_v = aiming_left
	gun_kick = move_toward(gun_kick, 0.0, delta * 28.0)
	gun_sprite.position = Vector2(2.0 - gun_kick, 0.0)

	if velocity.length() > 12.0 and not dead:
		walk_time += delta * 9.0
		body_sprite.texture = _frames[int(walk_time) % _frames.size()]
		body_sprite.position.y = sin(walk_time * 2.2) * 0.8
	else:
		body_sprite.texture = _frames[0]
		body_sprite.position.y = 0.0

	if flash > 0.0:
		flash -= delta
		body_sprite.modulate = Color(1.6, 0.7, 0.7)
	else:
		body_sprite.modulate = Color.WHITE

	if shake > 0.0:
		cam.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
		shake = move_toward(shake, 0.0, delta * 16.0)
	else:
		cam.offset = Vector2.ZERO


func _aim() -> Vector2:
	var aim := get_global_mouse_position() - global_position
	if aim.length_squared() < 4.0:
		return Vector2.RIGHT
	return aim.normalized()


func _attack(aim: Vector2) -> void:
	if weapon["kind"] == "melee":
		_melee(aim)
		var slash := Swing.new()
		slash.reach = float(weapon["reach"])
		slash.arc = deg_to_rad(float(weapon["arc"]))
		gun_pivot.add_child(slash)
		Sfx.play(str(weapon["sound"]), -4.0, true)
		add_shake(1.6)
		gun_kick = 6.0
		return

	var host := get_tree().get_first_node_in_group("bullets")
	if host == null:
		return
	var pellets := int(weapon["pellets"])
	var spread := deg_to_rad(float(weapon["spread"]))
	for i in pellets:
		var along := 0.0
		if pellets == 1:
			along = randf_range(-0.5, 0.5)
		else:
			along = lerpf(-0.5, 0.5, float(i) / float(pellets - 1))
		var dir := aim.rotated(spread * along)
		var shot := Shot.new()
		shot.direction = dir
		shot.speed = float(weapon["speed"])
		shot.damage = float(weapon["damage"])
		shot.pierce = int(weapon["pierce"])
		shot.lifetime = float(weapon["lifetime"])
		shot.knockback = float(weapon["knockback"])
		shot.projectile = int(weapon["projectile"])
		shot.tint = weapon["tint"]
		shot.hurts_player = false
		host.add_child(shot)
		shot.global_position = muzzle.global_position
		shot.origin = global_position
		shot.use_origin = true
	Sfx.play(str(weapon["sound"]), -8.0, true)
	add_shake(0.55 if pellets < 3 else 1.3)
	gun_kick = 4.0


func _melee(aim: Vector2) -> void:
	var origin := gun_pivot.global_position
	var reach := float(weapon["reach"])
	var half_arc := deg_to_rad(float(weapon["arc"]) * 0.5)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or enemy.dead:
			continue
		var to: Vector2 = enemy.global_position - origin
		if to.length() > reach or to.length_squared() < 0.01:
			continue
		if absf(aim.angle_to(to)) > half_arc:
			continue
		enemy.take_damage(float(weapon["damage"]), aim * float(weapon["knockback"]))


func _start_reload() -> void:
	if weapon.is_empty() or weapon["kind"] != "gun":
		return
	if reload_left > 0.0 or reserve <= 0 or mag >= int(weapon["mag"]):
		return
	reload_left = float(weapon["reload"])
	ammo_changed.emit()


func _finish_reload() -> void:
	if weapon.is_empty() or weapon["kind"] != "gun":
		return
	var need := int(weapon["mag"]) - mag
	var take := mini(need, reserve)
	mag += take
	reserve -= take
	ammo_changed.emit()
