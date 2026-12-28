extends CanvasLayer

signal reset_grid_button_request
signal heal_button_request(heal: int)

const tile_size: int = 64
const letter_tile_scene: PackedScene = preload("res://scenes/letter_tile.tscn")

@onready var letter_grid: Node2D = $TileAttack/LetterGrid
@onready var word_placement: Node2D = $TileAttack/WordPlacement
@onready var tile_attack: CanvasLayer = $TileAttack
@onready var player_menu: Control = $PlayerMenu

@onready var button_heal: TextureButton = $PlayerMenu/ButtonHeal
@onready var button_reset_grid: TextureButton = $PlayerMenu/ButtonResetGrid

@onready var button_confirm: TextureButton = $ButtonConfirm
@onready var button_rage_confirm: TextureButton = $ButtonRageConfirm

@onready var health_bar: TextureProgressBar = $Bars/HealthBar
@onready var rage_bar: TextureProgressBar = $"Bars/2ndBar/RageBar"

@onready var sfx_player: AudioStreamPlayer2D = $SFXPlayer
const sfx_clicked = preload("res://assets/sounds/clicked.mp3")
const sfx_tile_put = preload("res://assets/sounds/tile_put.wav")
const sfx_tile_back = preload("res://assets/sounds/tile_back.wav")
const battle_music = preload("res://assets/sounds/music/kanaizo - battle-loop.wav")

signal qte_success(defend: bool)
signal qte_failed()
signal qte_counter()
@onready var qte_container: Control = $QTEContainer
@onready var qte_markers: Node2D = $QTEContainer/QTEMarkers
@onready var qte_word_placement: Node2D = $QTEContainer/QTEWordPlacement
@onready var qte_timer_label: Label = $QTEContainer/QTETimerLabel
var qte_active: bool = false
var qte_target_word: String
var qte_timer: float

var heal_mode: bool = false
var crit_mode: bool = false

var current_word: String

var arena: Node
var battle_manager: Node
var enemy: Node3D
var hand: AnimatedSprite3D

const CRIT_SPAWN_TURN: int = 6
const CRIT_SPAWN_RATE: float = 0.35

const CHARGING_START_TURN: int = 5
var current_turn: int = 0

enum Debuff { NONE, FEAR, SLIMED }
var current_debuff: Debuff = Debuff.NONE
var disabled_tiles: Array[LetterTile] = []
var slimed_pairs: Array = []

var ui_block_count: int = 0
var tile_blocked: bool = false
var processing_exit: bool = false

var current_animation: String = ""
var hand_animation_playing: bool = false

@onready var enemy_screen_effects: AnimatedSprite2D = $EnemyScreenEffects

@onready var damage_taken: Label = $DamageNumbers/DamageTaken
@onready var damage_dealt: Label = $DamageNumbers/DamageDealt

func _ready() -> void:
	arena = get_parent()
	battle_manager = arena.get_node("BattleManager")
	enemy = arena.enemy
	hand = arena.get_node("BattleCamera/HandAnimation")
	fill_letter_grid()
	
	health_bar.max_value = Data.player_max_health
	Data.player_health_changed.connect(update_health_bar)
	update_health_bar()
	
	Data.player_took_damage.connect(show_damage_taken)
	
	rage_bar.max_value = Data.max_rage
	Data.rage_bar_changed.connect(update_rage_bar)
	update_rage_bar()
	
	if arena and battle_manager and battle_manager.has_signal("player_turn_started"):
		battle_manager.player_turn_started.connect(_on_player_turn_started)
	if arena and battle_manager and battle_manager.has_signal("animation_turn_started"):
		battle_manager.animation_turn_started.connect(_on_animation_turn_started)
	
	enemy_screen_effects.animation_finished.connect(_on_enemy_attack_finished)
	hand.animation_finished.connect(_on_hand_animation_finished)

