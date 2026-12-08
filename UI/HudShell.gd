extends Control
class_name HudShell

# M1 HUD shell: builds every §16.2 button + joystick from data and routes multi-touch:
# a touch that starts on a button belongs to that button, then the joystick zone, then the look zone.

signal move_input(vector: Vector2)
signal look_delta(relative_px: Vector2)
signal button_held(button_name: String)
signal button_released(button_name: String)
signal button_tapped(button_name: String)
signal sprint_changed(on: bool)

const HudLayoutScript = preload("res://Core/HudLayout.gd")
const HudButtonScript = preload("res://UI/HudButton.gd")
const JoystickScript = preload("res://UI/Joystick.gd")
const SafeAreaScript = preload("res://Core/SafeArea.gd")
const UiThemeScript = preload("res://UI/UiTheme.gd")
const GameConfigScript = preload("res://Core/GameConfig.gd")
const HudEditorScript = preload("res://UI/HudEditor.gd")

@onready var backdrop: ColorRect = %Backdrop
@onready var button_layer: Control = %ButtonLayer
@onready var joystick_layer: Control = %JoystickLayer
@onready var fps_label: Label = %FPSLabel
@onready var toast_label: Label = %Toast

var layout: Dictionary = {}
var layout_insets: Rect2 = Rect2()
var joystick: Control = null
var buttons: Dictionary = {}
var editing: bool = false
var _fingers: Dictionary = {}
var _toast_seconds: float = 0.0


func _ready() -> void:
	_build_from_data()
	set_process(true)


func _build_from_data() -> void:
	# Ensure all data files are loaded before building the HUD (fixes black screen on Android).
	GameConfigScript.load_all()
	# The headless test window is square, which would fake a huge vertical inset; real phones are
	# landscape, so only trust the real viewport outside headless runs.
	if DisplayServer.get_name() != "headless":
		HudLayoutScript.set_viewport(get_viewport_rect().size)
	else:
		HudLayoutScript.reset_viewport()
	var hud_data: Dictionary = HudLayoutScript.data()
	layout_insets = SafeAreaScript.get_safe_area()
	var loaded: Dictionary = HudLayoutScript.load_layout()
	layout = loaded["layout"]
	if loaded["reset"]:
		show_toast("HUD layout was reset")

	var text_cfg: Dictionary = hud_data.get("text", {})
	fps_label.position = HudLayoutScript.center(
		"FPS_COUNTER", HudLayoutScript.element("FPS_COUNTER", layout), layout_insets
	)
	UiThemeScript.apply_text_style(fps_label, int(text_cfg.get("min_size_px", 14)))
	# Only the menu/splash shows the FPS meter (DEC-032); §17 leaves Show FPS off in the match.
	fps_label.visible = false
	UiThemeScript.apply_text_style(toast_label, int(text_cfg.get("min_size_px", 14)))

	_build_joystick(hud_data)
	_build_buttons(hud_data)


func _build_joystick(hud_data: Dictionary) -> void:
	var elements: Dictionary = hud_data.get("slots", {}).get("A", {})
	if not elements.has("JOYSTICK"):
		return
	joystick = JoystickScript.new()
	joystick.name = "JOYSTICK"
	joystick_layer.add_child(joystick)
	var entry: Dictionary = HudLayoutScript.element("JOYSTICK", layout)
	var center_point: Vector2 = HudLayoutScript.center("JOYSTICK", entry, layout_insets)
	var ring_radius: float = float(hud_data.get("spec", {}).get("JOYSTICK", {}).get("diameter", 150)) * 0.5
	var knob_radius: float = float(hud_data.get("spec", {}).get("JOYSTICK", {}).get("knob", 68)) * 0.5
	var controls: Dictionary = GameConfigScript.get_data("controls")
	joystick.setup(center_point, ring_radius, knob_radius, controls)
	joystick.moved.connect(func(value: Vector2) -> void: move_input.emit(value))
	joystick.sprint_latched.connect(func(on: bool) -> void: sprint_changed.emit(on))


func _build_buttons(hud_data: Dictionary) -> void:
	var specs: Dictionary = hud_data.get("spec", {})
	var prone_enabled: bool = bool(GameConfigScript.get_data("game").get("prone_enabled", false))
	for element_name: String in specs:
		var element_spec: Dictionary = specs[element_name]
		if str(element_spec.get("kind", "")) != "button":
			continue
		if element_name == "PRONE" and not prone_enabled:
			continue
		var entry: Dictionary = HudLayoutScript.element(element_name, layout)
		var diameter: float = HudLayoutScript.size(element_name, entry).x
		var center_point: Vector2 = HudLayoutScript.center(element_name, entry, layout_insets)
		var fill: Color = UiThemeScript.color(str(element_spec.get("fill", "navy")))
		var button: Control = HudButtonScript.new()
		button.name = element_name
		button_layer.add_child(button)
		button.setup(
			element_name,
			diameter,
			fill,
			str(element_spec.get("icon", "dot")),
			HudLayoutScript.clamp_alpha(float(entry.get("alpha", element_spec.get("alpha", 0.55))))
		)
		button.position = center_point - button.size * 0.5
		button.tapped.connect(func(name: String) -> void: button_tapped.emit(name))
		button.held_down.connect(func(name: String) -> void: button_held.emit(name))
		button.released.connect(func(name: String) -> void: button_released.emit(name))
		buttons[element_name] = button


