extends RefCounted
class_name HudLayout

# Resolves HUD element rectangles from Data/hud_default.json plus user://hud_layout.json.
# Positions are design-space (1280x720) centres and are offset by the safe-area insets.

const GameConfigScript = preload("res://Core/GameConfig.gd")
const SafeAreaScript = preload("res://Core/SafeArea.gd")

const LAYOUT_VERSION: int = 1
const LAYOUT_PATH: String = "user://hud_layout.json"

# Actual viewport in design units. With `expand` stretch a 20:9 phone gives 1600x720; edge-anchored
# elements must follow the real edge, not the 1280x720 nominal base.
static var viewport_size: Vector2 = SafeAreaScript.BASE_SIZE


static func set_viewport(size: Vector2) -> void:
	viewport_size = Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0))
	SafeAreaScript.set_viewport(size)


static func reset_viewport() -> void:
	viewport_size = SafeAreaScript.BASE_SIZE
	SafeAreaScript.reset_viewport()


static func viewport_extra() -> Vector2:
	return Vector2(
		maxf(viewport_size.x - SafeAreaScript.BASE_SIZE.x, 0.0),
		maxf(viewport_size.y - SafeAreaScript.BASE_SIZE.y, 0.0)
	)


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
static func anchor_offset(element_name: String, insets: Rect2) -> Vector2:
	var anchor: String = str(spec(element_name).get("anchor", "center"))
	var extra: Vector2 = viewport_extra()
	var offset: Vector2 = Vector2.ZERO
	var parts: PackedStringArray = anchor.split("_")
	var horizontal: String = parts[0] if parts.size() > 0 else "center"
	var vertical: String = parts[1] if parts.size() > 1 else "center"
	if horizontal == "left":
		offset.x += insets.position.x
	elif horizontal == "right":
		offset.x += extra.x - insets.size.x
	else:
		offset.x += extra.x * 0.5
	if vertical == "top":
		offset.y += insets.position.y
	elif vertical == "bottom":
		offset.y += extra.y - insets.size.y
	else:
		offset.y += extra.y * 0.5
	return offset

static func center(element_name: String, entry: Dictionary, insets: Rect2) -> Vector2:
	return Vector2(float(entry.get("x", 0.0)), float(entry.get("y", 0.0))) + anchor_offset(element_name, insets)



static func rect(element_name: String, entry: Dictionary, insets: Rect2) -> Rect2:
	var element_size: Vector2 = size(element_name, entry)
	var element_center: Vector2 = center(element_name, entry, insets)
	return Rect2(element_center - element_size * 0.5, element_size)


static func clamp_rect_to_safe(rect_value: Rect2, insets: Rect2) -> Rect2:
	var safe: Rect2 = Rect2(insets.position, viewport_size - insets.position - insets.size)
	var clamped_position: Vector2 = rect_value.position
	clamped_position.x = clampf(clamped_position.x, safe.position.x, safe.position.x + safe.size.x - rect_value.size.x)
	clamped_position.y = clampf(clamped_position.y, safe.position.y, safe.position.y + safe.size.y - rect_value.size.y)
	return Rect2(clamped_position, rect_value.size)


# ---------------------------------------------------------------------------
# HUD editor model (PRD §16.3): move, snap, resize, opacity, overlap, undo.
# ---------------------------------------------------------------------------

static func grid_px() -> float:
	return float(data().get("grid_px", 8))


static func snap_center(point: Vector2, snap: bool = true) -> Vector2:
	if not snap:
		return point
	var grid: float = maxf(grid_px(), 1.0)
	return Vector2(roundf(point.x / grid) * grid, roundf(point.y / grid) * grid)


static func move_element(
	layout: Dictionary,
	element_name: String,
	target_center: Vector2,
	insets: Rect2,
	snap: bool = true
) -> Dictionary:
	var entry: Dictionary = element(element_name, layout).duplicate(true)
	if not bool(spec(element_name).get("editable", false)):
		return entry
	var element_size: Vector2 = size(element_name, entry)
	var desired: Vector2 = snap_center(target_center, snap)
	var clamped: Rect2 = clamp_rect_to_safe(Rect2(desired - element_size * 0.5, element_size), insets)
	var resolved_center: Vector2 = clamped.position + element_size * 0.5
	var offset: Vector2 = anchor_offset(element_name, insets)
	entry["x"] = resolved_center.x - offset.x
	entry["y"] = resolved_center.y - offset.y
	var slot_name: String = active_slot(layout)
	if not layout.get("slots", {}).has(slot_name):
		layout["slots"][slot_name] = {}
	layout["slots"][slot_name][element_name] = entry
	return entry


