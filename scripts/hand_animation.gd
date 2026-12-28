extends AnimatedSprite3D

@onready var sfx: AudioStreamPlayer2D = $SFX
@export var hand_sfx: Array[AudioStream] = []
@onready var hand_animation: AnimatedSprite3D = $"."
@onready var hand_effects: AnimatedSprite3D = $HandEffects
@onready var battle_camera: Camera3D = $".."

var arena: Node3D
var battle_ui: CanvasLayer

var last_frame: int = -1

var tile_attack: CanvasLayer
var tile_grid: Node2D
var word_placement: Node2D

@onready var punch: AudioStreamPlayer = $punch

func _ready() -> void:
	arena = get_parent().get_parent()
	battle_ui = arena.get_node("BattleUi")
	
	tile_attack = battle_ui.get_node("TileAttack")
	word_placement = battle_ui.get_node("TileAttack/WordPlacement")
	tile_grid= battle_ui.get_node("TileAttack/LetterGrid")

func _on_frame_changed() -> void:
	var frame_now = frame
	var word_tile_count = word_placement.get_child_count()
	
	if frame_now == last_frame:
		return
	last_frame = frame_now
	
	match animation:
		"open_tile_grid":
			if frame_now == 3:
				print("FRAME 3 — FORCING GRID VISIBLE")
				tile_grid.visible = true
				word_placement.visible = true
				tile_attack.visible = true
				
				var is_heal_mode = battle_ui.heal_mode
				play_all_tile_appear(is_heal_mode)
		
		"close_tile_grid":
			var is_heal_mode = battle_ui.heal_mode
			word_length_tile_disappear(0, is_heal_mode)
			word_placement.hide()
			if frame_now == 2:
				tile_grid.hide()
		
		"before_punch":
			var is_heal_mode = battle_ui.heal_mode
			var is_crit_mode = battle_ui.crit_mode
			
			if frame_now == 8:
				word_length_tile_disappear(word_tile_count, is_heal_mode)
			
			if frame_now == 11:
				tile_grid.hide()
			
			if frame_now == 12:
				play_hand_sound(0)
			
			if frame_now == 17:
				play_hand_sound(1)
				word_placement.hide()
			
			if frame_now == 30:
				if is_heal_mode:
					hand_effects.animation = "green_crush"
					hand_effects.show()
					hand_effects.play()
					play_hand_sound(2)
					await hand_effects.animation_finished
					hand_effects.hide()
				
				if is_crit_mode:
					hand_effects.animation = "white_crush"
					hand_effects.show()
					hand_effects.play()
					play_hand_sound(5)
					await hand_effects.animation_finished
					hand_effects.hide()
					
				if word_tile_count > 3 and not is_heal_mode and not is_crit_mode:
					hand_effects.animation = "red_crush"
					if word_tile_count == 6:
						hand_effects.animation = "blue_crush"
					if word_tile_count >= 7:
						hand_effects.animation = "purple_crush"
						
					play_hand_sound(5)
					hand_effects.show()
					hand_effects.play()
					await hand_effects.animation_finished
					
					hand_effects.hide()
					word_tile_count = 0
		
		"reset_tiles":
			if frame_now == 0:
				play_hand_sound(4)
			if frame_now == 1:
				play_hand_sound(3)
		
		"punch":
			play_hand_sound(0)
			if frame_now == 8:
				arena.play_enemy_animation("hurt")
				punch.play()
				if word_tile_count <= 5:
					battle_camera.screen_shake(2.5, 1)
				if word_tile_count == 6:
					battle_camera.screen_shake(4.5, 1)
				if word_tile_count >= 7:
					battle_camera.screen_shake(5.5, 1)
		
		"super":
			if frame_now == 0:
				play_hand_sound(6)
				battle_camera.screen_shake(3, 0.1)
			if frame_now == 1:
				play_hand_sound(6)
				battle_camera.screen_shake(4, 0.1)
			if frame_now == 2:
				play_hand_sound(6)
				battle_camera.screen_shake(5, 0.1)
			if frame_now == 3:
				play_hand_sound(6)
				battle_camera.screen_shake(6, 0.1)
			if frame_now == 4:
				play_hand_sound(6)
				battle_camera.screen_shake(7, 0.1)
			
			if frame_now == 17:
				sfx.stop()
				battle_camera.screen_shake(12, 14)
				play_hand_sound(7)
				arena.play_enemy_explode()

func play_hand(anim_name: String) -> void:
	if anim_name == "punch":
		hand_animation.speed_scale = 2.0
	else:
		hand_animation.speed_scale = 1.0
	play(anim_name)
	last_frame = -1

func play_hand_sound(value: int) -> void:
	if hand_sfx.is_empty():
		return
	
	sfx.stream = hand_sfx[value]
	sfx.play()

func play_all_tile_appear(heal_mode: bool = false) -> void:
	for tile in tile_grid.get_children():
		if tile is LetterTile:
			tile.play_appear_animation(heal_mode)

func word_length_tile_disappear(tile_count: int, heal_mode: bool = false) -> void:
	for tile in tile_grid.get_children():
		if tile is LetterTile:
			tile.play_disappear_animation(tile_count, heal_mode)
