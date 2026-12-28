extends Node3D
class_name Enemy

signal monster_defeated

enum Action { NORMAL_ATTACK, CHARGE_ATTACK, CHARGE_WAIT, SPECIAL_ATTACK}

@export var max_hp: int = 1000
@export var min_damage: int = 30
@export var max_damage: int = 60
@export var enemy_name: String = "Enemy"

var current_hp: int

var enemy_charge: int = 0
var enemy_attack_charged: bool = false
var enemy_charging: bool = false

var damage_multiplier: float = 1.0

var has_used_charged: bool = false
var has_used_special: bool = false

@onready var enemy_hp_bar: TextureProgressBar = $SubViewport/EnemyHpBar
@onready var hp_sprite: Sprite3D = $HPSprite

func _ready() -> void:
	current_hp = max_hp
	enemy_hp_bar.max_value = max_hp
	enemy_hp_bar.value = current_hp
	Data.player_attacking.connect(take_damage)

func take_damage(dmg: int) -> void:
	print("[ENEMY] Taking ", dmg, " damage! HP before: ", current_hp)
	current_hp -= dmg
	if current_hp <= 0:
		monster_defeated.emit()
		return
	print("[ENEMY] HP after: ", current_hp)
	hp_sprite.show()
	enemy_hp_bar.value = current_hp
	await  get_tree().create_timer(2.2).timeout
	hp_sprite.hide()

func decide_action() -> Action:
	var turn = get_parent().get_node("BattleUi").current_turn
	var rand = randf()
	print_debug("Decide_action: rand=", rand, " charge=", enemy_charge, " charged=", enemy_attack_charged)
	
	if turn < 5:
		return Action.NORMAL_ATTACK
	
	if enemy_attack_charged and enemy_charge >= 3:
		enemy_attack_charged = false
		enemy_charging = false
		return Action.CHARGE_ATTACK
	
	if enemy_charge > 0 :
		if rand < 0.15:
			has_used_special = true
			enemy_charging = false
			return Action.SPECIAL_ATTACK
		elif rand < 0.50:
			enemy_charging = false
			return Action.NORMAL_ATTACK
		else:
			enemy_charge += 1
			enemy_charging = true
			if  enemy_charge >= 3:
				enemy_attack_charged = true
			return Action.CHARGE_WAIT
	
	if turn > 9 and not has_used_charged:
		enemy_charge = 1
		enemy_charging = true
		return Action.CHARGE_WAIT
	
	if turn > 5 and not has_used_special:
		has_used_special = true
		return Action.SPECIAL_ATTACK
	
	if rand < 0.60:
		enemy_charging = false
		return Action.NORMAL_ATTACK
	elif rand < 0.80:
		enemy_charge = 1
		enemy_charging = true
		return Action.CHARGE_WAIT
	else:
		has_used_special = true
		enemy_charging = false
		return Action.SPECIAL_ATTACK

func execute_action(action: Action) -> void:
	match  action:
		Action.NORMAL_ATTACK:
			damage_player(1.0 * damage_multiplier)
		
		Action.CHARGE_WAIT:
			print("[", enemy_name, "] is charging... (", enemy_charge, "/3)")
		
		Action.CHARGE_ATTACK:
			damage_player(3.0 * damage_multiplier)
			enemy_attack_charged = false
			enemy_charge = 0
			has_used_charged = true
			enemy_charging = false
			print("[", enemy_name, "] UNLEASHES CHARGED ATTACK!")
		
		Action.SPECIAL_ATTACK:
			execute_special_attack()

func execute_special_attack() -> void:
	pass

func damage_player(damage_multiplier: float) -> void:
	var base_damage: int = randi_range(min_damage, max_damage)
	var final_damage = int(base_damage * damage_multiplier)
	var new_hp = Data.player_current_health - final_damage
	Data.update_player_health(new_hp)
	print("Enemy dealt ", final_damage, " damage (", damage_multiplier * 100, "%) - Player HP:", Data.player_current_health)

func get_enemy_action_text() -> String:
	if enemy_attack_charged:
		return enemy_name + " is about to unleash a powerful attack"
	
	elif enemy_charging:
		return enemy_name + " is building power for something..."
	
	return ""
