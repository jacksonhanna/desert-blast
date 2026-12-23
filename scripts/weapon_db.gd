class_name WeaponDB
extends RefCounted

static var _all: Array = []


static func all() -> Array:
	if _all.is_empty():
		_all = _build()
	return _all


static func starter() -> Dictionary:
	for weapon in all():
		if weapon["id"] == "pocket":
			return weapon
	return all()[0]


static func of_tier(tier: int) -> Array:
	var found: Array = []
	for weapon in all():
		if int(weapon["tier"]) == tier:
			found.append(weapon)
	return found


static func max_tier() -> int:
	var top := 0
	for weapon in all():
		top = maxi(top, int(weapon["tier"]))
	return top


static func texture(index: int) -> Texture2D:
	return load("res://assets/PNG/Weapons/Tiles/tile_%04d.png" % index) as Texture2D


static func guard(weapon: Dictionary) -> float:
	return 0.4 if str(weapon.get("kind", "")) == "melee" else 0.0


static func stat_line(weapon: Dictionary) -> String:
	var rate := 1.0 / float(weapon["cooldown"])
	if weapon["kind"] == "melee":
		return "Melee  ·  %d dmg  ·  %.1f /s\n%d%% less damage taken" % [int(weapon["damage"]), rate, int(round(guard(weapon) * 100.0))]
	var rounds := "%d rnd" % int(weapon["mag"])
	if int(weapon["pellets"]) > 1:
		return "%d pellets  ·  %d dmg  ·  %.1f /s  ·  %s" % [int(weapon["pellets"]), int(weapon["damage"]), rate, rounds]
	if int(weapon["pierce"]) > 0:
		return "%d dmg  ·  %.1f /s  ·  pierce %d  ·  %s" % [int(weapon["damage"]), rate, int(weapon["pierce"]), rounds]
	return "%d dmg  ·  %.1f /s  ·  %s" % [int(weapon["damage"]), rate, rounds]


