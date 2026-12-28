extends CanvasLayer

@onready var dialog_box: Panel = $DialogBox
@onready var dialog_label: Label = $DialogBox/DialogLabel
@onready var dialog_box_manager: CanvasLayer = $"."

func show_dialog(message: String, duration: float = 3.0) -> void:
	dialog_box_manager.show()
	dialog_label.text = message
	
	await get_tree().create_timer(duration).timeout
	dialog_box_manager.hide()
	
func show_enemy_action(enemy_name: String, action: String) -> void:
	pass
