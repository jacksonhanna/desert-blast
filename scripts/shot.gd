class_name Shot
extends Node2D

var direction := Vector2.RIGHT
var speed := 300.0
var damage := 1.0
var pierce := 0
var lifetime := 0.5
var knockback := 20.0
var projectile := 33
var tint := Color.WHITE
var hurts_player := false
var origin := Vector2.ZERO
var use_origin := false
var _hits := {}
var _spent := false


func _ready() -> void:
	z_index = 6
	rotation = direction.angle()
	var sprite := Sprite2D.new()
	sprite.texture = WeaponDB.texture(projectile)
	sprite.modulate = tint
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)


func _physics_process(delta: float) -> void:
	if _spent:
		return
	var start := origin if use_origin else global_position
	use_origin = false
	var finish := global_position + direction * speed * delta
	lifetime -= delta
	if _collide_segment(start, finish):
		return
	global_position = finish
	if lifetime <= 0.0:
		_pop()


func _collide_segment(start: Vector2, finish: Vector2) -> bool:
	var travel := finish - start
	var steps := maxi(1, int(ceil(travel.length() / 8.0)))
	var arena := get_tree().get_first_node_in_group("arena") as ArenaMap
	for step in steps + 1:
		var point := start.lerp(finish, float(step) / float(steps))
		if arena and arena.world_blocked(point):
			_pop()
			return true
		if hurts_player:
			var player := get_tree().get_first_node_in_group("player") as Player
			if player and not player.dead and point.distance_to(player.global_position) < 11.0:
				player.hurt(damage)
				_pop()
				return true
			continue
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(enemy) or enemy.dead:
				continue
			var id := enemy.get_instance_id()
			if _hits.has(id):
				continue
			var to_enemy: Vector2 = enemy.global_position - point
			if direction.dot(to_enemy) < -8.0:
				continue
			var radius := 12.0 * float(enemy.kind["scale"])
			if to_enemy.length() > radius:
				continue
			_hits[id] = true
			enemy.take_damage(damage, direction * knockback)
			pierce -= 1
			if pierce < 0:
				_pop()
				return true
	return false


func _pop() -> void:
	if _spent:
		return
	_spent = true
	queue_free()
