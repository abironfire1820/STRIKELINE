extends Control

# Main menu placeholder until M12. Temporary M1 entries open the HUD shell / HUD editor so the
# user can test the input shell on the phone (DEC-028); they are removed at M12.

@onready var title: Label = %Title
@onready var fps_label: Label = %FPSLabel
@onready var hud_test_button: Button = %HudTest
@onready var edit_hud_button: Button = %EditHud
@onready var graybox_button: Button = %GrayboxTest

const UiThemeScript = preload("res://UI/UiTheme.gd")
const HudShellScene = preload("res://UI/HudShell.tscn")
const GrayboxScene = preload("res://World/Maps/Graybox.tscn")


func _ready() -> void:
	UiThemeScript.apply_text_style(title, 64, true)
	_style_button(hud_test_button, "primary")
	_style_button(edit_hud_button, "secondary")
	_style_button(graybox_button, "secondary")
	hud_test_button.pressed.connect(_open_hud.bind(false))
	edit_hud_button.pressed.connect(_open_hud.bind(true))
	graybox_button.pressed.connect(_open_graybox)


func _style_button(button: Button, kind: String) -> void:
	button.add_theme_font_override("font", UiThemeScript.title_font())
	button.add_theme_font_size_override("font_size", 24)
	button.add_theme_color_override("font_color", UiThemeScript.color("ink") if kind == "primary" else UiThemeScript.color("text"))
	button.add_theme_stylebox_override("normal", UiThemeScript.button_style(kind))
	button.add_theme_stylebox_override("hover", UiThemeScript.button_style(kind, kind == "secondary"))
	button.add_theme_stylebox_override("pressed", UiThemeScript.button_style("primary_pressed"))


# Swaps to the HUD shell directly (no deferred change_scene race) and opens the editor on request.
func _open_hud(edit_mode: bool) -> void:
	var shell: Control = HudShellScene.instantiate()
	var previous: Node = get_tree().current_scene
	get_tree().root.add_child(shell)
	get_tree().current_scene = shell
	if edit_mode:
		shell.open_editor()
	if previous != null:
		previous.queue_free()


# M2 test entry: the HUD shell with the graybox world behind it (removed at M12, DEC-028).
func _open_graybox() -> void:
	var shell: Control = HudShellScene.instantiate()
	var previous: Node = get_tree().current_scene
	get_tree().root.add_child(shell)
	get_tree().current_scene = shell
	shell.attach_world(GrayboxScene)
	if previous != null:
		previous.queue_free()


# quit_on_go_back is off in project.godot, so the menu decides: back exits the app here.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()


func _process(_delta: float) -> void:
	var fps: int = Engine.get_frames_per_second()
	if fps == 0:
		fps = int(1.0 / _delta) if _delta > 0 else 0
	fps_label.text = "FPS: %d" % fps
