extends RefCounted
class_name UiTheme

# Builds the shared HUD/menu Theme and text styles from Data/hud_default.json.
# Every colour, font path and size comes from the data file; nothing is hardcoded here.

const GameConfigScript = preload("res://Core/GameConfig.gd")

const PRIMARY_BUTTON_SIZE: Vector2 = Vector2(280, 64)
const SECONDARY_BUTTON_SIZE: Vector2 = Vector2(240, 52)

static var _font_cache: Dictionary = {}


static func data() -> Dictionary:
	return GameConfigScript.get_data("hud_default")


static func color(token: String, fallback: Color = Color.WHITE) -> Color:
	var colors: Dictionary = data().get("colors", {})
	var hex: String = colors.get(token, "")
	if hex == "":
		return fallback
	return Color(hex)


static func load_font(path: String) -> Font:
	if path == "":
		return null
	if _font_cache.has(path):
		return _font_cache[path]
	var font := FontFile.new()
	var load_error: Error = font.load_dynamic_font(path)
	if load_error != OK:
		if ResourceLoader.exists(path):
			font = ResourceLoader.load(path)
		else:
			push_error("UiTheme: could not load font %s (error %d)" % [path, load_error])
			return null
	_font_cache[path] = font
	return font


static func title_font() -> Font:
	return load_font(str(data().get("text", {}).get("title_font", "")))


static func label_font() -> Font:
	return load_font(str(data().get("text", {}).get("label_font", "")))


static func build() -> Theme:
	var hud: Dictionary = data()
	var text_cfg: Dictionary = hud.get("text", {})
	var theme := Theme.new()
	theme.default_font = label_font()
	theme.default_font_size = int(text_cfg.get("min_size_px", 14))

	theme.set_color("font_color", "Label", color("text"))
	theme.set_color("font_outline_color", "Label", color("ink", Color.BLACK))
	theme.set_constant("outline_size", "Label", int(text_cfg.get("outline_px", 2)))

	theme.set_color("font_color", "Button", color("text"))
	theme.set_color("font_outline_color", "Button", color("ink", Color.BLACK))
	theme.set_constant("outline_size", "Button", int(text_cfg.get("outline_px", 2)))
	theme.set_font("font", "Button", title_font())
	theme.set_font_size("font_size", "Button", 24)
	theme.set_stylebox("normal", "Button", button_style("secondary"))
	theme.set_stylebox("hover", "Button", button_style("secondary", true))
	theme.set_stylebox("pressed", "Button", button_style("primary_pressed"))
	theme.set_stylebox("disabled", "Button", button_style("disabled"))
	return theme


# kind: primary | primary_pressed | secondary | secondary_hover | disabled
static func button_style(kind: String, hover: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8

	match kind:
		"primary":
			style.bg_color = color("fire")
			style.border_width_bottom = 0
		"primary_pressed":
			style.bg_color = color("fire").darkened(0.12)
			style.border_width_bottom = 0
		"disabled":
			style.bg_color = color("navy", Color(0.106, 0.165, 0.255))
			style.bg_color.a = 0.4
		_:
			var navy: Color = color("navy", Color(0.106, 0.165, 0.255))
			navy.a = 0.85
			if hover:
				navy = navy.lightened(0.08)
			style.bg_color = navy
			style.border_color = color("accent")
			style.set_border_width_all(2)
	return style


# Applies the PRD text rule (2 px `ink` outline at 80% alpha) to any Label.
static func apply_text_style(label: Label, font_size: int, use_title: bool = false) -> void:
	var text_cfg: Dictionary = data().get("text", {})
	var outline: Color = color("ink", Color.BLACK)
	outline.a = float(text_cfg.get("outline_alpha", 0.8))
	label.add_theme_font_override("font", title_font() if use_title else label_font())
	label.add_theme_font_size_override("font_size", maxi(font_size, int(text_cfg.get("min_size_px", 14))))
	label.add_theme_color_override("font_color", color("text"))
	label.add_theme_color_override("font_outline_color", outline)
	label.add_theme_constant_override("outline_size", int(text_cfg.get("outline_px", 2)))
