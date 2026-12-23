class_name Sfx
extends RefCounted

const STREAMS := {
	"shoot-a": preload("res://assets/Sounds/shoot-a.ogg"),
	"shoot-b": preload("res://assets/Sounds/shoot-b.ogg"),
	"shoot-c": preload("res://assets/Sounds/shoot-c.ogg"),
	"shoot-d": preload("res://assets/Sounds/shoot-d.ogg"),
	"shoot-e": preload("res://assets/Sounds/shoot-e.ogg"),
	"shoot-f": preload("res://assets/Sounds/shoot-f.ogg"),
	"shoot-g": preload("res://assets/Sounds/shoot-g.ogg"),
	"shoot-h": preload("res://assets/Sounds/shoot-h.ogg"),
	"hurt-e": preload("res://assets/Sounds/hurt-e.ogg"),
	"hurt-a": preload("res://assets/Sounds/hurt-a.ogg"),
	"explosion-a": preload("res://assets/Sounds/explosion-a.ogg"),
	"explosion-b": preload("res://assets/Sounds/explosion-b.ogg"),
	"coin-a": preload("res://assets/Sounds/coin-a.ogg"),
	"coin-b": preload("res://assets/Sounds/coin-b.ogg"),
	"select-a": preload("res://assets/Sounds/select-a.ogg"),
	"lose-a": preload("res://assets/Sounds/lose-a.ogg"),
	"error-a": preload("res://assets/Sounds/error-a.ogg"),
}


static func play(id: String, db: float = -6.0, jitter: bool = true) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or not STREAMS.has(id):
		return
	var player := AudioStreamPlayer.new()
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.stream = STREAMS[id]
	player.volume_db = db
	player.pitch_scale = randf_range(0.94, 1.06) if jitter else 1.0
	tree.root.add_child(player)
	player.play()
	var done := func() -> void:
		if is_instance_valid(player):
			player.queue_free()
	player.finished.connect(done)
	tree.create_timer(3.0, true).timeout.connect(done)
