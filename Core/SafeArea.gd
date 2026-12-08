extends RefCounted
class_name SafeArea

# Queries the Android display safe area and exposes it as base-space insets.
# `get_safe_area()` returns Rect2(position = left/top inset, size = right/bottom inset)
# in the 1280x720 design space, so HUD elements can be anchored to the nearest edge.

const BASE_SIZE: Vector2 = Vector2(1280, 720)

static var _cached_safe_area: Rect2 = Rect2()
static var _has_cache: bool = false


static func reset_cache() -> void:
	_cached_safe_area = Rect2()
	_has_cache = false


static func refresh() -> Rect2:
	var screen_size: Vector2 = Vector2(DisplayServer.screen_get_size())
	var display_rect: Rect2 = Rect2()
	if DisplayServer.has_method("get_display_safe_area"):
		display_rect = DisplayServer.get_display_safe_area()
	_cached_safe_area = insets_for(screen_size, display_rect)
	_has_cache = true
	return _cached_safe_area


# Pure function so the conversion can be tested without a display server.
static func insets_for(screen_size: Vector2, display_rect: Rect2) -> Rect2:
	if screen_size.x <= 0 or screen_size.y <= 0:
		return Rect2()
	if display_rect.size.x <= 0 or display_rect.size.y <= 0:
		return Rect2()
	var scale: Vector2 = BASE_SIZE / screen_size
	var left: float = maxf(display_rect.position.x, 0.0) * scale.x
	var top: float = maxf(display_rect.position.y, 0.0) * scale.y
	var right: float = maxf(screen_size.x - (display_rect.position.x + display_rect.size.x), 0.0) * scale.x
	var bottom: float = maxf(screen_size.y - (display_rect.position.y + display_rect.size.y), 0.0) * scale.y
	return Rect2(left, top, right, bottom)


static func get_safe_area() -> Rect2:
	if not _has_cache:
		return refresh()
	return _cached_safe_area


static func apply_to_rect(base_rect: Rect2) -> Rect2:
	var safe: Rect2 = get_safe_area()
	return Rect2(
		base_rect.position.x + safe.position.x,
		base_rect.position.y + safe.position.y,
		maxf(base_rect.size.x - safe.position.x - safe.size.x, 0.0),
		maxf(base_rect.size.y - safe.position.y - safe.size.y, 0.0)
	)


static func get_top_inset() -> float:
	return get_safe_area().position.y


static func get_bottom_inset() -> float:
	return get_safe_area().size.y


static func get_left_inset() -> float:
	return get_safe_area().position.x


static func get_right_inset() -> float:
	return get_safe_area().size.x


# Current real viewport in design units (may be larger than BASE_SIZE due to expand stretch).
static var viewport_size: Vector2 = BASE_SIZE


static func set_viewport(size: Vector2) -> void:
	viewport_size = Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0))


static func reset_viewport() -> void:
	viewport_size = BASE_SIZE


# The drawable rectangle after subtracting all four insets.
# Uses the current real viewport size (may be larger than BASE_SIZE due to expand stretch).
static func get_safe_rect() -> Rect2:
	return apply_to_rect(Rect2(Vector2.ZERO, viewport_size))
