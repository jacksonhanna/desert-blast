class_name FloatText
extends Node2D

var text := ""
var life := 0.7


func _ready() -> void:
	z_index = 8


func _process(delta: float) -> void:
	position.y -= 26.0 * delta
	life -= delta
	modulate.a = clampf(life / 0.25, 0.0, 1.0)
	queue_redraw()
	if life <= 0.0:
		queue_free()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	if font == null:
		return
	var pos := Vector2(-8, 0)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 3, Color("1a1424"))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("f2c14e"))
