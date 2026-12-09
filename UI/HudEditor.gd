extends Control
class_name HudEditor

# Basic HUD editor (PRD §16.3): select a control, drag with 8 px snap, size 70–150%,
# opacity 20–100%, overlap warning, Reset/Undo(20)/Save/Cancel/Test.

const HudLayoutScript = preload("res://Core/HudLayout.gd")
const UiThemeScript = preload("res://UI/UiTheme.gd")

var shell: Control = null
var state = null
var save_path: String = HudLayoutScript.LAYOUT_PATH
var selected_name: String = ""
var snap_enabled: bool = true
var test_mode: bool = false
var dragging: bool = false
var overlap_pairs: Array = []

var dim: ColorRect = null
var toolbar: Panel = null
var test_exit: Button = null
var size_slider: HSlider = null
var alpha_slider: HSlider = null
var size_value: Label = null
var alpha_value: Label = null
var status_label: Label = null
var confirm_dialog: ConfirmationDialog = null
var _pending_save: bool = false
var drag_offset: Vector2 = Vector2.ZERO


func setup(shell_node: Control) -> void:
	shell = shell_node
	state = HudLayoutScript.EditState.new(shell.layout, shell.layout_insets)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	shell.editing = true

	var loaded: Dictionary = HudLayoutScript.load_layout(save_path)
	shell.layout = loaded["layout"]
	# One visible layout now (DEC-031): always edit slot A even if an old file said B or C.
	HudLayoutScript.set_active_slot(shell.layout, "A")
	state.layout = shell.layout
	shell.apply_layout()
	queue_redraw()


