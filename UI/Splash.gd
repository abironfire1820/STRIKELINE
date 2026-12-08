extends Control

# Splash screen: ink background, STRIKELINE title with animated underline, version text.

const GameConfigScript = preload("res://Core/GameConfig.gd")

@onready var content: VBoxContainer = %Content
@onready var title: Label = %Title
@onready var underline: ColorRect = %Underline
@onready var version_label: Label = %Version
@onready var fps_version_label: Label = %FPSVersion
@onready var fps_label: Label = %FPSLabel

var _tween: Tween
var _underline_target_width: float = 0.0
var _splash_duration: float = 1.5
var _splash_elapsed: float = 0.0


func _ready() -> void:
	_apply_data_driven_styles()
	_animate_underline()
	_show_version()

	var game_data: Dictionary = GameConfigScript.get_data("game")
	if not game_data.is_empty():
		_splash_duration = float(game_data.get("splash_seconds", 1.5))

	var hud_data: Dictionary = GameConfigScript.get_data("hud_default")
	if not hud_data.is_empty():
		var colors: Dictionary = hud_data.get("colors", {})
		var text_cfg: Dictionary = hud_data.get("text", {})
		var label_font_path: String = text_cfg.get("label_font", "")
		if label_font_path != "" and ResourceLoader.exists(label_font_path):
			var font: FontFile = ResourceLoader.load(label_font_path)
			fps_label.add_theme_font_override("font", font)
		fps_label.add_theme_font_size_override("font_size", 12)
		fps_label.add_theme_color_override("font_color", Color(colors.get("text", "#F4F6F8")))


func _apply_data_driven_styles() -> void:
	var hud_data: Dictionary = GameConfigScript.get_data("hud_default")
	if hud_data.is_empty():
		push_error("Splash: hud_default data not loaded")
		return
	var colors: Dictionary = hud_data.get("colors", {})
	var text_cfg: Dictionary = hud_data.get("text", {})

	var title_font_path: String = text_cfg.get("title_font", "")
	if title_font_path != "" and ResourceLoader.exists(title_font_path):
		var font: FontFile = ResourceLoader.load(title_font_path)
		title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color(colors.get("text", "#F4F6F8")))
	title.add_theme_color_override("font_outline_color", Color(colors.get("ink", "#0E1116")))
	title.add_theme_constant_override("outline_size", text_cfg.get("outline_px", 2))

	underline.color = Color(colors.get("accent", "#FF8A1F"))

	var version_font_path: String = text_cfg.get("label_font", "")
	if version_font_path != "" and ResourceLoader.exists(version_font_path):
		var font: FontFile = ResourceLoader.load(version_font_path)
		version_label.add_theme_font_override("font", font)
	version_label.add_theme_font_size_override("font_size", 14)
	version_label.add_theme_color_override("font_color", Color(colors.get("muted", "#9AA4B2")))


func _animate_underline() -> void:
	_underline_target_width = title.get_theme_font("font").get_string_size("STRIKELINE").x
	underline.custom_minimum_size = Vector2(0, 6)

	_tween = create_tween()
	_tween.set_parallel(false)
	_tween.tween_property(
		underline,
		"custom_minimum_size:x",
		_underline_target_width,
		0.8
	).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUART)


func _show_version() -> void:
	var game_data: Dictionary = GameConfigScript.get_data("game")
	if game_data.is_empty():
		version_label.text = "v0.1.0"
		return
	var version_name: String = game_data.get("version_name", "0.1.0")
	version_label.text = "v%s" % version_name


func _on_destroyed() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()


func _process(_delta: float) -> void:
	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	fps_version_label.text = "FPS: %d" % Engine.get_frames_per_second()
	_splash_elapsed += _delta
	if _splash_elapsed >= _splash_duration:
		get_tree().change_scene_to_file("res://UI/MainMenu.tscn")
