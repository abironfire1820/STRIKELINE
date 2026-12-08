extends Control
class_name HudButton

# Circular HUD button: tap/hold detection, pressed scale + opacity, slide-off keep-press and haptics.
# Touch routing lives in HudShell; this widget only tracks the finger it was given.

signal tapped(button_name: String)
signal held_down(button_name: String)
signal released(button_name: String)

const UiThemeScript = preload("res://UI/UiTheme.gd")
const ControlsScript = preload("res://Core/GameConfig.gd")

static var vibration_enabled: bool = true

var button_name: String = ""
var icon_kind: String = "dot"
var fill_color: Color = Color.WHITE
var idle_alpha: float = 0.55
var touch_diameter: float = 44.0
var draw_diameter: float = 44.0
var ring_color: Color = Color(0, 0, 0, 0)
var enabled: bool = true
var haptics_enabled: bool = true

var is_pressed: bool = false
var press_finger: int = -1
var _press_started_ms: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(
	element_name: String,
	diameter_px: float,
	fill: Color,
	icon: String,
	alpha: float,
	haptics_on: bool = true
) -> void:
	button_name = element_name
	icon_kind = icon
	fill_color = fill
	idle_alpha = alpha
	touch_diameter = maxf(diameter_px, 44.0)
	draw_diameter = diameter_px
	custom_minimum_size = Vector2.ONE * touch_diameter
	size = custom_minimum_size
	haptics_enabled = haptics_on
	queue_redraw()


func set_ring(color: Color) -> void:
	ring_color = color
	queue_redraw()


func hit_rect() -> Rect2:
	var half: float = touch_diameter * 0.5
	var center_point: Vector2 = global_position + size * 0.5
	return Rect2(center_point - Vector2(half, half), Vector2.ONE * touch_diameter)


func contains_point(point: Vector2) -> bool:
	return enabled and hit_rect().has_point(point)


# Returns false when the button already belongs to another finger (first finger wins).
func press(finger: int, now_ms: int = -1) -> bool:
	if not enabled:
		return false
	if is_pressed and press_finger != finger:
		return false
	is_pressed = true
	press_finger = finger
	_press_started_ms = now_ms if now_ms >= 0 else Time.get_ticks_msec()
	if haptics_enabled:
		vibrate(_config_int("haptic_press_ms", 15))
	held_down.emit(button_name)
	queue_redraw()
	return true


# Finger may have slid: a tap needs a short press and little movement (PRD §9.3).
func release(finger: int, moved_px: float = 0.0, now_ms: int = -1) -> void:
	if not is_pressed or press_finger != finger:
		return
	var now_value: int = now_ms if now_ms >= 0 else Time.get_ticks_msec()
	var elapsed_ms: int = now_value - _press_started_ms
	is_pressed = false
	press_finger = -1
	released.emit(button_name)
	var tap_ms: int = _config_int("button_tap_max_seconds_ms", 300)
	if elapsed_ms <= tap_ms and moved_px <= _config_float("button_tap_max_px", 12.0):
		tapped.emit(button_name)
	queue_redraw()


func cancel() -> void:
	if not is_pressed:
		return
	is_pressed = false
	press_finger = -1
	released.emit(button_name)
	queue_redraw()


static func vibrate(milliseconds: int) -> void:
	if not vibration_enabled or milliseconds <= 0:
		return
	if OS.has_feature("android") or OS.has_feature("mobile"):
		Input.vibrate_handheld(milliseconds)


func _config_int(key: String, fallback: int) -> int:
	var controls: Dictionary = ControlsScript.get_data("controls")
	# Data stores tap time in seconds (button_tap_max_seconds); haptics in ms.
	if key == "button_tap_max_seconds_ms":
		return int(float(controls.get("button_tap_max_seconds", 0.3)) * 1000.0)
	return int(controls.get(key, fallback))


func _config_float(key: String, fallback: float) -> float:
	var controls: Dictionary = ControlsScript.get_data("controls")
	return float(controls.get(key, fallback))


func _draw() -> void:
	var center_point: Vector2 = size * 0.5
	var radius: float = draw_diameter * 0.5
	if is_pressed:
		radius *= _config_float("button_pressed_scale", 0.92)
	var alpha: float = 1.0 if is_pressed else idle_alpha
	if not enabled:
		alpha *= 0.4

	var fill: Color = fill_color
	fill.a = alpha
	draw_circle(center_point, radius, fill)

	var outline: Color = UiThemeScript.color("ink", Color.BLACK)
	outline.a = 0.8 * alpha
	draw_arc(center_point, radius, 0.0, TAU, 48, outline, 2.0, true)

	if ring_color.a > 0.0:
		draw_arc(center_point, radius + 3.0, 0.0, TAU, 48, ring_color, 3.0, true)

	var icon_color: Color = UiThemeScript.color("text", Color.WHITE)
	icon_color.a = alpha
	_draw_icon(center_point, radius * 0.52, icon_color)


