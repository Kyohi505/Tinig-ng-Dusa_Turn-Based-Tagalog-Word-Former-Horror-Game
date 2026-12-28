extends CharacterBody3D

const SPEED: float = 3.5
var step_threshold: float = 0.5
var step_distance: float = 0.0
@onready var sfx: AudioStreamPlayer2D = $SFX
@export var footstep_sfx: Array[AudioStream] = []

func _physics_process(delta: float) -> void:
	if SceneTransitions.is_blocked():
		return
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	var input_dir := Input.get_vector("left", "right", "forward", "backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		
		if is_on_floor():
			var move_dir = velocity.normalized()
			if direction.dot(move_dir) > 0.1:
				step_distance += velocity.length() * delta
				if step_distance >= step_threshold:
					play_footstep()
					step_distance = 0.0
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
	
	move_and_slide()

func play_footstep() -> void:
	if sfx.playing:
		return
	
	if footstep_sfx.is_empty():
		return
	
	sfx.stream = footstep_sfx.pick_random()
	sfx.volume_db = randf_range(-3.0, 0.0)
	sfx.play()
