extends Node2D

const THRESHOLDS: Array[int] = [24, 60, 110, 175, 255, 350, 460]

var rng := RandomNumberGenerator.new()
var arena: ArenaMap
var entities: Node2D
var player: Player
var choice: ChoiceLayer

var bounty := 0
var kills := 0
var time_alive := 0.0
var upgrades_taken := 0
var upgrade_open := false
var over := false
var spawn_acc := 0.15
var offered: Array = []
var corpses: Array[Sprite2D] = []

var hud: CanvasLayer
var vignette: ColorRect
var bounty_label: Label
var heat_label: Label
var weapon_label: Label
var ammo_label: Label
var next_label: Label
var hint_label: Label
var hp_text: Label
var hp_fill: ColorRect
var crosshair: Sprite2D
var over_layer: CanvasLayer
var over_bounty: Label
var over_detail: Label


func _ready() -> void:
	get_tree().paused = false
	InputSetup.ensure()
	rng.randomize()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	arena = ArenaMap.new()
	add_child(arena)

	entities = Node2D.new()
	entities.y_sort_enabled = true
	add_child(entities)

	var bullets := Node2D.new()
	bullets.name = "Bullets"
	bullets.z_index = 3
	bullets.add_to_group("bullets")
	add_child(bullets)

	_build_hud()
	_build_game_over()
	choice = ChoiceLayer.new()
	choice.picked.connect(_on_card_picked)
	add_child(choice)
	var pause := PauseLayer.new()
	pause.toggled.connect(_on_pause_toggled)
	pause.menu_requested.connect(_to_menu)
	add_child(pause)

	player = Player.new()
	player.health_changed.connect(_on_health)
	player.died.connect(_on_died)
	player.weapon_changed.connect(_on_weapon)
	player.ammo_changed.connect(_refresh_hud)
	player.position = arena.player_spawn()
	entities.add_child(player)
	arena.update_flow(player.global_position)

	crosshair = Sprite2D.new()
	crosshair.texture = WeaponDB.texture(35)
	crosshair.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	crosshair.scale = Vector2(0.75, 0.75)
	crosshair.z_index = 30
	add_child(crosshair)

	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_refresh_hud()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var tree := get_tree()
	if tree:
		tree.paused = false


func _process(delta: float) -> void:
	if player == null:
		return
	if crosshair and crosshair.visible:
		crosshair.global_position = get_global_mouse_position()
	if over or upgrade_open:
		return
	time_alive += delta
	spawn_acc += delta
	arena.update_flow(player.global_position)
	var interval := clampf(1.5 - _heat() * 0.11, 0.28, 1.5)
	var cap := clampi(5 + int(_heat() * 1.7), 5, 24)
	if spawn_acc >= interval and _alive_enemies() < cap:
		spawn_acc = 0.0
		_spawn_enemy()
	if bounty >= _threshold():
		_open_upgrade()
	if vignette:
		var low := 0.16 if not player.dead and player.hp / player.max_hp < 0.28 else 0.0
		vignette.color.a = move_toward(vignette.color.a, low, delta * 0.9)
	if hint_label and time_alive > 4.5:
		hint_label.modulate.a = move_toward(hint_label.modulate.a, 0.0, delta * 1.4)
	_refresh_hud()


func _spawn_enemy() -> void:
	var foe := Enemy.new()
	foe.configure(EnemyDB.roll(rng, _heat()), player, _heat())
	foe.killed.connect(_on_killed)
	entities.add_child(foe)
	foe.global_position = arena.spawn_point(rng, player.global_position)


func _on_killed(amount: int, at: Vector2, tex: Texture2D, flipped: bool, kind_id: String) -> void:
	if over:
		return
	bounty += amount
	kills += 1
	var popup := FloatText.new()
	popup.text = "+%d" % amount
	entities.add_child(popup)
	popup.global_position = at + Vector2(0, -12)
	if tex:
		var corpse := Sprite2D.new()
		corpse.texture = tex
		corpse.flip_h = flipped
		corpse.modulate = Color(0.45, 0.32, 0.4, 0.9)
		corpse.z_index = -2
		corpse.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		entities.add_child(corpse)
		corpse.global_position = at
		corpses.append(corpse)
		if corpses.size() > 28:
			var old: Sprite2D = corpses.pop_front()
			if is_instance_valid(old):
				old.queue_free()
	_maybe_drop(kind_id, at)
	_refresh_hud()
	if not upgrade_open and bounty >= _threshold():
		_open_upgrade()


