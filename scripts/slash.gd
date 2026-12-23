class_name Swing
extends Node2D

var reach := 30.0
var arc := 1.0
var life := 0.12
var max_life := 0.12


func _process(delta: float) -> void:
	life -= delta
	queue_redraw()
	if life <= 0.0:
		queue_free()


func _draw() -> void:
	var alpha := clampf(life / max_life, 0.0, 1.0)
	draw_arc(Vector2.ZERO, reach, -arc * 0.5, arc * 0.5, 12, Color(1, 0.86, 0.45, alpha), 2.0, true)