func fill_letter_grid() -> void:
	randomize()
	
	var should_spawn_crits = current_turn >= CRIT_SPAWN_TURN
	var crit_rate = CRIT_SPAWN_RATE
	
	print("=== GRID SPAWN ===")
	print("Current turn: ", current_turn)
	print("Should spawn crits: ", should_spawn_crits)
	print("Crit rate: ", crit_rate)
	var crit_count: int = 0
	
	for i in range(5):
		for j in range(6):
			var tile: LetterTile = letter_tile_scene.instantiate()
			letter_grid.add_child(tile)
			
			tile.tile_clicked.connect(_on_tile_clicked.bind(tile))
			tile.position = Vector2(i * tile_size, j * tile_size)
			tile.box_position = tile.position
			
			if should_spawn_crits and randf() < crit_rate:
				tile.set_critical(true)
				crit_count += 1
				print("CRIT SPAWNED at position: ", i, ",", j)
				
	print("Total crits spawned: ", crit_count)
	print("==================")

func _on_tile_clicked(tile: LetterTile) -> void:
	var start_pos: Vector2 = tile.global_position
	var partner = tile.slime_partner
	
	var is_from_grid = tile.get_parent() == letter_grid
	
	if is_from_grid:
		move_tile_to_word(tile, start_pos)
		
		if partner != null and partner.get_parent() == letter_grid:
			move_tile_to_word(partner, start_pos)
			unblock_ui()
		arrange_word_tiles()
	else:
		move_tile_to_grid(tile, start_pos)
		
		if partner != null and partner.get_parent() == word_placement:
			move_tile_to_grid(partner, start_pos)
		arrange_word_tiles()
	check_word()

func move_tile_to_word(tile: LetterTile, start_pos: Vector2) -> void:
	block_ui()
	play_sound(sfx_tile_put)
	letter_grid.remove_child(tile)
	word_placement.add_child(tile)
	tile.global_position = start_pos

func move_tile_to_grid(tile: LetterTile, start_pos: Vector2) -> void:
	block_ui()
	tile.hide_flame()
	play_sound(sfx_tile_back)
	word_placement.remove_child(tile)
	letter_grid.add_child(tile)
	tile.global_position = start_pos
	
	await tween_back(tile, start_pos)
	unblock_ui()

func tween_back(tile: LetterTile, start_pos: Vector2) -> void:
	var target_global = letter_grid.to_global(tile.box_position)
	
	var tween = create_tween()
	tween.tween_property(tile, "global_position", target_global, 0.08).from(start_pos).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	await tween.finished
	tile.position = tile.box_position

func arrange_word_tiles() -> void:
	var children: Array = word_placement.get_children()
	var count: int = children.size()
	if count == 0:
		return
	
	var tween = create_tween()
	tween.set_parallel(true)
	
	for i in range(count):
		var tile: Node2D = children[i]
		var target_x: float = (i - float(count) / 2.0) * tile_size
		var target_pos: Vector2 = Vector2(target_x, 0 )
		tween.tween_property(tile, "position", target_pos, 0.2)
	
	tween.finished.connect(func():
		unblock_ui()
	)

func check_word() -> void:
	current_word = ""
	for tile in word_placement.get_children():
		current_word += tile.get_letter()
	print("current word: ", current_word)
	
	var word_length = current_word.length()
	var all_crit = check_all_crit_in_word()
	
	if Data.dictionary.has(current_word.to_lower()):
		var tile_count = word_placement.get_children().size()
		for tile in word_placement.get_children():
			tile.show_flame_for_word(tile_count, heal_mode, all_crit)
		print(current_word, " is valid")
		button_confirm.show()
	else:
		button_confirm.hide()
		for tile in word_placement.get_children():
			tile.hide_flame()

