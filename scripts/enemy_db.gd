class_name EnemyDB
extends RefCounted


static func texture(index: int) -> Texture2D:
	return load("res://assets/PNG/Enemies/Tiles/tile_%04d.png" % index) as Texture2D


static func roll(rng: RandomNumberGenerator, heat: float) -> Dictionary:
	var weights: Array[Dictionary] = [
		{"kind": dustpup(), "weight": 5.0},
		{"kind": bandit(), "weight": maxf(0.0, heat - 0.45) * 1.15},
		{"kind": spitter(), "weight": maxf(0.0, heat - 1.2) * 0.75},
		{"kind": brute(), "weight": maxf(0.0, heat - 2.4) * 0.55},
	]
	var total := 0.0
	for entry in weights:
		total += float(entry["weight"])
	var pick := rng.randf() * total
	var cursor := 0.0
	for entry in weights:
		cursor += float(entry["weight"])
		if pick <= cursor:
			return entry["kind"]
	return dustpup()


static func dustpup() -> Dictionary:
	return _kind("dustpup", [4, 5, 6], 22, 64, 9, 4, 13, 1.0, false, 1.6, "hurt-a")


static func bandit() -> Dictionary:
	return _kind("bandit", [8, 9, 10], 30, 88, 12, 6, 13, 1.0, false, 1.6, "hurt-a")


static func spitter() -> Dictionary:
	return _kind("spitter", [0, 1, 2], 26, 54, 8, 7, 13, 1.0, true, 1.55, "hurt-a")


static func brute() -> Dictionary:
	return _kind("brute", [12, 13, 14], 78, 42, 16, 12, 16, 1.2, false, 1.8, "explosion-b")


static func _kind(id: String, frames: Array, hp: int, speed: float, touch: int, bounty: int, touch_range: float, scale: float, ranged: bool, shot_cd: float, death_sound: String) -> Dictionary:
	return {
		"id": id,
		"frames": frames,
		"hp": hp,
		"speed": speed,
		"touch": touch,
		"bounty": bounty,
		"touch_range": touch_range,
		"scale": scale,
		"ranged": ranged,
		"shot_cd": shot_cd,
		"death_sound": death_sound,
	}
