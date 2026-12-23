class_name UIKit
extends RefCounted

const INK := Color("241c33")
const SAND := Color("e6c39a")
const GOLD := Color("f2c14e")
const EMBER := Color("e07a3d")
const PAPER := Color("f4efe6")
const MUTED := Color("cbb8a0")
const PANEL := Color("2a2340")
const EDGE := Color("6b5a8e")


static func flat(bg: Color, border: Color, radius: int = 4, width: int = 3, margin: int = 12) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = margin
	style.content_margin_bottom = margin
	return style


static func label(text: String, size: int, color: Color) -> Label:
	var node := Label.new()
	node.text = text
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_constant_override("outline_size", maxi(2, int(size / 8.0)))
	node.add_theme_color_override("font_outline_color", Color("1a1424"))
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func paint_button(button: Button, font_size: int = 22) -> void:
	button.add_theme_stylebox_override("normal", flat(EMBER, PAPER, 4, 3, 10))
	button.add_theme_stylebox_override("hover", flat(Color("f0a05a"), Color("fff8ea"), 4, 3, 10))
	button.add_theme_stylebox_override("pressed", flat(Color("b85a28"), PAPER, 4, 3, 10))
	button.add_theme_stylebox_override("focus", flat(Color("f0a05a"), GOLD, 4, 4, 10))
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_color_override("font_focus_color", INK)
