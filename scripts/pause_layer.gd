class_name PauseLayer
extends CanvasLayer

signal toggled(open: bool)
signal menu_requested


func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.08, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(380, 0)
	panel.add_theme_stylebox_override("panel", UIKit.flat(UIKit.PANEL, UIKit.EDGE, 6, 4, 24))
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)
	box.add_child(UIKit.label("HOLDING STILL", 34, UIKit.GOLD))
	box.add_child(UIKit.label("Esc to ride on.", 15, UIKit.MUTED))

	var resume := Button.new()
	resume.text = "Resume"
	resume.custom_minimum_size = Vector2(260, 50)
	UIKit.paint_button(resume)
	resume.pressed.connect(close)
	box.add_child(resume)

	var menu := Button.new()
	menu.text = "Main Menu"
	menu.custom_minimum_size = Vector2(260, 44)
	UIKit.paint_button(menu, 18)
	menu.pressed.connect(func() -> void: menu_requested.emit())
	box.add_child(menu)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_ESCAPE:
		return
	if visible:
		close()
	elif not get_tree().paused:
		open()
	get_viewport().set_input_as_handled()


func open() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	toggled.emit(true)


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	toggled.emit(false)
