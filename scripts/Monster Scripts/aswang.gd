extends Enemy

var is_flying: bool = false
var flying_turns: int = 0

func decide_action() -> Action:
	var turn = get_parent().get_node("BattleUi").current_turn
	var rand = randf()
	
	if turn < 2:
		return Action.NORMAL_ATTACK
	
	if enemy_attack_charged:
		enemy_attack_charged = false
		enemy_charge = 0
		has_used_charged = true
		return Action.CHARGE_ATTACK
	
	if enemy_charge > 0:
		if rand < 0.15:
			has_used_special = true
			is_flying = true
			flying_turns = 1
			return Action.SPECIAL_ATTACK
		else:
			enemy_charge += 1
			if enemy_charge >= 2:
				enemy_attack_charged = true
			return Action.CHARGE_WAIT
	
	if turn > 10 and not has_used_charged:
		enemy_charge = 1
		return Action.CHARGE_WAIT
	
	if turn > 10 and not has_used_special:
		has_used_special = true
		is_flying = true
		flying_turns = 1
		return Action.SPECIAL_ATTACK
	
	if rand < 0.60:
		return Action.NORMAL_ATTACK
	elif rand < 0.80:
		enemy_charge = 1
		return Action.CHARGE_WAIT
	else:
		has_used_special = true
		is_flying = true
		flying_turns = 1
		return Action.SPECIAL_ATTACK

func execute_special_attack() -> void:
	is_flying = true
	flying_turns = 1
	print("[", enemy_name, "] takes flight! It's hard to hit!")

func get_enemy_action_text() -> String:
	if is_flying:
		return enemy_name + " is flying high in the air!"
	elif enemy_attack_charged:
		return enemy_name + " is about to unleash a powerful attack"
	elif enemy_charge > 0:
		return enemy_name + " is building power..."
	return ""

# Handle flying duration - call this after each turn
func end_turn() -> void:
	if is_flying:
		flying_turns -= 1
		if flying_turns <= 0:
			is_flying = false
			print("[", enemy_name, "] lands on the ground!")
