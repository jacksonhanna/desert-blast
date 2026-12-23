class_name Pickup
extends Node2D

const AMMO_TILE := 58
const HEALTH_TILE := 76

var kind := "ammo"
var amount := 8
var life := 26.0
var _bob := 0.0
var _base_y := 0.0
var _placed := false


func configure(next_kind: String, next_amount: int) -> void:
	kind = next_kind
	amount = next_amount


func _ready() -> void:
	z_index = 4
	var sprite := Sprite2D.new()
	var index := HEALTH_TILE if kind == "health" else AMMO_TILE
	sprite.texture = load("res://assets/PNG/Interface/Tiles/tile_%04d.png" % index)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)


func _process(delta: float) -> void:
	if not _placed:
		_base_y = position.y
		_placed = true
	_bob += delta
	position.y = _base_y + sin(_bob * 5.0) * 2.2
	life -= delta
	modulate.a = 1.0 if life > 2.5 else clampf(life / 2.5, 0.0, 1.0)
	if life <= 0.0:
		queue_free()
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.dead:
		return
	if global_position.distance_to(player.global_position) > 18.0:
		return
	if kind == "health":
		if not player.heal(float(amount)):
			return
		Sfx.play("coin-b", -4.0, false)
	else:
		if not player.add_ammo(amount):
			return
		Sfx.play("coin-a", -4.0, false)
	queue_free()