func clear_word() -> void:
	var used_position: Array[Vector2] = []
	var tiles_to_clear = word_placement.get_children().duplicate()
	
	for tile in tiles_to_clear:
		used_position.append(tile.box_position)
		word_placement.remove_child(tile)
		tile.queue_free()
	
	await get_tree().create_timer(0.25).timeout
	
	var should_spawn_crits = current_turn >= CRIT_SPAWN_TURN
	var crit_rate = CRIT_SPAWN_RATE
	
	for pos in used_position:
		var new_tile = letter_tile_scene.instantiate()
		new_tile.position = pos
		new_tile.box_position = pos
		letter_grid.add_child(new_tile)
		new_tile.pick_random_letter()
		new_tile.tile_clicked.connect(_on_tile_clicked.bind(new_tile))
		
		if should_spawn_crits and randf() < crit_rate:
			new_tile.set_critical(true)
	
	crit_mode = false
	current_word = ""
	arrange_word_tiles()

func cancel_word() -> void:
	var saved_tiles: Array[LetterTile] = []
	for tile in word_placement.get_children():
		saved_tiles.append(tile)
		word_placement.remove_child(tile)
		print("Cancel - tile before add to grid: ", tile.global_position)
	
	for tile in saved_tiles:
		tile.hide_flame()
		letter_grid.add_child(tile)
		tile.position = tile.box_position
		print("Cancel - tile after add to grid: ", tile.global_position, " at box_pos: ", tile.box_position)
	
	crit_mode = false
	current_word = ""

func reset_word() -> void:
	var tiles_to_clear = letter_grid.get_children()
	for tile in tiles_to_clear:
		letter_grid.remove_child(tile)
		tile.queue_free()
	
	battle_manager.clear_debuff()
	current_turn += 1
	fill_letter_grid()

func _on_button_attack_pressed() -> void:
	play_sound(sfx_clicked)
	player_menu.hide()
	button_rage_confirm.disabled = true
	
	hand.show()
	hand_animation_playing = true
	current_animation = "open_tile_grid"
	await arena.play_hand_animation("open_tile_grid")
	
	current_animation = "hold_tiles"
	arena.play_hand_animation("hold_tiles")
	
	hand_animation_playing = false
	button_rage_confirm.disabled = false

func _on_button_confirm_pressed() -> void:
	if processing_exit:
		return
	
	play_sound(sfx_clicked)
	tile_blocked = true
	button_rage_confirm.disabled = true
	if Data.dictionary.has(current_word.to_lower()):
		current_turn += 1
		play_sound(sfx_clicked)
		
		var word_length = current_word.length()
		var word_value = word_length * 10
		
		if heal_mode:
			button_confirm.hide()
			hand_animation_playing = true
			current_animation = "before_punch"
			await arena.play_hand_animation("before_punch")
			var health_value: int = word_value + 30
			hand.hide()
			tile_attack.visible = false
			hand_animation_playing = false
			current_animation = ""
			heal_button_request.emit(health_value)
			print("healed ", health_value)
		else:
			Data.player_attack_damage = word_value
			
			if arena and battle_manager and battle_manager.has_method("handle_player_attack"):
				button_confirm.hide()
				
				hand_animation_playing = true
				current_animation = "before_punch"
				await arena.play_hand_animation("before_punch")
				
				tile_attack.visible = false
				hand_animation_playing = false
				current_animation = ""
				battle_manager.handle_player_attack()
				hand_animation_playing = true
				current_animation = "punch"
				await arena.play_hand_animation("punch")
				hand.hide()
				hand_animation_playing = false
		
		if Data.current_rage >= Data.max_rage:
			button_rage_confirm.disabled = false
			button_rage_confirm.show()
		
		heal_mode = false
		clear_word()
		tile_blocked = false
		button_rage_confirm.disabled = false
		await get_tree().create_timer(1).timeout