func _build_ui() -> void:
	var ink: Color = UiThemeScript.color("ink")
	var accent: Color = UiThemeScript.color("accent")

	dim = ColorRect.new()
	dim.color = Color(ink.r, ink.g, ink.b, 0.55)
	dim.size = Vector2(1280, 720)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.add_child(dim)
	shell.move_child(dim, 1)

	toolbar = Panel.new()
	# Compact PUBG-style panel that fits the marked top-centre area (about 570 x 190).
	var toolbar_size: Vector2 = Vector2(570, 190)
	toolbar.size = toolbar_size
	var viewport_size: Vector2 = get_viewport_rect().size
	toolbar.position = Vector2((viewport_size.x - toolbar_size.x) * 0.5, 12)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(ink.r, ink.g, ink.b, 0.92)
	panel_style.border_color = accent
	panel_style.set_border_width_all(2)
	panel_style.corner_radius_top_left = 10
	panel_style.corner_radius_top_right = 10
	panel_style.corner_radius_bottom_left = 10
	panel_style.corner_radius_bottom_right = 10
	toolbar.add_theme_stylebox_override("panel", panel_style)
	add_child(toolbar)

	var column := VBoxContainer.new()
	column.position = Vector2(14, 12)
	column.size = Vector2(toolbar_size.x - 28, toolbar_size.y - 24)
	column.add_theme_constant_override("separation", 8)
	toolbar.add_child(column)

	# SIZE row
	var row_size := HBoxContainer.new()
	row_size.add_theme_constant_override("separation", 8)
	column.add_child(row_size)
	row_size.add_child(_make_label("SIZE", 46))
	size_slider = _make_slider(70, 150, 5)
	size_slider.value_changed.connect(_on_size_changed)
	row_size.add_child(size_slider)
	size_value = _make_label("100%", 52)
	row_size.add_child(size_value)

	# OPACITY row
	var row_alpha := HBoxContainer.new()
	row_alpha.add_theme_constant_override("separation", 8)
	column.add_child(row_alpha)
	row_alpha.add_child(_make_label("OPACITY", 68))
	alpha_slider = _make_slider(20, 100, 5)
	alpha_slider.value_changed.connect(_on_alpha_changed)
	row_alpha.add_child(alpha_slider)
	alpha_value = _make_label("100%", 52)
	row_alpha.add_child(alpha_value)

	# STATUS row: snap toggle on the left, the selected control name on the right.
	var row_status := HBoxContainer.new()
	row_status.add_theme_constant_override("separation", 8)
	column.add_child(row_status)

	var snap_check := CheckBox.new()
	snap_check.text = "SNAP 8 px"
	snap_check.button_pressed = true
	snap_check.add_theme_font_size_override("font_size", 13)
	snap_check.add_theme_color_override("font_color", UiThemeScript.color("text"))
	snap_check.toggled.connect(func(on: bool) -> void: snap_enabled = on)
	row_status.add_child(snap_check)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_status.add_child(spacer)

	status_label = _make_label("Tap a control to select it", 190)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row_status.add_child(status_label)

	# ACTION row: the five buttons share the panel width evenly.
	var row_bottom := HBoxContainer.new()
	row_bottom.add_theme_constant_override("separation", 8)
	column.add_child(row_bottom)

	for action: Array in [
		["RESET", Callable(self, "reset_layout")],
		["UNDO", Callable(self, "undo")],
		["SAVE", Callable(self, "save").bind(false)],
		["CANCEL", Callable(self, "cancel_edit")],
		["TEST", Callable(self, "start_test")],
	]:
		var button: Button = _make_button(str(action[0]), action[1], 0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_bottom.add_child(button)

	test_exit = _make_button("EXIT TEST")
	test_exit.position = Vector2((viewport_size.x - 160) * 0.5, 20)
	test_exit.size = Vector2(160, 48)
	test_exit.visible = false
	test_exit.pressed.connect(end_test)
	add_child(test_exit)

	confirm_dialog = ConfirmationDialog.new()
	confirm_dialog.dialog_text = "Controls overlap. Save anyway?"
	confirm_dialog.confirmed.connect(func() -> void:
		_pending_save = true
		save(true)
	)
	add_child(confirm_dialog)


func _make_label(text_value: String, min_width: int = 0) -> Label:
	var label := Label.new()
	label.text = text_value
	UiThemeScript.apply_text_style(label, 14)
	if min_width > 0:
		label.custom_minimum_size = Vector2(min_width, 0)
	return label


func _make_button(text_value: String, callback: Callable = Callable(), min_width: int = 104) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(min_width, 40)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", UiThemeScript.color("text"))
	button.add_theme_stylebox_override("normal", UiThemeScript.button_style("secondary"))
	button.add_theme_stylebox_override("hover", UiThemeScript.button_style("secondary", true))
	button.add_theme_stylebox_override("pressed", UiThemeScript.button_style("primary_pressed"))
	if callback.is_valid():
		button.pressed.connect(callback)
	return button


func _make_slider(minimum: float, maximum: float, step: float) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.custom_minimum_size = Vector2(100, 30)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value = 100
	return slider

# Selection -----------------------------------------------------------------

func select(element_name: String) -> bool:
	if not bool(HudLayoutScript.spec(element_name).get("editable", false)):
		return false
	selected_name = element_name
	status_label.text = "Selected: " + element_name
	_update_sliders()
	queue_redraw()
	return true


func _control_under(point: Vector2) -> String:
	for element_name: String in shell.buttons:
		var button: Control = shell.buttons[element_name]
		if button.contains_point(point):
			return element_name
	if shell.joystick != null:
		var stick: Control = shell.joystick
		if point.distance_to(stick.center) <= stick.base_radius:
			return "JOYSTICK"
	return ""


func _control_bounds(element_name: String) -> Rect2:
	if element_name == "JOYSTICK" and shell.joystick != null:
		var stick: Control = shell.joystick
		var radius: float = stick.base_radius
		return Rect2(stick.center - Vector2(radius, radius), Vector2.ONE * radius * 2.0)
	if shell.buttons.has(element_name):
		var button: Control = shell.buttons[element_name]
		var radius: float = button.draw_diameter * 0.5
		var center_point: Vector2 = button.global_position + button.size * 0.5
		return Rect2(center_point - Vector2(radius, radius), Vector2.ONE * radius * 2.0)
	return Rect2()


# Editing -------------------------------------------------------------------

func move_selected(point: Vector2) -> void:
	if selected_name == "":
		return
	state.move(selected_name, point, snap_enabled)
	shell.layout = state.layout
	shell.apply_layout()
	_refresh_overlaps()
	queue_redraw()


func _on_size_changed(value: float) -> void:
	size_value.text = "%d%%" % int(value)
	if selected_name == "":
		return
	state.set_scale(selected_name, value / 100.0)
	shell.layout = state.layout
	shell.apply_layout()
	_refresh_overlaps()
	queue_redraw()


func _on_alpha_changed(value: float) -> void:
	alpha_value.text = "%d%%" % int(value)
	if selected_name == "":
		return
	state.set_alpha(selected_name, value / 100.0)
	shell.layout = state.layout
	shell.apply_layout()
	queue_redraw()


func set_size_percent(value: float) -> void:
	size_slider.value = clampf(value, 70.0, 150.0)


func set_opacity_percent(value: float) -> void:
	alpha_slider.value = clampf(value, 20.0, 100.0)


func _update_sliders() -> void:
	if selected_name == "":
		return
	var entry: Dictionary = HudLayoutScript.element(selected_name, state.layout)
	size_slider.set_value_no_signal(float(entry.get("scale", 1.0)) * 100.0)
	size_value.text = "%d%%" % int(round(float(entry.get("scale", 1.0)) * 100.0))
	alpha_slider.set_value_no_signal(float(entry.get("alpha", 0.55)) * 100.0)
	alpha_value.text = "%d%%" % int(round(float(entry.get("alpha", 0.55)) * 100.0))


func reset_layout() -> void:
	state.reset()
	shell.layout = state.layout
	shell.apply_layout()
	_refresh_overlaps()
	_update_sliders()
	status_label.text = "Reset to hud_default.json"
	queue_redraw()


func undo() -> void:
	if state.undo():
		shell.layout = state.layout
		shell.apply_layout()
		_refresh_overlaps()
		_update_sliders()
		status_label.text = "Undo"
		queue_redraw()


func save(force: bool = false) -> bool:
	_refresh_overlaps()
	if not overlap_pairs.is_empty() and not force:
		_pending_save = true
		if confirm_dialog != null:
			confirm_dialog.popup_centered()
		return false
	var save_error: Error = HudLayoutScript.save_layout(state.layout, save_path)
	if save_error != OK:
		status_label.text = "Save failed (%d)" % save_error
		return false
	shell.layout = state.layout
	shell.show_toast("HUD layout saved")
	shell.close_editor(true)
	return true


func cancel_edit() -> void:
	var restored: Dictionary = HudLayoutScript.load_layout(save_path)
	shell.layout = restored["layout"]
	shell.apply_layout()
	shell.close_editor(false)


func start_test() -> void:
	test_mode = true
	toolbar.visible = false
	dim.visible = false
	test_exit.visible = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.editing = false
	status_label.text = "Test: press the controls"


func end_test() -> void:
	test_mode = false
	toolbar.visible = true
	dim.visible = true
	test_exit.visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	shell.editing = true


func _refresh_overlaps() -> void:
	overlap_pairs = state.overlaps()


# Input ---------------------------------------------------------------------

func _pointer_down(point: Vector2) -> void:
	if toolbar != null and toolbar.get_global_rect().has_point(point):
		return
	var hit_name: String = _control_under(point)
	if hit_name != "":
		select(hit_name)
		if not dragging:
			var entry: Dictionary = HudLayoutScript.element(hit_name, state.layout)
			drag_offset = point - HudLayoutScript.center(hit_name, entry, shell.layout_insets)
		dragging = true


# Keeps the point the finger grabbed under the finger (a centre snap felt like the control jumped).
func _drag_to(point: Vector2) -> void:
	move_selected(point - drag_offset)


# GUI path: Android touch is emulated as mouse for Controls, so this is the reliable editor input.
func _gui_input(event: InputEvent) -> void:
	if test_mode:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_pointer_down(event.position)
		else:
			dragging = false
	elif event is InputEventMouseMotion and dragging:
		_drag_to(event.position)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_pointer_down(event.position)
		else:
			dragging = false
	elif event is InputEventScreenDrag and dragging:
		_drag_to(event.position)


# Touch path: Android can deliver drags here without a GUI mouse motion, so move from ScreenDrag too.
func _input(event: InputEvent) -> void:
	if test_mode:
		return
	if event is InputEventScreenTouch and event.pressed:
		_pointer_down(event.position)
	elif event is InputEventScreenTouch and not event.pressed:
		dragging = false
	elif event is InputEventScreenDrag and dragging:
		_drag_to(event.position)


func _draw() -> void:
	var accent: Color = UiThemeScript.color("accent")
	var low: Color = UiThemeScript.color("hp_low")

	if selected_name != "":
		var bounds: Rect2 = _control_bounds(selected_name)
		draw_rect(bounds.grow(4.0), accent, false, 2.0)
		var handle: Vector2 = Vector2(8, 8)
		for corner: Vector2 in [
			bounds.position - handle * 0.5,
			Vector2(bounds.end.x, bounds.position.y) - handle * 0.5,
			bounds.end - handle * 0.5,
			Vector2(bounds.position.x, bounds.end.y) - handle * 0.5,
		]:
			draw_rect(Rect2(corner, handle), accent)

	for pair: Array in overlap_pairs:
		for element_name: String in pair:
			draw_rect(_control_bounds(element_name).grow(2.0), low, false, 2.0)
