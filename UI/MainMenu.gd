extends Control

# Main menu placeholder until M12. Temporary M1 entries open the HUD shell / HUD editor so the
# user can test the input shell on the phone (DEC-028); they are removed at M12.

@onready var title: Label = %Title
@onready var fps_label: Label = %FPSLabel
@onready var hud_test_button: Button = %HudTest
@onready var edit_hud_button: Button = %EditHud

const UiThemeScript = preload("res://UI/UiTheme.gd")


func _ready() -> void:
	UiThemeScript.apply_text_style(title, 64, true)
	_style_button(hud_test_button, "primary")
	_style_button(edit_hud_button, "secondary")
	hud_test_button.pressed.connect(_open_hud.bind(false))
	edit_hud_button.pressed.connect(_open_hud.bind(true))


func _style_button(button: Button, kind: String) -> void:
	button.add_theme_font_override("font", UiThemeScript.title_font())
	button.add_theme_font_size_override("font_size", 24)
	button.add_theme_color_override("font_color", UiThemeScript.color("ink") if kind == "primary" else UiThemeScript.color("text"))
	button.add_theme_stylebox_override("normal", UiThemeScript.button_style(kind))
	button.add_theme_stylebox_override("hover", UiThemeScript.button_style(kind, kind == "secondary"))
	button.add_theme_stylebox_override("pressed", UiThemeScript.button_style("primary_pressed"))


func _open_hud(edit_mode: bool) -> void:
	get_tree().change_scene_to_file("res://UI/HudShell.tscn")
	if edit_mode:
		await get_tree().process_frame
		var shell: Node = get_tree().current_scene
		if shell != null and shell.has_method("open_editor"):
			shell.open_editor()


func _process(_delta: float) -> void:
	var fps: int = Engine.get_frames_per_second()
	if fps == 0:
		fps = int(1.0 / _delta) if _delta > 0 else 0
	fps_label.text = "FPS: %d" % fps
