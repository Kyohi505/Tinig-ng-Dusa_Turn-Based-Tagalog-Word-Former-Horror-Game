extends Node3D

signal enemy_reached_player
signal player_reached_enemy

@onready var player_marker: Marker3D = $PlayerMarker
@onready var enemy_marker: Marker3D = $EnemyMarker
@onready var battle_camera: Camera3D = $BattleCamera
@onready var hand_animation: AnimatedSprite3D = $BattleCamera/HandAnimation

var camera_tween: Tween
var enemy_tween: Tween

@onready var battle_music_player: AudioStreamPlayer2D = $BattleMusicPlayer
@onready var battle_ui: CanvasLayer = $BattleUi
@onready var battle_manager: BattleManager = $BattleManager
var enemy: Node3D
var enemy_sprite: AnimatedSprite3D


func _ready() -> void:
	Data.update_player_health(Data.player_max_health)
	Data.last_arena_scene = get_tree().current_scene.scene_file_path
	
	battle_camera.global_position = player_marker.global_position
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	if Data.battle_enemy_scenes:
		enemy = Data.battle_enemy_scenes.instantiate()
		add_child(enemy)
		enemy.global_position = enemy_marker.global_position
		enemy.global_transform.basis = enemy_marker.global_transform.basis
		enemy.scale.x = 0.09
		enemy.scale.y = 0.09
		enemy.scale.z = 0.09
		
		enemy_sprite = enemy.get_node("MonsterSprite")
	
	var ui: PackedScene = preload("res://scenes/battle_ui.tscn")
	

func player_to_enemy_camera() -> void:
	var t = tween_camera_to(enemy_marker.global_position)
	await t.finished
	player_reached_enemy.emit()
	

func player_camera_back() -> void:
	tween_camera_to(player_marker.global_position)

func enemy_to_player_attack() -> void:
	tween_enemy_to_player()

func tween_camera_to(target_pos: Vector3) -> Tween:
	if camera_tween:
		camera_tween.kill()
	
	var offset_pos : Vector3 = target_pos
	
	if target_pos.is_equal_approx(enemy_marker.global_position):
		var enemy_forward = -enemy_marker.global_transform.basis.z 
		offset_pos = target_pos + enemy_forward * -2.3 + Vector3.UP * 0.8
	
	camera_tween = create_tween()
	camera_tween.set_parallel(true)
	camera_tween.tween_property(battle_camera, "global_position", offset_pos, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	return camera_tween

func tween_enemy_to_player() -> void:
	if not is_instance_valid(enemy):
		return
	
	var start_pos =  enemy_marker.global_position
	var enemy_forward: Vector3 = -enemy_marker.global_transform.basis.z
	var attack_pos = player_marker.global_position + enemy_forward * 2.5
	
	if enemy_tween:
		enemy_tween.kill()
	
	enemy_tween = create_tween()
	enemy_tween.set_parallel(true)
	
	enemy_tween.tween_property(enemy, "global_position", attack_pos, 1).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_BACK)
	
	await enemy_tween.finished
	enemy_reached_player.emit()
	
	await get_tree().create_timer(0.2).timeout
	
	var return_enemy = create_tween()
	return_enemy.tween_property(enemy, "global_position", start_pos, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	
	await  return_enemy.finished

func play_hand_animation(anim_name: String) -> void:
	hand_animation.play_hand(anim_name)
	await hand_animation.animation_finished

func play_enemy_animation(anim_name: String) -> void:
	enemy_sprite.play_enemy(anim_name)
	await enemy_sprite.animation_finished

func play_enemy_explode() -> void:
	enemy_sprite.play_explosion()
