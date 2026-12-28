extends Node
class_name BattleManager

signal player_turn_started
signal animation_turn_started

var arena: Node3D
var battle_ui: CanvasLayer
var player_menu: Control
var enemy: Node3D
var battle_camera: Camera3D
var dialog_manager: CanvasLayer

enum DefenseState{NONE, PERFECT, FAILED}
var current_defense_state = DefenseState.NONE

enum BattleState { PLAYER_TURN, ENEMY_TURN, ANIMATING, ENDED }
var current_battle_state: BattleState = BattleState.PLAYER_TURN

const counter_damage: int = 25
const fail_damage_reduction: float = 0.6

const CRIT_DAMAGE_MULTIPLIER: float = 1.5
const CRIT_MIN_LENGTH_FOR_STUN: int = 4
const CRIT_RAGE_BOOST: int = 15

enum Debuff { NONE, FEAR, SLIMED }
var current_debuff: Debuff = Debuff.NONE

var hand: AnimatedSprite3D

func _ready() -> void:
	arena = get_parent()
	hand = arena.get_node("BattleCamera/HandAnimation")
	battle_ui = arena.get_node("BattleUi")
	dialog_manager = battle_ui.get_node("DialogBoxManager")
	await get_tree().process_frame
	enemy = arena.enemy
	battle_camera = arena.get_node("BattleCamera")
	player_menu = battle_ui.get_node("PlayerMenu")
	
	Data.player_defeated.connect(_on_player_defeated)
	
	if enemy:
		enemy.monster_defeated.connect(_on_monster_defeated)
	
	battle_ui.reset_grid_button_request.connect(reset_grid)
	battle_ui.heal_button_request.connect(heal_player)
	
	battle_ui.qte_success.connect(_on_qte_success)
	battle_ui.qte_failed.connect(_on_qte_failed)
	battle_ui.qte_counter.connect(_on_qte_counter)
	
	await arena.play_enemy_animation("rise")
	if dialog_manager:
		await dialog_manager.show_dialog("Something appeared from the shadows...", 3)
	arena.battle_music_player.play()
	arena.play_enemy_animation("idle")
	battle_ui.show()
	

func start_player_turn() -> void:
	arena.play_enemy_animation("idle")
	hand.hide()
	current_battle_state = BattleState.PLAYER_TURN
	player_turn_started.emit()
	player_menu.show()
	battle_ui.show()

func handle_player_attack() -> void:
	if current_battle_state == BattleState.ENDED or not is_instance_valid(enemy):
		return
	current_battle_state = BattleState.ANIMATING
	animation_turn_started.emit()
	
	var word_tiles: Array = battle_ui.word_placement.get_children()
	var crit_count = count_critical_tiles(word_tiles)
	var word_length = battle_ui.current_word.length()
	
	var final_damage = Data.player_attack_damage
	if crit_count > 0:
		final_damage = int(Data.player_attack_damage * (1.0 + (crit_count * CRIT_DAMAGE_MULTIPLIER)))
		print("CRITICAL HIT! Crits: ", crit_count, " | Damage: ", final_damage)
	
	if crit_count > 0:
		increase_rage(CRIT_RAGE_BOOST * crit_count)
		print("Crit rage bonus: +", CRIT_RAGE_BOOST * crit_count)
	
	arena.player_to_enemy_camera()
	await arena.player_reached_enemy
	battle_ui.show_damage_dealt(final_damage)
	Data.player_attacking.emit(final_damage)
	increase_rage(Data.player_attack_damage)
	
	await get_tree().create_timer(0.8).timeout
	arena.player_camera_back()
	Data.player_attack_damage = 0
	await get_tree().create_timer(1).timeout
	handle_enemy(crit_count, word_length)

func handle_enemy(crit_count: int = 0, word_length: int = 0) -> void:
	if current_battle_state == BattleState.ENDED or not is_instance_valid(enemy):
		return
	await get_tree().create_timer(0.2).timeout
	battle_ui.current_turn += 1
	current_battle_state = BattleState.ENEMY_TURN
	animation_turn_started.emit()
	player_menu.hide()
	
	#if crit_count == word_length and word_length >= CRIT_MIN_LENGTH_FOR_STUN:
	#	Data.rage_bar_changed.emit()
	#	start_player_turn()
	#	return
	
	var enemy_action = enemy.decide_action()
	var action_text = enemy.get_enemy_action_text()
	
	if enemy_action == Enemy.Action.CHARGE_WAIT:
		hand.hide()
		await arena.play_enemy_animation("charge")
		if dialog_manager:
			battle_ui.hide()
			await dialog_manager.show_dialog(action_text, 2.0)
		start_player_turn()
		return
	
	if enemy_action == Enemy.Action.SPECIAL_ATTACK:
		hand.hide()
		await arena.play_enemy_animation("special")
		battle_camera.screen_shake(1, 0.5)
		await enemy.execute_action(enemy_action)
		battle_ui.play_attack_effect(enemy_action)
		await get_tree().create_timer(0.6).timeout
		start_player_turn()
		return
	
	if current_defense_state == DefenseState.PERFECT:
		current_defense_state = DefenseState.NONE
		if enemy_action == Enemy.Action.NORMAL_ATTACK or enemy_action == Enemy.Action.CHARGE_ATTACK:
			await arena.enemy_to_player_attack()
			arena.play_enemy_animation("attack")
			await arena.enemy_reached_player
			tilt_camera_up(10.0)
			battle_camera.screen_shake(1, 0.3)
			await get_tree().create_timer(0.5).timeout
			tilt_camera_reset()
			start_player_turn()
			return
	
	var damage_multiplier = 1.0
	if current_defense_state == DefenseState.FAILED:
		damage_multiplier = fail_damage_reduction
		current_defense_state = DefenseState.NONE
	
	await arena.enemy_to_player_attack()
	arena.play_enemy_animation("attack")
	await arena.enemy_reached_player
	tilt_camera_up(30.0)
	battle_camera.screen_shake(4, 0.4)
	battle_ui.play_attack_effect(enemy_action)
	
	if enemy_action == Enemy.Action.CHARGE_ATTACK:
		battle_camera.screen_shake(8, 0.5)
	else:
		battle_camera.screen_shake(3, 0.3)
	
	hand.hide()
	enemy.damage_multiplier = damage_multiplier
	enemy.execute_action(enemy_action)
	
	await get_tree().create_timer(0.5).timeout
	tilt_camera_reset()
	
	if Data.player_current_health <= 0:
		Data.player_defeated.emit()
		return
	
	start_player_turn()

