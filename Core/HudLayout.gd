extends RefCounted
class_name HudLayout

# Resolves HUD element rectangles from Data/hud_default.json plus user://hud_layout.json.
# Positions are design-space (1280x720) centres and are offset by the safe-area insets.

const GameConfigScript = preload("res://Core/GameConfig.gd")
const SafeAreaScript = preload("res://Core/SafeArea.gd")

const LAYOUT_VERSION: int = 1
const LAYOUT_PATH: String = "user://hud_layout.json"


static func data() -> Dictionary:
	return GameConfigScript.get_data("hud_default")


static func default_layout() -> Dictionary:
	var hud: Dictionary = data()
	var slots: Dictionary = hud.get("slots", {})
	var default_slot: Dictionary = slots.get("A", {})
	return {
		"version": LAYOUT_VERSION,
		"active": str(hud.get("active", "A")),
		"slots": {
			"A": default_slot.duplicate(true),
			"B": {},
			"C": {},
		},
	}


# Loads user://hud_layout.json; an unknown/missing version returns defaults and reset=true.
static func load_layout(path: String = LAYOUT_PATH) -> Dictionary:
	var result: Dictionary = {"layout": default_layout(), "reset": false}
	if not FileAccess.file_exists(path):
		return result
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		result["reset"] = true
		return result
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		result["reset"] = true
		return result
	var layout: Dictionary = parsed
	if int(layout.get("version", 0)) != LAYOUT_VERSION:
		result["reset"] = true
		return result
	if typeof(layout.get("slots", null)) != TYPE_DICTIONARY:
		result["reset"] = true
		return result
	var merged: Dictionary = default_layout()
	merged["active"] = str(layout.get("active", merged["active"]))
	for slot_name: String in ["A", "B", "C"]:
		var slot_value: Variant = layout.get("slots", {}).get(slot_name, {})
		if slot_value is Dictionary:
			merged["slots"][slot_name] = _sanitize_slot(slot_value)
	result["layout"] = merged
	return result


static func save_layout(layout: Dictionary, path: String = LAYOUT_PATH) -> Error:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(layout, "\t"))
	file.close()
	return OK


static func _sanitize_slot(slot_value: Dictionary) -> Dictionary:
	var clean: Dictionary = {}
	for name: String in slot_value:
		var entry: Variant = slot_value[name]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var out: Dictionary = {}
		for key: String in ["x", "y", "scale", "alpha"]:
			if entry.has(key):
				out[key] = float(entry[key])
		clean[name] = out
	return clean


static func active_slot(layout: Dictionary) -> String:
	var active: String = str(layout.get("active", "A"))
	return active if active in ["A", "B", "C"] else "A"


static func slot(layout: Dictionary, slot_name: String = "") -> Dictionary:
	var name: String = slot_name if slot_name != "" else active_slot(layout)
	return layout.get("slots", {}).get(name, {})


static func spec(element_name: String) -> Dictionary:
	return data().get("spec", {}).get(element_name, {})


static func element_names() -> Array[String]:
	var names: Array[String] = []
	for name: String in spec_keys():
		names.append(str(name))
	return names


static func spec_keys() -> Array:
	var hud: Dictionary = data()
	return hud.get("spec", {}).keys()


# The element's entry for the given slot, falling back to slot A (the PRD default).
static func element(element_name: String, layout: Dictionary, slot_name: String = "") -> Dictionary:
	var defaults: Dictionary = data().get("slots", {}).get("A", {}).get(element_name, {})
	var entry: Dictionary = slot(layout, slot_name).get(element_name, {})
	var merged: Dictionary = defaults.duplicate(true)
	for key: String in entry:
		merged[key] = entry[key]
	return merged


static func clamp_scale(value: float) -> float:
	var hud: Dictionary = data()
	var minimum: float = float(hud.get("scale_min_percent", 70)) / 100.0
	var maximum: float = float(hud.get("scale_max_percent", 150)) / 100.0
	return clampf(value, minimum, maximum)


static func clamp_alpha(value: float) -> float:
	var hud: Dictionary = data()
	var minimum: float = float(hud.get("alpha_min_percent", 20)) / 100.0
	var maximum: float = float(hud.get("alpha_max_percent", 100)) / 100.0
	return clampf(value, minimum, maximum)


static func size(element_name: String, entry: Dictionary) -> Vector2:
	var element_spec: Dictionary = spec(element_name)
	var scale_value: float = clamp_scale(float(entry.get("scale", 1.0)))
	if element_spec.has("diameter"):
		return Vector2.ONE * float(element_spec.get("diameter", 0)) * scale_value
	var width: float = float(element_spec.get("width", 0))
	var height: float = float(element_spec.get("height", 0))
	if width <= 0 and element_spec.has("slot_width"):
		width = float(element_spec["slot_width"]) * 2.0 + float(element_spec.get("gap", 0))
		height = float(element_spec.get("slot_height", 48))
	if width <= 0 and element_spec.has("font_size"):
		height = float(element_spec["font_size"])
	return Vector2(width, height) * scale_value


# Anchor-aware centre in design space, offset by the supplied insets (Rect2 pos=left/top, size=right/bottom).
static func center(element_name: String, entry: Dictionary, insets: Rect2) -> Vector2:
	var anchor: String = str(spec(element_name).get("anchor", "center"))
	var result: Vector2 = Vector2(float(entry.get("x", 0.0)), float(entry.get("y", 0.0)))
	if anchor.begins_with("left"):
		result.x += insets.position.x
	elif anchor.begins_with("right"):
		result.x -= insets.size.x
	if anchor.ends_with("top"):
		result.y += insets.position.y
	elif anchor.ends_with("bottom"):
		result.y -= insets.size.y
	return result


static func rect(element_name: String, entry: Dictionary, insets: Rect2) -> Rect2:
	var element_size: Vector2 = size(element_name, entry)
	var element_center: Vector2 = center(element_name, entry, insets)
	return Rect2(element_center - element_size * 0.5, element_size)


static func clamp_rect_to_safe(rect_value: Rect2, insets: Rect2) -> Rect2:
	var safe: Rect2 = Rect2(insets.position, SafeAreaScript.BASE_SIZE - insets.position - insets.size)
	var clamped_position: Vector2 = rect_value.position
	clamped_position.x = clampf(clamped_position.x, safe.position.x, safe.position.x + safe.size.x - rect_value.size.x)
	clamped_position.y = clampf(clamped_position.y, safe.position.y, safe.position.y + safe.size.y - rect_value.size.y)
	return Rect2(clamped_position, rect_value.size)
