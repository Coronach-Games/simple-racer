extends "res://player_car.gd"

# Rates are m/s², rad/s and inverse seconds. Presets never replace the car's state.
const TUNES: Array[Dictionary] = [
	{ "title": "ARCADE", "power": 16.0, "stop": 26.0, "yaw": 2.35, "grip": 15.0, "response": 18.0 },
	{ "title": "ROAD",   "power": 12.0, "stop": 18.0, "yaw": 1.65, "grip": 7.0,  "response": 6.0 },
	{ "title": "RALLY",  "power": 15.0, "stop": 20.0, "yaw": 2.15, "grip": 3.5,  "response": 8.0 },
	{ "title": "CHAOS",  "power": 24.0, "stop": 30.0, "yaw": 3.1,  "grip": 1.85, "response": 14.0 },
]
var preset: int = 0
var throttle: float = 0.0
var pedal: float = 0.0
var steer: float = 0.0
var lateral: float = 0.0
var sliding: bool = false
var handbrake: float = 0.0
var origin: Transform3D

func _ready() -> void:
	super()
	origin = global_transform
	_camera_arm.add_excluded_object(get_rid())
	_camera_arm.rotation.x = deg_to_rad(-17.0)
	var camera: Camera3D = $CameraArm/Camera3D
	camera.rotation = Vector3(deg_to_rad(-9.0), 0, 0)
	camera.fov = 66.0
	_bind_axis(&"lab_gas", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_bind_axis(&"lab_brake", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_bind_axis(&"lab_left", JOY_AXIS_LEFT_X, -1.0)
	_bind_axis(&"lab_right", JOY_AXIS_LEFT_X, 1.0)
	_bind_button(&"lab_slide", JOY_BUTTON_X, KEY_SPACE)
	_bind_button(&"lab_reverse", JOY_BUTTON_A, KEY_DOWN)
	_bind_button(&"lab_prev", JOY_BUTTON_LEFT_SHOULDER, KEY_Q)
	_bind_button(&"lab_next", JOY_BUTTON_RIGHT_SHOULDER, KEY_E)
	_bind_button(&"lab_reset", JOY_BUTTON_Y, KEY_R)
	_bind_button(&"lab_jump_lane", JOY_BUTTON_DPAD_UP, KEY_J)
	_bind_button(&"lab_stats", JOY_BUTTON_BACK, KEY_T)

func _bind_axis(action: StringName, axis: JoyAxis, sign_value: float) -> void:
	if InputMap.has_action(action): return
	InputMap.add_action(action, 0.12 if axis == JOY_AXIS_LEFT_X else 0.03)
	var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
	motion.device = -1
	motion.axis = axis
	motion.axis_value = sign_value
	InputMap.action_add_event(action, motion)

func _bind_button(action: StringName, button: JoyButton, key: Key) -> void:
	if InputMap.has_action(action): return
	InputMap.add_action(action)
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.device = -1
	pad.button_index = button
	InputMap.action_add_event(action, pad)
	var keyboard: InputEventKey = InputEventKey.new()
	keyboard.physical_keycode = key
	InputMap.action_add_event(action, keyboard)

func reset_car() -> void:
	global_transform = origin
	velocity = Vector3.ZERO
	current_speed = 0.0
	steer = 0.0
	lateral = 0.0
	handbrake = 0.0
	_body_mesh.rotation.z = 0.0
	reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed(&"lab_prev"): preset = wrapi(preset - 1, 0, TUNES.size())
	if Input.is_action_just_pressed(&"lab_next"): preset = (preset + 1) % TUNES.size()
	if Input.is_action_just_pressed(&"lab_reset") or position.y < -4.0: reset_car()
	if Input.is_action_just_pressed(&"lab_jump_lane"):
		reset_car()
		position.x = 24.0
		reset_physics_interpolation()
	throttle = maxf(Input.get_action_strength(&"move_forward"), Input.get_action_strength(&"lab_gas"))
	pedal = maxf(Input.get_action_strength(&"move_backward"), Input.get_action_strength(&"lab_brake"))
	var wheel: float = clampf(Input.get_axis(&"lab_left", &"lab_right") + Input.get_axis(&"move_left", &"move_right"), -1.0, 1.0)
	sliding = Input.is_action_pressed(&"lab_slide")
	step_drive(delta, wheel, Input.is_action_pressed(&"lab_reverse"))
	_body_mesh.rotation.z = steer * deg_to_rad(4.0)

func step_drive(delta: float, wheel: float, reversing: bool) -> void:
	var tune: Dictionary = TUNES[preset]
	var response: float = tune.response
	var yaw: float = tune.yaw
	var grip: float = tune.grip
	var stop: float = tune.stop
	var power: float = tune.power
	# Faster initial response, softer around the stick centre; full lock is unchanged.
	if preset == 0: wheel *= 0.75 + 0.25 * absf(wheel)
	steer = lerpf(steer, wheel, 1.0 - exp(-response * delta))
	handbrake = move_toward(handbrake, 1.0 if sliding else 0.0, (12.0 if sliding else 4.0) * delta)
	if not is_on_floor() or velocity.y > 0.0:
		# No tire forces in flight. Keep the velocity from the lip.
		velocity.y -= gravity_force * delta
		_resolve_motion()
		return
	var forward: float = velocity.dot(-basis.z)
	var speed: float = absf(forward)
	var yaw_scale: float = minf(speed / 7.0, 1.0) / (1.0 + speed / 35.0)
	rotate_y(-steer * yaw * yaw_scale * signf(forward) * delta)
	# Retain the world-space momentum through a turn, then bleed sideways slip.
	forward = velocity.dot(-basis.z)
	var side: float = velocity.dot(basis.x)
	var loose_grip: float = minf(1.25, grip * 0.18)
	side *= exp(-lerpf(grip, loose_grip, handbrake) * delta)
	if pedal > 0.0:
		forward = move_toward(forward, 0.0, pedal * stop * delta)
	elif reversing:
		forward = move_toward(forward, -max_speed_reverse, 9.0 * delta)
	elif throttle > 0.0:
		forward = move_toward(forward, max_speed_forward, throttle * power * delta)
	else:
		forward = move_toward(forward, 0.0, 3.0 * delta)
	if sliding: forward = move_toward(forward, 0.0, 8.0 * delta)
	velocity = -basis.z * forward + basis.x * side
	# Let move_and_slide climb the ramp. Apply the uphill tangent only at the
	# lip: an upward input on the slope itself breaks Godot's floor contact.
	var normal: Vector3 = get_floor_normal()
	var launch: float = -velocity.dot(normal) / normal.y
	velocity.y = -gravity_force * delta
	_resolve_motion()
	# At the crest the car's flat bottom can still touch the lip for a few frames.
	if launch > 0.0 and (not is_on_floor() or get_floor_normal().y > 0.999):
		velocity.y = launch

func _resolve_motion() -> void:
	var hit: bool = move_and_slide()
	if hit and is_on_wall(): velocity *= 1.0 - collision_speed_loss
	current_speed = velocity.dot(-basis.z)
	lateral = velocity.dot(basis.x)
