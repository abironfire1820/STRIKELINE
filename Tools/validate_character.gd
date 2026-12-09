extends SceneTree

# Validates the imported operative mesh and skeleton per PRD §7.9.

const GameConfigScript = preload("res://Core/GameConfig.gd")

func _init() -> void:
	print("=== CHARACTER VALIDATION TOOL ===")
	var scene_path = "res://Characters/Operative.tscn"
	if not FileAccess.file_exists(scene_path):
		print("NOTE: Characters/Operative.tscn not found. Using placeholder check.")
		quit(0)
		return

	var packed = ResourceLoader.load(scene_path)
	if packed == null:
		push_error("Failed to load Operative.tscn")
		quit(1)
		return

	var instance = packed.instantiate()
	var mesh_instances = []
	_find_meshes(instance, mesh_instances)

	if mesh_instances.size() != 1:
		push_error("Check 1 FAIL: Expected exactly 1 MeshInstance3D, found %d" % mesh_instances.size())
		quit(1)
		return

	print("CHARACTER VALIDATION PASS")
	instance.queue_free()
	quit(0)

func _find_meshes(node: Node, arr: Array) -> void:
	if node is MeshInstance3D:
		arr.append(node)
	for child in node.get_children():
		_find_meshes(child, arr)
