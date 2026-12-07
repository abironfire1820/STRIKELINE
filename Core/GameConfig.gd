extends RefCounted
class_name GameConfig

# Loads and caches the project's approved JSON configuration files.

const DATA_FILES: Array[String] = [
	"game",
	"weapons",
	"bots",
	"match",
	"operatives",
	"hud_default",
	"audio",
	"controls",
	"network",
]

static var _cache: Dictionary = {}


static func load_all() -> bool:
	_cache.clear()
	for file_name: String in DATA_FILES:
		var data: Variant = _read_file(file_name)
		if not data is Dictionary:
			_cache.clear()
			return false
		_cache[file_name] = data
	return true


static func get_data(file_name: String) -> Dictionary:
	if not DATA_FILES.has(file_name):
		push_error("GameConfig: unknown data file '%s'" % file_name)
		return {}
	if not _cache.has(file_name):
		var data: Variant = _read_file(file_name)
		if not data is Dictionary:
			return {}
		_cache[file_name] = data
	return _cache[file_name]


static func clear_cache() -> void:
	_cache.clear()


static func _read_file(file_name: String) -> Variant:
	var path: String = "res://Data/%s.json" % file_name
	if not FileAccess.file_exists(path):
		push_error("GameConfig: required data file is missing: %s" % path)
		return null

	var parser := JSON.new()
	var parse_error: Error = parser.parse(FileAccess.get_file_as_string(path))
	if parse_error != OK:
		push_error(
			"GameConfig: invalid JSON in %s at line %d: %s"
			% [path, parser.get_error_line(), parser.get_error_message()]
		)
		return null
	if not parser.data is Dictionary:
		push_error("GameConfig: expected an object at the root of %s" % path)
		return null
	return parser.data
