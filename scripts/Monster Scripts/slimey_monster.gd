extends Enemy

func execute_special_attack() -> void:
	var arena = get_parent()
	var battle_manager = arena.get_node("BattleManager")	
	battle_manager.apply_slime_debuff()

func get_enemy_action_text() -> String:
	if enemy_attack_charged:
		return enemy_name + " is about to unleash a powerful attack"
	
	elif enemy_charging:
		return enemy_name + " is charging up power"
	
	return ""
