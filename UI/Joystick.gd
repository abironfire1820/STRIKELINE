extends Control
class_name Joystick

# Floating left-thumb joystick (PRD §9.2): appears where the finger lands in its zone,
# dead zone 0.12, response exponent 1.15, knob returns in 0.08 s, auto-sprint latch at 0.92.

signal moved(output: Vector2)
signal sprint_latched(on: bool)

const UiThemeScript = preload("res://UI/UiTheme.gd")
const SafeAreaScript = preload("res://Core/SafeArea.gd")
const HudLayoutScript = preload("res://Core/HudLayout.gd")

var base_radius: float = 75.0
var knob_radius: float = 34.0
var dead_zone: float = 0.12
var response_exponent: float = 1.15
var sprint_threshold: float = 0.92
var return_seconds: float = 0.08
var fixed_mode: bool = false
var zone: Rect2 = Rect2(0, 252, 512, 468)
var default_center: Vector2 = Vector2(170, 560)
var auto_sprint: bool = true
var crouched: bool = false

var active: bool = false
var finger: int = -1
var center: Vector2 = Vector2.ZERO
var knob_offset: Vector2 = Vector2.ZERO
var output: Vector2 = Vector2.ZERO
var is_sprint_latched: bool = false
var _releasing: bool = false
var _release_elapsed: float = 0.0
var _release_from: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func setup(
	element_center: Vector2,
	ring_radius: float,
	knob_size_radius: float,
	control_data: Dictionary
) -> void:
	default_center = element_center
	base_radius = ring_radius
	knob_radius = knob_size_radius
	dead_zone = float(control_data.get("joystick_deadzone", 0.12))
	response_exponent = float(control_data.get("joystick_response_exponent", 1.15))
	sprint_threshold = float(control_data.get("joystick_sprint_latch", 0.92))
	return_seconds = float(control_data.get("joystick_return_seconds", 0.08))
	fixed_mode = bool(control_data.get("fixed_joystick_default", false))
	auto_sprint = bool(control_data.get("auto_sprint_default", true))
	var viewport: Vector2 = HudLayoutScript.viewport_size
	zone = Rect2(
		float(control_data.get("joystick_zone_x_min", 0.0)) * viewport.x,
		float(control_data.get("joystick_zone_y_min", 0.35)) * viewport.y,
		(float(control_data.get("joystick_zone_x_max", 0.4)) - float(control_data.get("joystick_zone_x_min", 0.0))) * viewport.x,
		(float(control_data.get("joystick_zone_y_max", 1.0)) - float(control_data.get("joystick_zone_y_min", 0.35))) * viewport.y
	)
	if fixed_mode:
		center = default_center
		active = true
	queue_redraw()


func in_zone(point: Vector2) -> bool:
	return zone.has_point(point)


# The first touch inside the zone decides where the floating ring appears.
func begin(finger_id: int, point: Vector2) -> bool:
	if active or not in_zone(point):
		return false
	active = true
	finger = finger_id
	_releasing = false
	_release_elapsed = 0.0
	center = default_center if fixed_mode else point
	center.x = clampf(center.x, zone.position.x, zone.position.x + zone.size.x)
	center.y = clampf(center.y, zone.position.y, zone.position.y + zone.size.y)
	knob_offset = Vector2.ZERO
	_emit_output(Vector2.ZERO)
	queue_redraw()
	return true


func drag(finger_id: int, point: Vector2) -> void:
	if not active or finger != finger_id:
		return
	var raw_offset: Vector2 = point - center
	var raw_length: float = raw_offset.length()
	var safe_radius: float = maxf(base_radius, 1.0)
	var clamped: Vector2 = raw_offset
	if raw_length > safe_radius:
		clamped = raw_offset / raw_length * safe_radius
	knob_offset = clamped
	_releasing = false
	_release_elapsed = 0.0

	var magnitude: float = clampf(raw_length / safe_radius, 0.0, 1.0)
	var response: float = 0.0
	if magnitude > dead_zone:
		response = pow((magnitude - dead_zone) / (1.0 - dead_zone), response_exponent)
	var direction: Vector2 = raw_offset.normalized() if raw_length > 0.0 else Vector2.ZERO
	_emit_output(direction * response)

	if auto_sprint and not crouched:
		var should_latch: bool = magnitude >= sprint_threshold
		if should_latch != is_sprint_latched:
			is_sprint_latched = should_latch
			sprint_latched.emit(is_sprint_latched)
	queue_redraw()


func end(finger_id: int) -> void:
	if not active or finger != finger_id:
		return
	finger = -1
	_releasing = true
	_release_elapsed = 0.0
	_release_from = knob_offset
	if is_sprint_latched:
		is_sprint_latched = false
		sprint_latched.emit(false)
	_emit_output(Vector2.ZERO)
	active = false
	queue_redraw()


func set_crouched(value: bool) -> void:
	crouched = value
	if crouched and is_sprint_latched:
		is_sprint_latched = false
		sprint_latched.emit(false)


func set_fixed_mode(value: bool) -> void:
	fixed_mode = value
	if fixed_mode and not active:
		center = default_center
		active = true
	elif not fixed_mode:
		active = false
		knob_offset = Vector2.ZERO
	queue_redraw()


func tick(delta: float) -> void:
	if not _releasing:
		return
	_release_elapsed += delta
	var ratio: float = 1.0 if return_seconds <= 0.0 else clampf(_release_elapsed / return_seconds, 0.0, 1.0)
	knob_offset = _release_from.lerp(Vector2.ZERO, ratio)
	if ratio >= 1.0:
		_releasing = false
		knob_offset = Vector2.ZERO
	queue_redraw()


func _emit_output(value: Vector2) -> void:
	output = value
	moved.emit(value)


func _process(delta: float) -> void:
	tick(delta)


func _draw() -> void:
	if not active and knob_offset == Vector2.ZERO:
		return
	var text_color: Color = UiThemeScript.color("text", Color.WHITE)
	var ring_color: Color = text_color
	ring_color.a = 0.35
	var knob_color: Color = text_color
	knob_color.a = 0.70
	var outline: Color = UiThemeScript.color("ink", Color.BLACK)
	outline.a = 0.6

	draw_arc(center, base_radius, 0.0, TAU, 48, ring_color, 2.0, true)
	draw_arc(center + knob_offset, knob_radius, 0.0, TAU, 40, outline, 2.0, true)
	draw_circle(center + knob_offset, knob_radius, knob_color)
