extends Control


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	InputSetup.ensure()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var background := ColorRect.new()
	background.color = Color("e6c39a")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	_corner(EnemyDB.texture(12), Vector2(0, 1), Vector2(28, -140), 112)
	_corner(EnemyDB.texture(0), Vector2(1, 1), Vector2(-150, -130), 96)
	_corner(load("res://assets/PNG/Tiles/Tiles/tile_0063.png"), Vector2(0, 1), Vector2(150, -110), 80)
	_corner(load("res://assets/PNG/Tiles/Tiles/tile_0058.png"), Vector2(1, 0), Vector2(-120, 36), 72)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	panel.add_theme_stylebox_override("panel", UIKit.flat(UIKit.PANEL, UIKit.GOLD, 8, 4, 28))
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(column)

	var heroes := HBoxContainer.new()
	heroes.alignment = BoxContainer.ALIGNMENT_CENTER
	heroes.add_theme_constant_override("separation", 8)
	column.add_child(heroes)
	heroes.add_child(_icon(load("res://assets/PNG/Players/Tiles/tile_0004.png"), 104))
	heroes.add_child(_icon(WeaponDB.texture(0), 104))

	var title := UIKit.label("DESERT BLAST", 48, UIKit.GOLD)
	column.add_child(title)
	column.add_child(UIKit.label("One gun. A rising bounty. No ride home.", 16, UIKit.SAND))

	var guns := HBoxContainer.new()
	guns.alignment = BoxContainer.ALIGNMENT_CENTER
	guns.add_theme_constant_override("separation", 14)
	column.add_child(guns)
	for index in [0, 2, 5, 13, 17]:
		guns.add_child(_icon(WeaponDB.texture(index), 52))

	var play := Button.new()
	play.text = "Ride Out"
	play.custom_minimum_size = Vector2(280, 56)
	UIKit.paint_button(play, 26)
	play.pressed.connect(_play)
	column.add_child(play)
	play.grab_focus()

	column.add_child(UIKit.label("WASD to move.  Mouse to aim.  Hold to fire.  R to reload.", 15, UIKit.PAPER))
	var rule := UIKit.label("Bounty buys a new gun, and the old one is gone.\nGuns spend ammo. Enemies drop rounds and health.", 14, UIKit.MUTED)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rule.custom_minimum_size = Vector2(460, 0)
	column.add_child(rule)
	column.add_child(UIKit.label("Sprites and sounds by Kenney", 12, UIKit.EDGE))


func _play() -> void:
	Sfx.play("select-a", -6.0, false)
	get_tree().change_scene_to_file("res://scenes/game.tscn")


func _icon(texture: Texture2D, size: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(size, size)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _corner(texture: Texture2D, anchor: Vector2, offset: Vector2, size: float) -> void:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.anchor_left = anchor.x
	icon.anchor_top = anchor.y
	icon.anchor_right = anchor.x
	icon.anchor_bottom = anchor.y
	icon.offset_left = offset.x
	icon.offset_top = offset.y
	icon.offset_right = offset.x + size
	icon.offset_bottom = offset.y + size
	add_child(icon)