func _draw_icon(c: Vector2, r: float, color: Color) -> void:
	match icon_kind:
		"bullet":
			draw_rect(Rect2(c + Vector2(-r * 0.9, -r * 0.28), Vector2(r * 1.5, r * 0.56)), color)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(r * 0.6, -r * 0.28), c + Vector2(r * 1.05, 0.0), c + Vector2(r * 0.6, r * 0.28)
			]), color)
		"scope":
			draw_arc(c, r, 0.0, TAU, 32, color, 2.0, true)
			draw_line(c + Vector2(-r * 1.3, 0), c + Vector2(r * 1.3, 0), color, 2.0)
			draw_line(c + Vector2(0, -r * 1.3), c + Vector2(0, r * 1.3), color, 2.0)
		"up_arrow":
			draw_polyline(PackedVector2Array([
				c + Vector2(-r * 0.8, r * 0.4), c + Vector2(0, -r * 0.6), c + Vector2(r * 0.8, r * 0.4)
			]), color, 3.0)
		"reload":
			draw_arc(c, r * 0.9, -PI * 0.25, PI * 1.35, 24, color, 3.0, true)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(r * 0.55, -r * 0.95), c + Vector2(r * 1.2, -r * 1.05), c + Vector2(r * 0.95, -r * 0.4)
			]), color)
		"crouch":
			draw_circle(c + Vector2(-r * 0.35, -r * 0.75), r * 0.28, color)
			draw_polyline(PackedVector2Array([
				c + Vector2(-r * 0.35, -r * 0.4), c + Vector2(-r * 0.35, 0), c + Vector2(r * 0.3, r * 0.25)
			]), color, 3.0)
			draw_line(c + Vector2(r * 0.3, r * 0.25), c + Vector2(r * 0.8, r * 0.8), color, 3.0)
		"prone":
			draw_circle(c + Vector2(-r * 0.7, -r * 0.15), r * 0.28, color)
			draw_line(c + Vector2(-r * 0.4, 0), c + Vector2(r * 0.9, 0), color, 3.0)
			draw_line(c + Vector2(r * 0.4, 0), c + Vector2(r * 0.4, r * 0.5), color, 3.0)
		"run":
			draw_circle(c + Vector2(-r * 0.1, -r * 0.7), r * 0.26, color)
			draw_polyline(PackedVector2Array([
				c + Vector2(-r * 0.1, -r * 0.4), c + Vector2(r * 0.15, 0), c + Vector2(-r * 0.25, r * 0.75)
			]), color, 3.0)
			draw_line(c + Vector2(0, -r * 0.1), c + Vector2(r * 0.7, -r * 0.35), color, 2.5)
			draw_line(c + Vector2(0, -r * 0.1), c + Vector2(-r * 0.7, r * 0.3), color, 2.5)
		"grenade":
			draw_circle(c + Vector2(0, r * 0.2), r * 0.65, color)
			draw_rect(Rect2(c + Vector2(-r * 0.2, -r * 0.95), Vector2(r * 0.4, r * 0.45)), color)
			draw_line(c + Vector2(r * 0.2, -r * 0.8), c + Vector2(r * 0.75, -r * 0.55), color, 2.5)
		"gear":
			draw_arc(c, r * 0.5, 0.0, TAU, 24, color, 3.0, true)
			for index: int in range(8):
				var angle: float = TAU * float(index) / 8.0
				draw_line(c + Vector2(cos(angle), sin(angle)) * r * 0.65,
					c + Vector2(cos(angle), sin(angle)) * r, color, 3.0)
		"list":
			for index: int in range(3):
				var y: float = -r * 0.55 + float(index) * r * 0.55
				draw_circle(c + Vector2(-r * 0.75, y), 2.0, color)
				draw_line(c + Vector2(-r * 0.45, y), c + Vector2(r * 0.85, y), color, 2.0)
		"swap_side":
			draw_line(c + Vector2(-r * 0.9, -r * 0.25), c + Vector2(r * 0.9, -r * 0.25), color, 2.5)
			draw_line(c + Vector2(-r * 0.9, r * 0.25), c + Vector2(r * 0.9, r * 0.25), color, 2.5)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(r * 0.9, -r * 0.25), c + Vector2(r * 0.45, -r * 0.6), c + Vector2(r * 0.45, r * 0.1)
			]), color)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-r * 0.9, r * 0.25), c + Vector2(-r * 0.45, -r * 0.1), c + Vector2(-r * 0.45, r * 0.6)
			]), color)
		_:
			draw_circle(c, r * 0.55, color)
