extends Area3D

@export var target_scene_path: String = ""
@export var spawn_marker_in_target: String = "SpawnPoint"

@onready var sfx: AudioStreamPlayer = $SFX
@export var door_sfx: Array[AudioStream] = []

@export var is_locked: bool = false

var player_inside: Node3D = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	SceneTransitions.fade_in()

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		call_deferred("set_player_inside", body)

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		call_deferred("set_player_inside", null)

func _input(event: InputEvent) -> void:
	if player_inside and event.is_action_pressed("enter"):
		if is_locked:
			play_door_sound()
			return
		elif is_locked == false:
			play_door_sound()
			transition_to_scene()

func set_player_inside(body: Node3D) -> void:
	player_inside = body

func play_door_sound() -> void:
	if sfx.playing:
		return
	
	if door_sfx.is_empty():
		return
	
	if is_locked:
		sfx.stream = door_sfx[0]
		sfx.play()
	else:
		sfx.stream = door_sfx[1]
		sfx.play()

func transition_to_scene() -> void:
	Data.previous_scene_path = get_tree().current_scene.scene_file_path
	Data.player_spawn_marker = spawn_marker_in_target
	
	SceneTransitions.fade_out()
	if sfx.playing:
		await sfx.finished
	else:
		await SceneTransitions.fade_complete
		
	get_tree().call_deferred("change_scene_to_file", target_scene_path)
