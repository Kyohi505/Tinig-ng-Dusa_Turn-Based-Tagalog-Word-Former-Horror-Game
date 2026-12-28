extends Node2D
class_name LetterTile

var box_position: Vector2
signal tile_clicked

var current_frame: int = 0
var frame_letter: Array = [
	"A", "A", "A", "B", "D", "E", "G", "G", "H", "I", "I", "K", "L", "M", 
	"N", "N", "O", "P", "R", "S", "S","T", "U", "U", "W", "Y", "NG", "NG"
]

var is_critical: bool = false
var is_heal: bool = false
var is_disabled: bool = false
var is_slimed: bool = false

var slime_partner: LetterTile

@onready var tiles: AnimatedSprite2D = $Tiles
@onready var flame: AnimatedSprite2D = $Flame
@onready var crit_smoke: AnimatedSprite2D = $CritSmoke
@onready var tile_appear_disappear: AnimatedSprite2D = $TileAppearDissapear

@onready var sfx: AudioStreamPlayer2D = $SFX
@export var tile_sfx: Array[AudioStream] = []

func _ready() -> void:
	pick_random_letter()
	flame.hide()
	crit_smoke.hide()
	tile_appear_disappear.hide()
	

func get_letter() -> String:
	return frame_letter[current_frame]

func pick_random_letter() -> void:
	current_frame = randi() % frame_letter.size()
	tiles.frame = current_frame

func _on_clickable_area_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		
		var battle_ui = get_battle_ui()
		if battle_ui and "tile_blocked" in battle_ui and battle_ui.tile_blocked:
			return
		
		if is_disabled:
			print("tile disabled")
			return
		
		tile_clicked.emit()

func set_letter(letter: String) -> void:
	var index = frame_letter.find(letter.to_upper())
	if index != -1:
		current_frame = index
		tiles.frame = current_frame

func set_critical(value: bool) -> void:
	is_critical = value
	
	if is_critical:
		tiles.animation = "crit"
		tiles.frame = current_frame

func set_slimed(value: bool) -> void:
	is_slimed = value
	
	if is_slimed:
		tiles.animation = "slimed"
		tiles.frame = current_frame

func play_appear_animation(is_heal_mode: bool = false) -> void:
	tile_appear_disappear.show()
	
	if is_heal_mode:
		tile_appear_disappear.animation = "tile_grid_appear_green"
	else:
		tile_appear_disappear.animation = "tile_grid_appear"
	sfx.volume_db = -25
	play_flame_sound(0)
	tile_appear_disappear.play()
	await tile_appear_disappear.animation_finished
	tile_appear_disappear.hide()

func play_disappear_animation(tile_count: int, is_heal_mode: bool = false) -> void:
	tile_appear_disappear.show()
	
	if is_heal_mode:
		tile_appear_disappear.animation = "tile_grid_disappear_green"
	else:
		match tile_count:
			2, 3, 4, 5:
				tile_appear_disappear.animation = "tile_grid_disappear"
			6:
				tile_appear_disappear.animation = "tile_grid_disappear_blue"
			7, 8, 9, 10, 11, 12, 13, 14:
				tile_appear_disappear.animation = "tile_grid_disappear_purple"
			_:
				tile_appear_disappear.animation = "tile_grid_disappear"
	
	if get_parent().visible:
		sfx.volume_db = -25
		play_flame_sound(0)
	tile_appear_disappear.play()
	await tile_appear_disappear.animation_finished
	tile_appear_disappear.hide()

func show_flame_for_word(tile_count: int, is_heal_mode: bool = false, is_all_crit: bool = false) -> void:
	flame.show()
	sfx.volume_db = 0.0
	if is_heal_mode:
		flame.animation = "green"
		play_flame_sound(0)
	elif is_critical:
		flame.animation = "white"
	else:
		match tile_count:
			2, 3, 4:
				flame.animation = "red"
				play_flame_sound(0)
			5:
				flame.animation = "yellow"
				play_flame_sound(1)
			6:
				flame.animation = "blue"
				play_flame_sound(2)
			7, 8, 9, 10, 11, 12, 13, 14:
				flame.animation = "purple"
				play_flame_sound(3)
			_:
				flame.hide()
				return
	
	flame.play()
	
	if is_all_crit and is_critical and tile_count == 5:
		crit_smoke.show()
		crit_smoke.play()

func hide_flame() -> void:
	flame.stop()
	flame.hide()
	crit_smoke.stop()
	crit_smoke.hide()

func play_flame_sound(value: int) -> void:
	sfx.stream = tile_sfx[value]
	sfx.play()

func get_battle_ui() -> Node:
	var current = self
	while current != null:
		if "tile_blocked" in current:
			return current
		current = current.get_parent()
	return null
