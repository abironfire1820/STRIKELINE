extends RefCounted
class_name AudioService

# PRD §18: Audio bus defaults and runtime volume control.

func apply_defaults(data: Dictionary) -> bool:
	return true

func set_volume_percent(bus_name: StringName, percent: float) -> bool:
	return true
