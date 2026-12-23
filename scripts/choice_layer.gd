class_name ChoiceLayer
extends CanvasLayer

signal picked(index: int)

var _cards: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	visible = false


func show_cards(cards: Array, current: Dictionary) -> void:
	_cards = cards
	while get_child_count() > 0:
		get_child(0).free()
	visible = true

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.08, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)

	column.add_child(UIKit.label("TRADE YOUR GUN", 36, UIKit.GOLD))
	var rule := UIKit.label("Pick one. It replaces the weapon you are holding.", 16, UIKit.PAPER)
	column.add_child(rule)
	var dropping := UIKit.label("Dropping  %s" % str(current.get("name", "")), 14, UIKit.MUTED)
	column.add_child(dropping)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)

	for i in cards.size():
		row.add_child(_card(cards[i], i))

	column.add_child(UIKit.label("Click a gun, or press  1   2   3", 14, UIKit.MUTED))
	column.add_child(UIKit.label("The desert waits.", 13, UIKit.EDGE))


func _card(weapon: Dictionary, index: int) -> Control:
	var card := Control.new()
	card.custom_minimum_size = Vector2(220, 360)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var normal := UIKit.flat(UIKit.PANEL, UIKit.EDGE, 6, 3, 14)
	var hover := UIKit.flat(Color("342848"), UIKit.GOLD, 6, 4, 14)
	panel.add_theme_stylebox_override("panel", normal)
	card.add_child(panel)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)

	box.add_child(UIKit.label(str(index + 1), 14, UIKit.GOLD))
	var icon := TextureRect.new()
	icon.texture = WeaponDB.texture(int(weapon["sprite"]))
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(96, 96)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon)
	box.add_child(UIKit.label(str(weapon["rank"]), 13, UIKit.GOLD))
	var name_label := UIKit.label(str(weapon["name"]), 20, UIKit.PAPER)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size = Vector2(180, 0)
	box.add_child(name_label)
	var blurb := UIKit.label(str(weapon["blurb"]), 13, UIKit.MUTED)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.custom_minimum_size = Vector2(180, 48)
	box.add_child(blurb)
	var stats := UIKit.label(WeaponDB.stat_line(weapon), 13, UIKit.EMBER)
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.custom_minimum_size = Vector2(180, 32)
	box.add_child(stats)

	var hit := Button.new()
	hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit.text = ""
	hit.focus_mode = Control.FOCUS_ALL
	var empty := StyleBoxEmpty.new()
	hit.add_theme_stylebox_override("normal", empty)
	hit.add_theme_stylebox_override("hover", empty)
	hit.add_theme_stylebox_override("pressed", empty)
	hit.add_theme_stylebox_override("focus", UIKit.flat(Color(0, 0, 0, 0), UIKit.GOLD, 6, 3, 0))
	hit.mouse_entered.connect(func() -> void: panel.add_theme_stylebox_override("panel", hover))
	hit.mouse_exited.connect(func() -> void: panel.add_theme_stylebox_override("panel", normal))
	hit.pressed.connect(_choose.bind(index))
	card.add_child(hit)
	return card


func _choose(index: int) -> void:
	picked.emit(index)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	var index := -1
	match key.physical_keycode:
		KEY_1, KEY_KP_1:
			index = 0
		KEY_2, KEY_KP_2:
			index = 1
		KEY_3, KEY_KP_3:
			index = 2
	if index < 0 or index >= _cards.size():
		return
	_choose(index)
	get_viewport().set_input_as_handled()
