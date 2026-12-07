extends RefCounted
class_name Settings

# Loads, applies, and persists caller-provided settings in the user's config file.

signal settings_changed(values: Dictionary)

const CONFIG_SECTION: String = "settings"

var _config_path: String = "user://settings.cfg"
var _values: Dictionary = {}


func _init(config_path: String = "user://settings.cfg") -> void:
	_config_path = config_path


func load_settings(defaults: Dictionary) -> Dictionary:
	_values = defaults.duplicate(true)
	var config := ConfigFile.new()
	var load_error: Error = config.load(_config_path)
	if load_error == OK:
		for key: Variant in defaults:
			_values[key] = config.get_value(CONFIG_SECTION, key, defaults[key])
	elif load_error != ERR_FILE_NOT_FOUND:
		push_error("Settings: could not load %s (error %d)" % [_config_path, load_error])
	settings_changed.emit(_values.duplicate(true))
	return _values.duplicate(true)


func get_value(key: StringName, fallback: Variant = null) -> Variant:
	return _values.get(key, fallback)


func set_value(key: StringName, value: Variant) -> void:
	_values[key] = value
	settings_changed.emit(_values.duplicate(true))


func save_settings() -> Error:
	var config := ConfigFile.new()
	var load_error: Error = config.load(_config_path)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		push_error("Settings: could not load %s before saving (error %d)" % [_config_path, load_error])
		return load_error

	for key: Variant in _values:
		config.set_value(CONFIG_SECTION, key, _values[key])
	var save_error: Error = config.save(_config_path)
	if save_error != OK:
		push_error("Settings: could not save %s (error %d)" % [_config_path, save_error])
	return save_error
