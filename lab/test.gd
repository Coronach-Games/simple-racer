extends SceneTree

const Driver = preload("res://lab/drive.gd")
const Display = preload("res://lab/display.gd")
var errors: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		errors += 1

func _axis(axis: JoyAxis, amount: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = amount
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _tap(button: JoyButton) -> void:
	for state: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = state
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await physics_frame
		await process_frame

func _run() -> void:
	var scene: Node = preload("res://lab/lab.tscn").instantiate()
	root.add_child(scene)
	var car: Driver = scene.get_node("Car") as Driver
	var hud: Display = scene.get_node("Display") as Display
	for i: int in 30: await physics_frame
	_check(car.is_on_floor(), "Spawn must settle on the pad")
	_check(car.preset == 0, "Start on Arcade")
	await _tap(JOY_BUTTON_RIGHT_SHOULDER)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.5)
	for i: int in 60: await physics_frame
	var half: float = car.current_speed
	_check(half > 5.0 and half < 7.0, "Road half throttle should reach ~6 m/s after a second")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	for i: int in 60: await physics_frame
	_check(absf(car.current_speed - half - 12.0) < 0.5, "Full throttle should add 12 m/s")
	_axis(JOY_AXIS_LEFT_X, 1.0)
	for i: int in 12: await physics_frame
	_check(car.steer > 0.5 and car.throttle == 1.0 and absf(car.lateral) > 0.1, "Steering must preserve full throttle and induce slip")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	var before: float = car.current_speed
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.5)
	for i: int in 12: await physics_frame
	_check(car.current_speed < before - 1.0 and car.current_speed > before - 3.0, "Proportional brake")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	for expected: int in [2,3,0,1]:
		await _tap(JOY_BUTTON_RIGHT_SHOULDER)
		_check(car.preset == expected and car.current_speed > 1.0, "Switch and wrap while moving")
	await _tap(JOY_BUTTON_LEFT_SHOULDER)
	_check(car.preset == 0, "Previous preset")
	await _tap(JOY_BUTTON_BACK)
	_check(hud.stats.visible and hud.stats.text.contains("Lateral"), "Telemetry should toggle on")
	await _tap(JOY_BUTTON_Y)
	_check(car.current_speed == 0.0 and car.position.z == 100.0 and car.preset == 0, "Reset keeps tune")
	car.velocity = -car.basis.z * car.max_speed_forward
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	for i: int in 3: await physics_frame
	_check(is_equal_approx(car.current_speed, car.max_speed_forward), "Top speed must not clamp to reverse limit")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	car.reset_car()
	car.velocity = Vector3.FORWARD * 20.0
	_axis(JOY_AXIS_LEFT_X, 1.0)
	for i: int in 4: await physics_frame
	_check(car.steer > 0.61, "Arcade should respond sooner than the original tune")
	for i: int in 10: await physics_frame
	var planted: float = absf(car.lateral)
	Input.action_press(&"lab_slide")
	for i: int in 16: await physics_frame
	_check(absf(car.lateral) > 2.5 * planted, "Slide must break traction even on Arcade")
	_check(hud.has_node("Feedback") and (hud.get_node("Feedback") as Label).text.contains("SLIP"), "Show actual slip, not just the button press")
	Input.action_release(&"lab_slide")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	await _tap(JOY_BUTTON_DPAD_UP)
	_check(car.position.x == 24.0 and car.position.z == 100.0, "Jump lane shortcut")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	var peak: float = 0.0
	var airborne: int = 0
	for i: int in 330:
		await physics_frame
		peak = maxf(peak, car.position.y)
		if not car.is_on_floor() and car.position.z < 10.0: airborne += 1
	_check(peak > 6.0 and airborne > 25, "Ramp should launch the car above the lip")
	_check(car.is_on_floor() and car.position.z < -20.0, "Land beyond the jump")
	print("Jump peak %.2f m, air frames %d" % [peak, airborne])
	print("Lab checks: %d failures" % errors)
	quit(1 if errors else 0)