func apply_layout() -> void:
	layout_insets = SafeAreaScript.get_safe_area()
	if joystick != null:
		var hud_data: Dictionary = HudLayoutScript.data()
		var joystick_spec: Dictionary = hud_data.get("spec", {}).get("JOYSTICK", {})
		var joystick_entry: Dictionary = HudLayoutScript.element("JOYSTICK", layout)
		var controls: Dictionary = GameConfigScript.get_data("controls")
		joystick.setup(
			HudLayoutScript.center("JOYSTICK", joystick_entry, layout_insets),
			float(joystick_spec.get("diameter", 150)) * 0.5,
			float(joystick_spec.get("knob", 68)) * 0.5,
			controls
		)
	var specs: Dictionary = HudLayoutScript.data().get("spec", {})
	for element_name: String in buttons:
		var button: Control = buttons[element_name]
		var element_spec: Dictionary = specs.get(element_name, {})
		var entry: Dictionary = HudLayoutScript.element(element_name, layout)
		var center_point: Vector2 = HudLayoutScript.center(element_name, entry, layout_insets)
		button.setup(
			element_name,
			HudLayoutScript.size(element_name, entry).x,
			UiThemeScript.color(str(element_spec.get("fill", "navy"))),
			str(element_spec.get("icon", "dot")),
			HudLayoutScript.clamp_alpha(float(entry.get("alpha", 0.55)))
		)
		button.position = center_point - button.size * 0.5
	queue_redraw()


func open_editor() -> void:
	if editing:
		return
	editing = true
	var editor: Control = HudEditorScript.new()
	editor.name = "HudEditor"
	add_child(editor)
	editor.setup(self)


func close_editor(saved: bool) -> void:
	editing = false
	if saved:
		apply_layout()
	var editor: Node = get_node_or_null("HudEditor")
	if editor != null:
		editor.queue_free()


func reload_layout() -> void:
	layout = HudLayoutScript.load_layout()["layout"]
	apply_layout()


func _in_look_zone(point: Vector2) -> bool:
	var controls: Dictionary = GameConfigScript.get_data("controls")
	var viewport: Vector2 = HudLayoutScript.viewport_size
	var zone_min: float = float(controls.get("look_zone_x_min", 0.4)) * viewport.x
	return point.x >= zone_min and point.x <= viewport.x


func _button_at(point: Vector2) -> Control:
	for element_name: String in buttons:
		var button: Control = buttons[element_name]
		if button.visible and button.contains_point(point):
			return button
	return null


func handle_press(finger: int, point: Vector2) -> String:
	if _fingers.has(finger):
		return ""
	var button: Control = _button_at(point)
	if button != null:
		if button.press(finger):
			_fingers[finger] = {"kind": "button", "button": button, "start": point}
			return "button"
		return ""
	if joystick != null and not joystick.active and joystick.in_zone(point):
		if joystick.begin(finger, point):
			_fingers[finger] = {"kind": "joystick"}
			return "joystick"
	if _in_look_zone(point):
		_fingers[finger] = {"kind": "look", "last": point}
		return "look"
	return ""


func handle_drag(finger: int, point: Vector2) -> void:
	if not _fingers.has(finger):
		return
	var binding: Dictionary = _fingers[finger]
	match str(binding["kind"]):
		"joystick":
			joystick.drag(finger, point)
		"look":
			var label_position: Vector2 = binding["last"]
			look_delta.emit(point - label_position)
			binding["last"] = point
			_fingers[finger] = binding


func handle_release(finger: int, point: Vector2 = Vector2(-1, -1)) -> void:
	if not _fingers.has(finger):
		return
	var binding: Dictionary = _fingers[finger]
	match str(binding["kind"]):
		"button":
			var button: Control = binding["button"]
			var start_point: Vector2 = binding["start"]
			var end_point: Vector2 = point if point.x >= 0.0 else start_point
			button.release(finger, start_point.distance_to(end_point))
		"joystick":
			joystick.end(finger)
	_fingers.erase(finger)


func active_fingers() -> int:
	return _fingers.size()


func show_toast(message: String) -> void:
	if toast_label == null:
		return
	toast_label.text = message
	toast_label.visible = true
	_toast_seconds = 2.0


func hide_backdrop() -> void:
	if backdrop != null:
		backdrop.visible = false


# M2: hosts a 3D world behind the HUD. The graybox uses this until the real match scene arrives.
func attach_world(scene: PackedScene) -> Node:
	var world: Node = scene.instantiate()
	world.name = "World"
	add_child(world)
	move_child(world, 0)
	hide_backdrop()
	return world


func _process(delta: float) -> void:
	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	if _toast_seconds > 0.0:
		_toast_seconds -= delta
		if _toast_seconds <= 0.0:
			toast_label.visible = false


func handle_back() -> String:
	# PRD §17.1: Android back goes one step back — editor first, then the menu.
	if editing:
		var editor: Node = get_node_or_null("HudEditor")
		if editor != null and editor.has_method("cancel_edit"):
			editor.cancel_edit()
		else:
			close_editor(false)
		return "editor"
	get_tree().change_scene_to_file("res://UI/MainMenu.tscn")
	return "menu"


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		handle_back()
		return
	if editing:
		return
	if event is InputEventScreenTouch:
		# Ensure we release if the touch is outside or cancelled
		if event.pressed:
			handle_press(event.index, event.position)
		else:
			handle_release(event.index, event.position)
	elif event is InputEventScreenDrag:
		# ScreenDrag has no `pressed` property; a drag is never a release.
		handle_drag(event.index, event.position)