static func _build() -> Array:
	return [
		_gun("pocket", "Pocket Pistol", "Scrap", 0, "The smallest thing that still counts as a gun.", 0, 10, 0.36, 380, 1, 4, 0, 0.50, 40, 23, Color("f4d35e"), "shoot-a", 8, 16, 0.75),
		_gun("six", "Six-Shooter", "Sidearm", 1, "Six chances, quickly.", 1, 9, 0.20, 400, 1, 7, 0, 0.48, 30, 23, Color("f2c14e"), "shoot-b", 6, 18, 0.7),
		_gun("scatter", "Scattergun", "Sidearm", 1, "A rude handful of buckshot.", 2, 6, 0.55, 300, 4, 26, 0, 0.28, 70, 27, Color("e07a3d"), "shoot-d", 2, 8, 0.95),
		_gun("needle", "Needle Pistol", "Sidearm", 1, "A heavier round that keeps going.", 10, 14, 0.42, 340, 1, 2, 1, 0.55, 36, 26, Color("7fd1c1"), "shoot-a", 8, 16, 0.8),
		_gun("service", "Service Rifle", "Standard", 2, "Longer barrel. Better manners.", 3, 18, 0.32, 520, 1, 2, 0, 0.70, 46, 24, Color("f4d35e"), "shoot-e", 10, 20, 1.0),
		_gun("smg", "Dune SMG", "Standard", 2, "It hates silence.", 5, 6, 0.09, 420, 1, 11, 0, 0.38, 22, 23, Color("c9a0dc"), "shoot-c", 24, 48, 1.15),
		_melee("knife", "Bowie Knife", "Standard", 2, "For visitors who skip the line.", 8, 28, 0.32, 42, 60, 140, "shoot-f"),
		_gun("hunter", "Hunting Rifle", "Heavy", 3, "One hole, then the one behind it.", 4, 32, 0.62, 640, 1, 1, 2, 0.85, 60, 24, Color("f2c14e"), "shoot-e", 5, 10, 1.15),
		_gun("auto", "Auto Rifle", "Heavy", 3, "Hold the trigger and mean it.", 6, 8, 0.11, 440, 1, 7, 0, 0.42, 26, 28, Color("e07a3d"), "shoot-c", 20, 40, 1.1),
		_gun("long", "Long Gun", "Heavy", 3, "A straight answer at medium range.", 7, 16, 0.24, 500, 1, 3, 1, 0.60, 40, 26, Color("9ad1f5"), "shoot-b", 12, 24, 0.9),
		_gun("nail", "Nailgun", "Specialist", 4, "A cloud of angry nails.", 12, 5, 0.07, 460, 1, 9, 0, 0.40, 16, 23, Color("7fd1c1"), "shoot-g", 32, 64, 1.2),
		_gun("boom", "Boomstick", "Specialist", 4, "Clears a porch. Or a mob.", 13, 8, 0.60, 320, 6, 34, 0, 0.30, 90, 27, Color("7fd1c1"), "shoot-d", 2, 8, 1.05),
		_gun("pulse", "Pulse Carbine", "Specialist", 4, "Cyan, rude, and on time.", 14, 12, 0.14, 430, 1, 5, 1, 0.50, 34, 24, Color("8ee0d0"), "shoot-g", 16, 32, 1.0),
		_gun("storm", "Storm Rifle", "Relic", 5, "Weather with a grudge.", 15, 9, 0.08, 450, 1, 12, 0, 0.40, 24, 28, Color("b388eb"), "shoot-c", 28, 48, 1.15),
		_gun("rail", "Rail Lance", "Relic", 5, "It files through a crowd.", 16, 26, 0.40, 720, 1, 0.5, 5, 0.90, 70, 24, Color("e8f6ff"), "shoot-h", 4, 8, 1.25),
		_gun("cannon", "Hand Cannon", "Relic", 5, "Three large opinions.", 17, 14, 0.38, 360, 3, 14, 1, 0.45, 100, 29, Color("f4d35e"), "shoot-h", 6, 12, 1.05),
		_melee("axe", "Hand Axe", "Last Word", 6, "You are now the projectile.", 9, 46, 0.48, 48, 80, 180, "shoot-f"),
		_melee("machete", "Machete", "Last Word", 6, "Short path. Fast regret.", 18, 24, 0.22, 44, 50, 120, "shoot-f"),
		_melee("greataxe", "Great Axe", "Last Word", 6, "A wide, unkind arc.", 19, 58, 0.55, 54, 100, 220, "shoot-h"),
	]


static func _gun(id: String, name: String, rank: String, tier: int, blurb: String, sprite: int, damage: int, cooldown: float, speed: float, pellets: int, spread: float, pierce: int, lifetime: float, knock: float, projectile: int, tint: Color, sound: String, mag: int, spare: int, reload_time: float) -> Dictionary:
	return {
		"id": id,
		"name": name,
		"rank": rank,
		"tier": tier,
		"blurb": blurb,
		"kind": "gun",
		"sprite": sprite,
		"sprite_rot": 0.0,
		"damage": damage,
		"cooldown": cooldown,
		"speed": speed,
		"pellets": pellets,
		"spread": spread,
		"pierce": pierce,
		"lifetime": lifetime,
		"knockback": knock,
		"projectile": projectile,
		"tint": tint,
		"sound": sound,
		"reach": 0.0,
		"arc": 0.0,
		"mag": mag,
		"reserve": spare,
		"reserve_max": spare * 3,
		"reload": reload_time,
	}


static func _melee(id: String, name: String, rank: String, tier: int, blurb: String, sprite: int, damage: int, cooldown: float, reach: float, arc: float, knock: float, sound: String) -> Dictionary:
	return {
		"id": id,
		"name": name,
		"rank": rank,
		"tier": tier,
		"blurb": blurb,
		"kind": "melee",
		"sprite": sprite,
		"sprite_rot": 90.0,
		"damage": damage,
		"cooldown": cooldown,
		"speed": 0.0,
		"pellets": 0,
		"spread": 0.0,
		"pierce": 0,
		"lifetime": 0.0,
		"knockback": knock,
		"projectile": 33,
		"tint": Color.WHITE,
		"sound": sound,
		"reach": reach,
		"arc": arc,
		"mag": 0,
		"reserve": 0,
		"reserve_max": 0,
		"reload": 0.0,
	}
