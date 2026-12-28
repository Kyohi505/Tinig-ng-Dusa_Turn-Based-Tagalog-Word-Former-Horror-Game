extends Enemy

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
		# Much more likely to scream than continue charging
		if rand < 0.60:  # 60% chance to interrupt and scream
			has_used_special = true
			return Action.SPECIAL_ATTACK
		else:
			enemy_charge += 1
			if enemy_charge >= 2:
				enemy_attack_charged = true
			return Action.CHARGE_WAIT
	
	if turn > 10 and not has_used_special:
		has_used_special = true
		return Action.SPECIAL_ATTACK
	
	if turn > 10 and not has_used_charged:
		enemy_charge = 1
		return Action.CHARGE_WAIT
	
	# Heavily favor screaming over charging
	if rand < 0.50:
		return Action.NORMAL_ATTACK
	elif rand < 0.65:  # 15% charge (vs base 20%)
		enemy_charge = 1
		return Action.CHARGE_WAIT
	else:  # 35% scream (vs base 20%)
		has_used_special = true
		return Action.SPECIAL_ATTACK

func execute_special_attack() -> void:
	var arena = get_parent()
	var battle_manager = arena.get_node("BattleManager")
	battle_manager.apply_fear_debuff()
	print("[", enemy_name, "] SCREAMS! You are FEARED!")

func get_enemy_action_text() -> String:
	if enemy_attack_charged:
		return enemy_name + " is about to unleash a powerful attack"
	elif enemy_charge > 0:
		return enemy_name + " is building power..."
	return ""
