extends Node

var dictionary: Array[String] = []

var player_pos_before_battle: Vector3 = Vector3.ZERO
var player_basis_before_battle: Basis = Basis()
var battle_enemy_scenes: PackedScene = null

var player_spawn_marker: String = ""
var previous_scene_path: String = ""
var last_arena_scene: String = ""

signal player_health_changed
signal player_took_damage(amount: int)
var player_max_health: int = 469
var player_current_health: int

signal rage_bar_changed
var max_rage: int = 350
var current_rage: int = 100

signal player_attacking(damage: int)
signal player_defeated
var player_attack_damage: int

func _ready() -> void:
	load_dictionary()

func load_dictionary() -> void:
	if not FileAccess.file_exists("res://assets/dictionary.txt"):
		print("No Dictionary")
		return
	
	var file = FileAccess.open("res://assets/dictionary.txt", FileAccess.READ)
	if file == null:
		print("Could not open dictionary file")
		return
	
	while not file.eof_reached():
		var line = file.get_line().strip_edges().to_lower()
		if line.length() > 0:
			dictionary.append(line)
	
	file.close()
	print("Loaded ", dictionary.size(), " words from dictionary.txt")

func update_player_health(new_health: int) -> void:
	var old_health = player_current_health
	player_current_health = clamp(new_health, 0, player_max_health)
	
	if player_current_health != old_health:
		print("Health changed from", old_health, "to", player_current_health)
		player_health_changed.emit()
		if player_current_health < old_health:
			player_took_damage.emit(old_health -  player_current_health)

func decrease_rage(amount: int) -> void:
	current_rage = max(0, current_rage - amount)
	rage_bar_changed.emit()
	print("Rage decreased by ", amount, " → now ", current_rage)
