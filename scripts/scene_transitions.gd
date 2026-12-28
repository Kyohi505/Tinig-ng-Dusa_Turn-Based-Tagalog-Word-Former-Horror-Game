extends Node

signal fade_complete
signal play_sound_transition

@onready var sfx: AudioStreamPlayer = $SFX
@export var transition_sfx: Array[AudioStream] = []

@onready var fade_to_black: ColorRect = $CanvasLayer20/FadeToBlack
@onready var animation_player: AnimationPlayer = $AnimationPlayer
var input_blocked: bool = false

func _ready() -> void:
	fade_to_black.hide()

func fade_in() -> void:
	block()
	fade_to_black.show()
	animation_player.play("scene_transition")
	
	await animation_player.animation_finished
	fade_to_black.hide()
	unblock()

func fade_out() -> void:
	block()
	fade_to_black.show()
	animation_player.play_backwards("scene_transition")
	
	await animation_player.animation_finished
	fade_to_black.hide()
	fade_complete.emit()
	unblock()
	

func block() -> void:
	input_blocked = true

func unblock() -> void:
	input_blocked = false

func is_blocked() -> bool:
	return input_blocked

func play_transition_sound(value: int = 0) -> void:
	if transition_sfx.is_empty():
		return
	
	sfx.stream = transition_sfx[value]
	sfx.play()

func _on_play_sound_transition() -> void:
	play_transition_sound()