func _on_button_reset_grid_pressed() -> void:
	play_sound(sfx_clicked)
	button_rage_confirm.disabled = true
	reset_word()
	player_menu.hide()
	hand.show()
	hand_animation_playing = true
	current_animation = "reset_tiles"
	await arena.play_hand_animation("reset_tiles")
	reset_grid_button_request.emit()
	Data.decrease_rage(randi_range(30, 50))
	button_rage_confirm.hide()
	hand_animation_playing = false
	hand.hide()
	button_rage_confirm.disabled = false

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("exit"):
		await get_tree().create_timer(0.25).timeout
		if qte_active:
			return
		
		if hand_animation_playing:
			return
		
		if current_animation in ["before_punch", "punch", "super"]:
			return
		
		if tile_blocked:
			return
		
		if ui_block_count > 0:
			return
		
		if tile_attack.visible:
			button_confirm.hide()
			hand_animation_playing = true
			current_animation = "close_tile_grid"
			await arena.play_hand_animation("close_tile_grid")
			hand.hide()
			
			tile_attack.visible = false 
			button_confirm.hide()
			hand_animation_playing = false
			current_animation = ""
		
		heal_mode = false
		cancel_word()
		player_menu.show()

func _on_button_heal_pressed() -> void:
	play_sound(sfx_clicked)
	heal_mode = true
	button_rage_confirm.disabled = true
	player_menu.hide()
	
	hand.show()
	hand_animation_playing = true
	current_animation = "open_tile_grid"
	await arena.play_hand_animation("open_tile_grid")
	
	current_animation = "hold_tiles"
	arena.play_hand_animation("hold_tiles")
	
	hand_animation_playing = false
	button_rage_confirm.disabled = false

func update_health_bar() -> void:
	if not is_inside_tree():
		return
	
	health_bar.value = Data.player_current_health

func update_rage_bar() -> void:
	if not is_inside_tree():
		return
	
	rage_bar.value = Data.current_rage

func play_sound(sound: AudioStream) -> void:
	sfx_player.stream = sound
	sfx_player.play()

func _on_player_turn_started() -> void:
	ui_block_count = 0

func _on_animation_turn_started() -> void:
	block_ui()

func _on_button_defend_pressed() -> void:
	button_rage_confirm.disabled = true
	play_sound(sfx_clicked)
	current_turn += 1
	
	player_menu.hide()
	hand.show()
	hand_animation_playing = true
	current_animation = "defend"
	await arena.play_hand_animation("defend")
	
	current_animation = "defend_hold"
	arena.play_hand_animation("defend_hold")
	hand_animation_playing = false
	
	start_qte_defend()

func start_qte_defend() -> void:
	qte_active = true
	var word_choice = randi() % 100
	
	if word_choice < 80:
		qte_target_word = "DEPENSA"
		qte_timer = 4
	else:
		qte_target_word = "PALAG"
		qte_timer = 3
	
	player_menu.hide()
	qte_container.show()
	fill_qte_markers()

func fill_qte_markers() -> void:
	for child in qte_word_placement.get_children():
		child.queue_free()
	for marker in qte_markers.get_children():
		for child in marker.get_children():
			child.queue_free()
	
	var letters = qte_target_word.split("")
	letters = Array(letters)
	letters.shuffle()
	
	for i in range(letters.size()):
		var marker = qte_markers.get_child(i)
		var tile = letter_tile_scene.instantiate()
		
		marker.add_child(tile)
		tile.position = Vector2.ZERO
		
		tile.set_letter(letters[i])
		tile.tile_clicked.connect(_on_qte_tile_clicked.bind(tile))

func _on_qte_tile_clicked(tile: LetterTile) -> void:
	var start_pos: Vector2 = tile.global_position
	
	if tile.get_parent().get_parent() == qte_markers:
		play_sound(sfx_tile_put)
		tile.get_parent().remove_child(tile)
		qte_word_placement.add_child(tile)
		tile.global_position = start_pos
		arrange_qte_tiles()
		check_qte_word()
	else:
		play_sound(sfx_tile_back)
		qte_word_placement.remove_child(tile)
		
		for marker in qte_markers.get_children():
			if marker.get_child_count() == 0:
				marker.add_child(tile)
				tween_back_qte(tile, start_pos, marker.global_position)
				tile.position = Vector2.ZERO
				break
		arrange_qte_tiles()

