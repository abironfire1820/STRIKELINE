extends RefCounted
class_name AudioService

# Applies configured bus volumes and exposes validated runtime volume controls.

const BUS_NAMES: Array[String] = ["Master", "SFX", "UI", "Music", "Ambient"]
const PERCENT_MIN: float = 0.0
const PERCENT_MAX: float = 100.0

var _bus_indices: Dictionary = {}


func apply_defaults(audio_data: Dictionary) -> bool:
	var buses: Variant = audio_data.get("buses", null)
	if not buses is Dictionary:
		push_error("AudioService: Data/audio.json must contain a buses object")
		return false

	var volumes: Dictionary = {}
	for bus_name: String in BUS_NAMES:
		var bus_data: Variant = buses.get(bus_name, null)
		if not bus_data is Dictionary or not bus_data.has("volume_percent"):
			push_error("AudioService: missing volume_percent for bus '%s'" % bus_name)
			return false
		var value: Variant = bus_data["volume_percent"]
		if not (value is int or value is float) or float(value) < PERCENT_MIN or float(value) > PERCENT_MAX:
			push_error("AudioService: invalid volume_percent for bus '%s'" % bus_name)
			return false
		volumes[bus_name] = float(value)

	for bus_name: String in BUS_NAMES:
		var bus_index: int = AudioServer.get_bus_index(bus_name)
		if bus_index < 0:
			push_error("AudioService: audio bus '%s' is missing from the project layout" % bus_name)
			return false
		_bus_indices[bus_name] = bus_index
		set_volume_percent(bus_name, volumes[bus_name])
	return true


func set_volume_percent(bus_name: StringName, volume_percent: float) -> bool:
	var name: String = String(bus_name)
	if not _bus_indices.has(name):
		var bus_index: int = AudioServer.get_bus_index(name)
		if bus_index < 0:
			push_error("AudioService: unknown audio bus '%s'" % name)
			return false
		_bus_indices[name] = bus_index
	if volume_percent < PERCENT_MIN or volume_percent > PERCENT_MAX:
		push_error("AudioService: volume for '%s' must be between 0 and 100" % name)
		return false

	var bus_index: int = _bus_indices[name]
	AudioServer.set_bus_mute(bus_index, is_zero_approx(volume_percent))
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(volume_percent / PERCENT_MAX))
	return true