func _on_player_defeated() -> void:
	battle_ui.hide()
	current_battle_state = BattleState.ENDED
	get_tree().change_scene_to_file("res://scenes/death_screen.tscn")

func _on_monster_defeated() -> void:
	current_battle_state = BattleState.ENDED
	animation_turn_started.emit()
	battle_ui.hide()
	arena.play_enemy_animation("death")
	if dialog_manager and enemy:
		await dialog_manager.show_dialog(enemy.enemy_name + " has returned to nothing...", 4.0)
	
	if is_instance_valid(enemy):
		enemy.queue_free()
	
	get_tree().change_scene_to_file("res://scenes/end_demo.tscn")

func reset_grid() -> void:
	if current_battle_state == BattleState.ENDED:
		return
	handle_enemy()

func heal_player(heal: int) -> void:
	animation_turn_started.emit()
	print("Healing ", heal, "| Before: ", Data.player_current_health)
	Data.update_player_health(Data.player_current_health + heal)
	print("After heal:", Data.player_current_health)
	
	await get_tree().create_timer(1.0).timeout
	handle_enemy()

func _on_qte_success(defend: bool) -> void:
	if defend:
		current_defense_state = DefenseState.PERFECT
		handle_enemy()
		print("Perfect Block")

func _on_qte_counter() -> void:
	print("Counter Attack")
	current_battle_state = BattleState.ANIMATING
	animation_turn_started.emit()
	#fix bugs such as punch goes through even after failing or enemy does another action. only do counters against normal attacks
	current_defense_state = DefenseState.PERFECT
	await handle_enemy()
	hand.show()
	arena.player_to_enemy_camera()
	arena.play_hand_animation("punch")
	await arena.player_reached_enemy
	battle_ui.show_damage_dealt(counter_damage)
	Data.player_attacking.emit(counter_damage)
	await get_tree().create_timer(0.8).timeout
	arena.player_camera_back()
	hand.hide()
	
	Data.player_attack_damage = 0
	await get_tree().create_timer(1).timeout
	start_player_turn()

func _on_qte_failed() -> void:
	print("QTE Failed Take damage")
	current_defense_state = DefenseState.FAILED
	handle_enemy()

func increase_rage(amount: int) -> void:
	Data.current_rage = min(Data.current_rage + amount, Data.max_rage)
	Data.rage_bar_changed.emit()

func handle_player_ultimate() -> void:
	if current_battle_state == BattleState.ENDED or not is_instance_valid(enemy):
		return
	current_battle_state = BattleState.ANIMATING
	animation_turn_started.emit()
	var ultimate_damage: int = 367
	Data.player_attacking.emit(ultimate_damage)	
	battle_ui.show_damage_dealt(ultimate_damage)
	await get_tree().create_timer(2.5).timeout
	handle_enemy()

func count_critical_tiles(tiles: Array) -> int:
	var count:int = 0
	for tile in tiles:
		if tile.is_critical:
			count += 1
	return count

func apply_fear_debuff() -> void:
	current_debuff = Debuff.FEAR
	battle_ui.apply_feared_tiles()
	
	var dialog_box = battle_ui.get_node("DialogBoxManager")
	if dialog_box:
		battle_ui.hide()
		await dialog_box.show_dialog("Fear rushes inside your soul...", 2.0)

func apply_slime_debuff() -> void:
	current_debuff = Debuff.SLIMED
	battle_ui.apply_slimed_tiles()
	
	battle_ui.hide()
	var dialog_box = battle_ui.get_node("DialogBoxManager")
	if dialog_box:
		await dialog_box.show_dialog("It  threw something sticky...", 2.0)

func clear_debuff() -> void:
	if current_debuff != Debuff.NONE:
		print("Debuff Cleared")
		current_debuff = Debuff.NONE
		battle_ui.clear_debuff_tiles()

func tilt_camera_up(degrees: float) -> void:
	var radians = deg_to_rad(degrees)
	var tween = create_tween()
	tween.tween_property(battle_camera, "rotation:x", radians, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func tilt_camera_reset() -> void:
	var tween = create_tween()
	tween.tween_property(battle_camera, "rotation:x", 0.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
