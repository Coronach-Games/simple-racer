extends CanvasLayer

const Driver = preload("res://lab/drive.gd")
@onready var car: Driver = $"../Car"
var stats: Label
var speed: Label
var tune: Label
var feedback: Label

func _ready() -> void:
	tune = _label(Vector2(22,20), 22, Color("62f2d0"))
	stats = _label(Vector2(22,80), 17, Color.WHITE)
	stats.visible = false
	feedback = _label(Vector2.ZERO, 19, Color("ffb764"))
	feedback.name = "Feedback"
	feedback.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 22)
	feedback.grow_horizontal = Control.GROW_DIRECTION_BOTH
	speed = _label(Vector2(-22,20), 26, Color.WHITE)
	speed.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
	speed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var guide: Label = _label(Vector2.ZERO, 15, Color("fff3d8"))
	guide.text = "RT / W  Gas    LT / S  Brake    Stick / AD  Steer    X / Space  Slide    A / ↓  Reverse    Y / R  Reset    ↑ D-pad / J  Jump lane    View / T  Data"
	guide.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 18)
	_refresh()

func _label(pos: Vector2, font_size: int, tint: Color) -> Label:
	var label: Label = Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("101827ed")
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12.0)
	label.add_theme_stylebox_override("normal", style)
	add_child(label)
	return label

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed(&"lab_stats"): stats.visible = not stats.visible
	_refresh()

func _refresh() -> void:
	tune.text = "LB / Q    ‹    %s    ›    RB / E" % Driver.TUNES[car.preset].title
	var kmh: float = Vector2(car.current_speed, car.lateral).length() * 3.6
	speed.text = "%s%03d km/h" % ["R  " if car.current_speed < -0.1 else "", roundi(kmh)]
	var slip: float = rad_to_deg(atan2(car.lateral, absf(car.current_speed))) if kmh > 1.0 else 0.0
	var cues: Array[String] = []
	if not car.is_on_floor():
		cues.append("AIR")
	else:
		if car.sliding: cues.append("HANDBRAKE")
		if absf(slip) >= 8.0 and absf(car.lateral) > 1.0:
			cues.append("SLIP  %+.0f°" % slip)
	feedback.visible = not cues.is_empty()
	feedback.text = "   /   ".join(cues)
	if stats.visible:
		stats.text = ("CORONACH    /    LAB  03\n\nThrottle   %3.0f%%\nBrake       %3.0f%%\nSteer       %+.0f%%\nLateral     %+.1f m/s\nSlip           %+.1f°\n%s   ·   %d Hz" % [car.throttle * 100.0, car.pedal * 100.0, car.steer * 100.0, car.lateral, slip, "Ground" if car.is_on_floor() else "Air", Engine.physics_ticks_per_second])