func tween_back_qte(tile: LetterTile, start_pos: Vector2, marker_pos: Vector2) -> void:
	var local_tween = create_tween()
	var target_local_pos = Vector2.ZERO
	local_tween.tween_property(tile, "position", target_local_pos, 0.2).from(start_pos - marker_pos)

func arrange_qte_tiles() -> void:
	var children: Array = qte_word_placement.get_children()
	if children.size() == 0:
		return
	var local_tween = create_tween()
	local_tween.set_parallel(true)
	
	for i in range(children.size()):
		var tile: Node2D = children[i]
		var target_x: float = (i - float(children.size()) / 2.0) * tile_size
		local_tween.tween_property(tile, "position", Vector2(target_x, 0), 0.2)

func check_qte_word() -> void:
	var formed_word: String
	for tile in qte_word_placement.get_children():
		formed_word += tile.get_letter()
	
	print("QTE ", formed_word)
	if formed_word == "DEPENSA":
		end_qte()
		qte_success.emit(true)
	elif formed_word == "PALAG":
		end_qte()
		qte_counter.emit()

func end_qte() -> void:
	qte_active = false
	button_rage_confirm.disabled = false
	qte_container.hide()
	
	for marker in qte_markers.get_children():
		for child in marker.get_children():
			child.queue_free()
	for child in qte_word_placement.get_children():
		child.queue_free()

func _process(delta: float) -> void:
	if qte_active:
		qte_timer -= delta
		qte_timer_label.text = "%.1f" % qte_timer
		if qte_timer <= 0:
			print("QTE timeout")
			end_qte()
			qte_failed.emit()
			qte_active = false

func _on_button_rage_confirm_pressed() -> void:
	if processing_exit:
		return
	if ui_block_count > 0:
		return
	button_rage_confirm.disabled = true
	button_rage_confirm.hide()
	if tile_attack.visible:
		hand.hide()
		button_confirm.hide()
		tile_attack.visible = false
		cancel_word()
		
	player_menu.hide()
	hand_animation_playing = true
	hand.show()
	current_animation = "super"
	await arena.play_hand_animation("super")
	hand.hide()
	hand_animation_playing = false
	current_animation = ""
	
	current_turn += 1
	
	Data.current_rage = 0
	update_rage_bar()
	
	battle_manager.handle_player_ultimate()

func apply_feared_tiles() -> void:
	current_debuff = Debuff.FEAR
	disabled_tiles.clear()
	
	var all_tiles = letter_grid.get_children()
	all_tiles.shuffle()
	
	var count = randi_range(3, 5)
	for i in range(min(count, all_tiles.size())):
		var tile: LetterTile = all_tiles[i]
		tile.is_disabled = true
		disabled_tiles.append(tile)
	
	print("FEAR: Disabled ", disabled_tiles.size(), " tiles")

func apply_slimed_tiles() -> void:
	current_debuff = Debuff.SLIMED
	
	var max_pairs = randi_range(1, 5)
	
	var all_tiles = letter_grid.get_children()
	if all_tiles.size() < 2:
		return
	
	var tile_map := {}
	for tile in all_tiles:
		var key = Vector2i(int(tile.box_position.x / tile_size), int(tile.box_position.y / tile_size))
		tile_map[key] = tile
	
	var cols = 5
	var rows = 6
	var coords := []
	for key in tile_map.keys():
		coords.append(key)
	coords.shuffle()
	
	var pairs_created = 0
	var used := {}
	
	for pair in slimed_pairs:
		if is_instance_valid(pair[0]) and is_instance_valid(pair[1]):
			var key0 = Vector2i(int(pair[0].box_position.x / tile_size), int(pair[0].box_position.y / tile_size))
			var key1 = Vector2i(int(pair[1].box_position.x / tile_size), int(pair[1].box_position.y / tile_size))
			used[key0] = true
			used[key1] = true
	
	for coord in coords:
		if pairs_created >= max_pairs:
			break
		if used.has(coord):
			continue
		
		var x = coord.x
		var y = coord.y
		
		var tile1: LetterTile = tile_map.get(coord)
		if tile1 == null or tile1.slime_partner != null:
			continue
		
		var partner: LetterTile = null
		
		if x + 1 < cols:
			var right_coord = Vector2i(x + 1, y)
			if not used.has(right_coord):
				partner = get_tile_at(tile_map, x + 1, y)
				if partner != null and partner.slime_partner != null:
					partner = null
		
		if partner == null and x - 1 >= 0:
			var left_coord = Vector2i(x - 1, y)
			if not used.has(left_coord):
				partner = get_tile_at(tile_map, x - 1, y)
				if partner != null and partner.slime_partner != null:
					partner = null
		
		if partner != null:
			var key_partner = Vector2i(int(partner.box_position.x / tile_size), int(partner.box_position.y / tile_size))
			
			if tile1.slime_partner == null and partner.slime_partner == null:
				tile1.slime_partner = partner
				partner.slime_partner = tile1
				
				tile1.set_slimed(true)
				partner.set_slimed(true)
				
				used[coord] = true
				used[key_partner] = true
				
				slimed_pairs.append([tile1, partner])
				pairs_created += 1