func _maybe_drop(kind_id: String, at: Vector2) -> void:
	var heal := 18
	var rounds := 10
	var health_chance := 0.28
	var ammo_chance := 0.72
	match kind_id:
		"bandit":
			heal = 22
			rounds = 12
		"spitter":
			heal = 18
			rounds = 14
		"brute":
			heal = 34
			rounds = 20
			health_chance = 0.42
			ammo_chance = 0.86
	if rng.randf() < health_chance:
		_spawn_pickup("health", at + Vector2(-8, 4), heal)
	if rng.randf() < ammo_chance:
		_spawn_pickup("ammo", at + Vector2(8, 2), rounds)


func _spawn_pickup(kind: String, at: Vector2, amount: int) -> void:
	if arena.world_blocked(at):
		at = player.global_position
	var drop := Pickup.new()
	drop.configure(kind, amount)
	entities.add_child(drop)
	drop.global_position = at


func _on_health(current: float, maximum: float, from_damage: bool) -> void:
	if from_damage and current < maximum and vignette:
		vignette.color.a = maxf(vignette.color.a, 0.42)
	_refresh_hud()


func _on_weapon(_weapon: Dictionary) -> void:
	_refresh_hud()


func _on_pause_toggled(open: bool) -> void:
	if crosshair:
		crosshair.visible = not open


func _on_died() -> void:
	if over:
		return
	over = true
	upgrade_open = false
	if choice:
		choice.visible = false
	Sfx.play("lose-a", -2.0, false)
	_show_game_over()
	if crosshair:
		crosshair.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true


func _open_upgrade() -> void:
	if upgrade_open or over:
		return
	offered = _roll_cards()
	if offered.is_empty():
		return
	upgrade_open = true
	choice.show_cards(offered, player.weapon)
	if crosshair:
		crosshair.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.play("coin-a", -4.0, false)
	get_tree().paused = true


func _on_card_picked(index: int) -> void:
	if not upgrade_open or index < 0 or index >= offered.size():
		return
	upgrade_open = false
	player.equip(offered[index])
	upgrades_taken += 1
	choice.visible = false
	Sfx.play("select-a", -5.0, false)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if crosshair:
		crosshair.visible = true
	get_tree().paused = false
	_refresh_hud()


func _roll_cards() -> Array:
	var current_id := str(player.weapon.get("id", ""))
	var tier := mini(int(player.weapon.get("tier", 0)) + 1, WeaponDB.max_tier())
	var pool: Array = WeaponDB.of_tier(tier).filter(func(weapon: Dictionary) -> bool:
		return str(weapon["id"]) != current_id
	)
	if pool.size() < 3:
		for weapon in WeaponDB.all():
			if str(weapon["id"]) == current_id:
				continue
			if int(weapon["tier"]) < int(player.weapon.get("tier", 0)):
				continue
			if weapon in pool:
				continue
			pool.append(weapon)
	pool.shuffle()
	return pool.slice(0, mini(3, pool.size()))


func _heat() -> float:
	return time_alive / 16.0 + float(bounty) / 120.0


func _threshold() -> int:
	if upgrades_taken < THRESHOLDS.size():
		return THRESHOLDS[upgrades_taken]
	return THRESHOLDS[-1] + (upgrades_taken - THRESHOLDS.size() + 1) * 160


func _alive_enemies() -> int:
	var count := 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and not enemy.dead:
			count += 1
	return count


