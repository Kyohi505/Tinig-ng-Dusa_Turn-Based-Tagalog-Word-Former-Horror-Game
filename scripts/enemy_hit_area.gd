extends Area3D

@export var enemy_scenes: PackedScene
@export var target_arena: String

var player_inside: Node3D = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		player_inside = body
		print("Player position on body entered enemy:" ,Data.player_pos_before_battle)
		call_deferred("start_battle")

func start_battle() -> void:
	Data.player_pos_before_battle = player_inside.global_position
	Data.player_basis_before_battle = player_inside.basis
	Data.battle_enemy_scenes = enemy_scenes
	get_tree().change_scene_to_file(target_arena)