func get_tile_at(tile_map: Dictionary, grid_x: int, grid_y: int) -> LetterTile:
	var k = Vector2i(grid_x, grid_y)
	if tile_map.has(k):
		return tile_map[k]
	return null

func clear_debuff_tiles() -> void:
	if current_debuff == Debuff.FEAR:
		for tile in disabled_tiles:
			if is_instance_valid(tile):
				tile.is_disabled = false
		disabled_tiles.clear()
	
	elif current_debuff == Debuff.SLIMED:
		for pair in slimed_pairs:
			if is_instance_valid(pair[0]):
				pair[0].slime_partner = null
				pair[0].set_slimed(false)
			if is_instance_valid(pair[1]):
				pair[1].slime_partner = null
				pair[1].set_slimed(false)
		slimed_pairs.clear()
	
	current_debuff = Debuff.NONE

func check_all_crit_in_word() -> bool:
	var tiles = word_placement.get_children()
	for tile in tiles:
		if not tile.is_critical:
			crit_mode = false
			return false
	
	crit_mode = true
	return true

func block_ui() -> void:
	print(ui_block_count)
	ui_block_count += 1

func unblock_ui() -> void:
	ui_block_count -= 1
	print(ui_block_count)
	if ui_block_count < 0:
		ui_block_count = 0

func play_attack_effect(enemy_action: Enemy.Action) -> void:
	if enemy_action == Enemy.Action.SPECIAL_ATTACK:
		return
	
	enemy_screen_effects.visible = true
	enemy_screen_effects.z_index = 100
	
	match enemy_action:
		Enemy.Action.NORMAL_ATTACK:
			enemy_screen_effects.play("normal")
			
		Enemy.Action.CHARGE_ATTACK:
			enemy_screen_effects.play("charged")
		
		Enemy.Action.SPECIAL_ATTACK:
			enemy_screen_effects.play("special")

func _on_enemy_attack_finished():
	enemy_screen_effects.visible = false

func _on_hand_animation_finished() -> void:
	current_animation = ""

func show_damage_dealt(amount: int) -> void:
	damage_dealt.text = str(amount)
	damage_dealt.modulate = Color.WHITE
	damage_dealt.visible = true
	
	var tween = create_tween().set_parallel(false)
	tween.tween_property(damage_dealt, "position:y", damage_dealt.position.y - 60, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(damage_dealt, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tween.tween_callback(func():
		damage_dealt.visible = false
		damage_dealt.position.y += 60
	)

func show_damage_taken(amount: int) -> void:
	damage_taken.text = "-" + str(amount)
	damage_taken.modulate = Color.ORANGE_RED
	damage_taken.visible = true
	
	var tween = create_tween().set_parallel(false)
	tween.tween_property(damage_taken, "position:y", damage_taken.position.y - 60, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(damage_taken, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tween.tween_callback(func():
		damage_taken.visible = false
		damage_taken.position.y += 60
	)