func _refresh_hud() -> void:
	if bounty_label == null or player == null or player.weapon.is_empty():
		return
	bounty_label.text = str(bounty)
	heat_label.text = "Heat %d" % int(_heat())
	weapon_label.text = str(player.weapon["name"])
	if str(player.weapon.get("kind", "")) == "melee":
		ammo_label.text = "Melee  ·  %d%% less damage taken" % int(round(WeaponDB.guard(player.weapon) * 100.0))
		ammo_label.add_theme_color_override("font_color", UIKit.SAND)
	elif player.reload_left > 0.0:
		ammo_label.text = "Reloading"
		ammo_label.add_theme_color_override("font_color", UIKit.GOLD)
	else:
		ammo_label.text = "%d  /  %d" % [player.mag, player.reserve]
		ammo_label.add_theme_color_override("font_color", Color("ff4455") if player.mag == 0 else UIKit.PAPER)
	next_label.text = "Next gun at %d" % _threshold()
	var ratio := clampf(player.hp / player.max_hp, 0.0, 1.0)
	hp_fill.anchor_right = ratio
	hp_fill.offset_right = 0
	hp_fill.color = Color("ff4455") if ratio < 0.3 else UIKit.EMBER
	hp_text.text = "0" if player.dead else str(maxi(1, int(ceil(player.hp))))


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 1
	add_child(hud)

	vignette = ColorRect.new()
	vignette.color = Color(0.75, 0.08, 0.08, 0.0)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(vignette)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	hud.add_child(margin)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	margin.add_child(column)

	var bounty_title := UIKit.label("BOUNTY", 14, UIKit.MUTED)
	bounty_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(bounty_title)

	bounty_label = UIKit.label("0", 40, UIKit.GOLD)
	bounty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(bounty_label)
	heat_label = UIKit.label("Heat 0", 16, UIKit.PAPER)
	heat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(heat_label)
	weapon_label = UIKit.label("", 18, UIKit.SAND)
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(weapon_label)
	ammo_label = UIKit.label("", 16, UIKit.PAPER)
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(ammo_label)
	next_label = UIKit.label("", 14, UIKit.MUTED)
	next_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(next_label)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)

	hint_label = UIKit.label("WASD move      mouse aim      hold to fire      R reload      Esc pause", 14, UIKit.PAPER)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(hint_label)

	var hp_row := HBoxContainer.new()
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_theme_constant_override("separation", 10)
	column.add_child(hp_row)
	hp_text = UIKit.label("100", 18, UIKit.PAPER)
	hp_text.custom_minimum_size = Vector2(52, 0)
	hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hp_row.add_child(hp_text)

	var slot := Control.new()
	slot.custom_minimum_size = Vector2(220, 16)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_child(slot)
	var back := ColorRect.new()
	back.color = Color("1a1424")
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(back)
	hp_fill = ColorRect.new()
	hp_fill.color = UIKit.EMBER
	hp_fill.anchor_right = 1.0
	hp_fill.anchor_bottom = 1.0
	hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(hp_fill)


func _build_game_over() -> void:
	over_layer = CanvasLayer.new()
	over_layer.layer = 12
	over_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	over_layer.visible = false
	add_child(over_layer)

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.08, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(480, 0)
	panel.add_theme_stylebox_override("panel", UIKit.flat(UIKit.PANEL, UIKit.EMBER, 6, 4, 24))
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)
	box.add_child(UIKit.label("DUSTED", 42, UIKit.EMBER))
	box.add_child(UIKit.label("The sand keeps what you earned.", 16, UIKit.MUTED))
	over_bounty = UIKit.label("0", 48, UIKit.GOLD)
	box.add_child(over_bounty)
	over_detail = UIKit.label("", 16, UIKit.PAPER)
	over_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	over_detail.custom_minimum_size = Vector2(400, 0)
	box.add_child(over_detail)

	var again := Button.new()
	again.text = "Ride Again"
	again.custom_minimum_size = Vector2(280, 52)
	UIKit.paint_button(again)
	again.pressed.connect(_ride_again)
	box.add_child(again)

	var menu := Button.new()
	menu.text = "Main Menu"
	menu.custom_minimum_size = Vector2(280, 46)
	UIKit.paint_button(menu, 18)
	menu.pressed.connect(_to_menu)
	box.add_child(menu)


func _show_game_over() -> void:
	over_bounty.text = str(bounty)
	over_detail.text = "%s in the dunes\nHeat %d    ·    %d felled\nLast weapon: %s" % [
		_format_time(time_alive),
		int(_heat()),
		kills,
		str(player.weapon.get("name", "")),
	]
	over_layer.visible = true


func _format_time(seconds: float) -> String:
	var whole := int(seconds)
	return "%d:%02d" % [int(float(whole) / 60.0), whole % 60]


func _ride_again() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene()


func _to_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
