extends RefCounted
class_name SafeArea

# Queries the Android display safe area and exposes helper rects.

static var _cached_safe_area: Rect2 = Rect2()


static func refresh() -> Rect2:
	var safe_area: Rect2 = Rect2(0, 0, 1280, 720)
	if DisplayServer.has_method("get_display_safe_area"):
		var result: Rect2 = DisplayServer.get_display_safe_area()
		if result.size != Vector2(0, 0):
			safe_area = result
	_cached_safe_area = safe_area
	return _cached_safe_area


static func get_safe_area() -> Rect2:
	if _cached_safe_area.size == Vector2(0, 0):
		return refresh()
	return _cached_safe_area


static func apply_to_rect(base_rect: Rect2) -> Rect2:
	var safe: Rect2 = get_safe_area()
	return Rect2(
		base_rect.position.x + safe.position.x,
		base_rect.position.y + safe.position.y,
		base_rect.size.x - safe.size.x,
		base_rect.size.y - safe.size.y
	)


static func get_top_inset() -> float:
	return get_safe_area().position.y


static func get_bottom_inset() -> float:
	return get_safe_area().size.y


static func get_left_inset() -> float:
	return get_safe_area().position.x


static func get_right_inset() -> float:
	return get_safe_area().size.x
