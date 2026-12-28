extends Camera3D

var shake_intensity: float = 0.0
var active_shake_time: float = 0.0

var shake_decay: float = 5.0

var shake_time: float = 0.0
var shake_time_speed: float = 20.0

var noise = FastNoiseLite.new()

func _process(delta: float) -> void:
	if active_shake_time > 0:
		shake_time += delta * shake_time_speed
		active_shake_time -= delta
		
		var shake_x = noise.get_noise_3d(shake_time, 0, 0) * shake_intensity
		var shake_y = noise.get_noise_3d(0, shake_time, 0) * shake_intensity
		
		h_offset = shake_x
		v_offset = shake_y
		
		shake_intensity = max(shake_intensity - shake_decay * delta, 0)
	else:
		h_offset = lerp(h_offset, 0.0, 10.5 * delta)
		v_offset = lerp(v_offset, 0.0, 10.5 * delta)

func screen_shake(intensity: int, time: float) -> void:
	randomize()
	noise.seed = randi()
	noise.frequency = 2.0
	
	shake_intensity = intensity
	active_shake_time = time
	shake_time = 0.0
