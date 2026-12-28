extends SpotLight3D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var audio_stream_player_3d: AudioStreamPlayer3D = $AudioStreamPlayer3D

const FLICKER_CHANCE: float = 0.002
var can_flicker: bool = true

func _ready() -> void:
	animation_player.stop()
	animation_player.active = false
	light_energy = 1.5

func _process(delta: float) -> void:
	if can_flicker and randf() < FLICKER_CHANCE:
		start_flicker()

func start_flicker() -> void:
	can_flicker = false
	animation_player.active = true
	animation_player.play("flicker")
	audio_stream_player_3d.play()
	await animation_player.animation_finished
	animation_player.stop()
	animation_player.active = false
	can_flicker = true