static func set_element_scale(layout: Dictionary, element_name: String, value: float) -> Dictionary:
	var entry: Dictionary = element(element_name, layout).duplicate(true)
	entry["scale"] = clamp_scale(value)
	layout["slots"][active_slot(layout)][element_name] = entry
	return entry


static func set_element_alpha(layout: Dictionary, element_name: String, value: float) -> Dictionary:
	var entry: Dictionary = element(element_name, layout).duplicate(true)
	entry["alpha"] = clamp_alpha(value)
	layout["slots"][active_slot(layout)][element_name] = entry
	return entry


static func set_active_slot(layout: Dictionary, slot_name: String) -> void:
	if slot_name in ["A", "B", "C"]:
		layout["active"] = slot_name


# Returns pairs [name_a, name_b] of editable controls whose touch areas overlap.
static func overlaps(layout: Dictionary, insets: Rect2, ignored: Array = []) -> Array:
	var names: Array[String] = []
	for name: String in spec_keys():
		if not bool(spec(name).get("editable", false)):
			continue
		if ignored.has(name):
			continue
		if size(name, element(name, layout)).length() <= 0.0:
			continue
		names.append(name)

	var pairs: Array = []
	for first_index: int in range(names.size()):
		for second_index: int in range(first_index + 1, names.size()):
			var first_name: String = names[first_index]
			var second_name: String = names[second_index]
			if _pair_overlaps(first_name, second_name, layout, insets):
				pairs.append([first_name, second_name])
	return pairs


static func _pair_overlaps(first_name: String, second_name: String, layout: Dictionary, insets: Rect2) -> bool:
	var first_entry: Dictionary = element(first_name, layout)
	var second_entry: Dictionary = element(second_name, layout)
	var first_spec: Dictionary = spec(first_name)
	var second_spec: Dictionary = spec(second_name)
	var first_center: Vector2 = center(first_name, first_entry, insets)
	var second_center: Vector2 = center(second_name, second_entry, insets)
	var first_size: Vector2 = size(first_name, first_entry)
	var second_size: Vector2 = size(second_name, second_entry)
	if first_spec.has("diameter") and second_spec.has("diameter"):
		return first_center.distance_to(second_center) < (first_size.x + second_size.x) * 0.5
	var first_rect: Rect2 = Rect2(first_center - first_size * 0.5, first_size)
	var second_rect: Rect2 = Rect2(second_center - second_size * 0.5, second_size)
	return first_rect.intersects(second_rect)


# Small state holder the HUD editor screen uses (T10): 20-step undo.
class EditState:
	var layout: Dictionary
	var insets: Rect2
	var undo_stack: Array = []
	var max_undo: int = 20

	func _init(initial_layout: Dictionary, layout_insets: Rect2) -> void:
		layout = initial_layout
		insets = layout_insets

	func snapshot() -> void:
		undo_stack.push_back(layout.duplicate(true))
		if undo_stack.size() > max_undo:
			undo_stack.pop_front()

	func move(element_name: String, target_center: Vector2, snap: bool = true) -> Dictionary:
		snapshot()
		return load("res://Core/HudLayout.gd").move_element(layout, element_name, target_center, insets, snap)

	func set_scale(element_name: String, value: float) -> Dictionary:
		snapshot()
		return load("res://Core/HudLayout.gd").set_element_scale(layout, element_name, value)

	func set_alpha(element_name: String, value: float) -> Dictionary:
		snapshot()
		return load("res://Core/HudLayout.gd").set_element_alpha(layout, element_name, value)

	func reset() -> void:
		snapshot()
		var helper = load("res://Core/HudLayout.gd")
		var defaults: Dictionary = helper.default_layout()
		layout["slots"][helper.active_slot(layout)] = defaults["slots"]["A"].duplicate(true)

	func undo() -> bool:
		if undo_stack.is_empty():
			return false
		layout = undo_stack.pop_back()
		return true

	func overlaps(ignored: Array = []) -> Array:
		return load("res://Core/HudLayout.gd").overlaps(layout, insets, ignored)

	func has_undo() -> bool:
		return not undo_stack.is_empty()
