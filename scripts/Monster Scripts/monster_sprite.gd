extends AnimatedSprite3D

@onready var sfx: AudioStreamPlayer2D = $SFX
@export var monster_sfx: Array[AudioStream] = []
@onready var monster_sprite: AnimatedSprite3D = $"."
@onready var monster_effects: AnimatedSprite3D = $MonsterEffects
@onready var super_explosion: AnimatedSprite3D = $"../SuperExplosion"

var last_frame: int = -1

func _ready() -> void:
	pass

func _on_frame_changed() -> void:
	var frame_now = frame
	
	if frame_now == last_frame:
		return
	last_frame = frame_now
	
	match animation:
		"idle":
			pass
		"attack":
			if frame_now == 3:
				play_monster_sound(0)
		"special":
			play_monster_sound(1)
		"charge":
			play_monster_sound(2)
		"charge_attack":
			play_monster_sound(5)
		"hurt":
			play_monster_sound(3)
			monster_effects.show()
			monster_effects.play()
			
			await  monster_effects.animation_finished
			monster_effects.hide()
			
		"rise":
			play_monster_sound(4)

func play_enemy(anim_name: String) -> void:
	play(anim_name)
	last_frame = -1

func play_monster_sound(value: int) -> void:
	if monster_sfx.is_empty():
		return
	
	sfx.stream = monster_sfx[value]
	sfx.play()

func play_explosion() -> void:
	super_explosion.show()
	super_explosion.play("default")
	monster_sprite.play("exploded")
	await super_explosion.animation_finished
	super_explosion.hide()
