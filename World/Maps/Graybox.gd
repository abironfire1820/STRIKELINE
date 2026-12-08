extends Node3D

# M2 graybox arena (PRD §7.9 / M2): enough geometry to test movement, stances, jump and the
# camera on the phone. This is NOT the M7 map. The player mesh is PLACEHOLDER_do_not_ship.

const PlayerControllerScript = preload("res://Player/PlayerController.gd")
const CameraRigScript = preload("res://Player/CameraRig.gd")
const PlayerInputScript = preload("res://Player/PlayerInput.gd")
const GameConfigScript = preload("res://Core/GameConfig.gd")

const PLACEHOLDER_NAME: String = "PLACEHOLDER_do_not_ship"
const SPAWN_POINT: Vector3 = Vector3(0, 0.05, 6)

const FLOOR_COLOR: Color = Color(0.12, 0.14, 0.17)
const WALL_COLOR: Color = Color(0.17, 0.19, 0.23)
const COVER_COLOR: Color = Color(0.22, 0.25, 0.30)
const PLATFORM_COLOR: Color = Color(0.19, 0.23, 0.28)

var player = null
var rig = null
var hud_input = null
var placeholder_mesh: MeshInstance3D = null
var placeholder_visor: MeshInstance3D = null
var _team_color: Color = Color(0.18, 0.82, 1.0)
var _stand_height: float = 1.75


func _ready() -> void:
	_team_color = _read_team_color()
	_build_environment()
	_build_geometry()
	_spawn_player()
	_wire_hud()
	set_process(true)


func _process(_delta: float) -> void:
	# The placeholder capsule follows the stance height so crouching is visible before M3.
	if player == null or placeholder_mesh == null:
		return
	var height: float = float(player.capsule_height)
	var ratio: float = clampf(height / maxf(_stand_height, 0.01), 0.2, 1.0)
	placeholder_mesh.scale = Vector3(1.0, ratio, 1.0)
	placeholder_mesh.position = Vector3(0.0, height * 0.5, 0.0)
	if placeholder_visor != null:
		placeholder_visor.position = Vector3(0.0, height - 0.13, -0.30)


func _read_team_color() -> Color:
	var match_data: Dictionary = GameConfigScript.get_data("match")
	var teams: Array = match_data.get("teams", [])
	if teams.is_empty():
		return Color(0.18, 0.82, 1.0)
	return Color.from_string(str(teams[0].get("color", "#2FD0FF")), Color(0.18, 0.82, 1.0))


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.07, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.60, 0.66, 0.74)
	env.ambient_light_energy = 0.55
	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	sun.light_energy = 1.1
	sun.shadow_enabled = false
	add_child(sun)


func _build_geometry() -> void:
	# 40 x 40 arena with 6 m walls.
	_add_box("Floor", Vector3(40, 0.5, 40), Vector3(0, -0.25, 0), FLOOR_COLOR)
	_add_box("Wall_North", Vector3(40, 6, 0.5), Vector3(0, 3, -20), WALL_COLOR)
	_add_box("Wall_South", Vector3(40, 6, 0.5), Vector3(0, 3, 20), WALL_COLOR)
	_add_box("Wall_East", Vector3(0.5, 6, 40), Vector3(20, 3, 0), WALL_COLOR)
	_add_box("Wall_West", Vector3(0.5, 6, 40), Vector3(-20, 3, 0), WALL_COLOR)

	# Crouch cover (2.4 x 1.0 x 0.8 like the PRD barriers).
	_add_box("Cover_1", Vector3(2.4, 1.0, 0.8), Vector3(-6, 0.5, 0), COVER_COLOR)
	_add_box("Cover_2", Vector3(2.4, 1.0, 0.8), Vector3(6, 0.5, 0), COVER_COLOR)
	_add_box("Cover_3", Vector3(2.4, 1.0, 0.8), Vector3(0, 0.5, -2), COVER_COLOR)
	_add_box("Cover_4", Vector3(2.4, 1.0, 0.8), Vector3(-6, 0.5, -12), COVER_COLOR)
	_add_box("Cover_5", Vector3(2.4, 1.0, 0.8), Vector3(6, 0.5, -12), COVER_COLOR)

	# Low tunnel: a 1.30 m ceiling that blocks standing but lets a crouch through.
	_add_box("Tunnel_Roof", Vector3(5, 0.3, 3), Vector3(-13, 1.45, -2), WALL_COLOR)
	_add_box("Tunnel_Pillar_A", Vector3(0.4, 1.3, 3), Vector3(-15.4, 0.65, -2), WALL_COLOR)
	_add_box("Tunnel_Pillar_B", Vector3(0.4, 1.3, 3), Vector3(-10.6, 0.65, -2), WALL_COLOR)

	# 0.6 m platform for jump / landing checks.
	_add_box("Platform", Vector3(3, 0.6, 3), Vector3(9, 0.3, -7), PLATFORM_COLOR)

	# 2 m wall to test the camera pull-in.
	_add_box("Camera_Wall", Vector3(4, 2.5, 0.4), Vector3(0, 1.25, 12), WALL_COLOR)


func _add_box(box_name: String, size: Vector3, center: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = box_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = center

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)

	var mesh_instance := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = _material(color)
	body.add_child(mesh_instance)

	add_child(body)
	return body


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	material.metallic = 0.0
	return material


func _spawn_player() -> void:
	player = PlayerControllerScript.new()
	player.name = "Player"
	player.position = SPAWN_POINT
	add_child(player)
	_stand_height = float(player.capsule_height_stand)
	_build_placeholder_visual()

	rig = CameraRigScript.new()
	rig.name = "CameraRig"
	add_child(rig)
	rig.setup(player)


func _build_placeholder_visual() -> void:
	var capsule := CapsuleMesh.new()
	capsule.radius = float(player.capsule_radius)
	capsule.height = _stand_height
	capsule.radial_segments = 16
	capsule.rings = 4

	var suit := StandardMaterial3D.new()
	suit.albedo_color = Color(0.078, 0.086, 0.102)
	suit.roughness = 0.75

	placeholder_mesh = MeshInstance3D.new()
	placeholder_mesh.name = PLACEHOLDER_NAME
	placeholder_mesh.mesh = capsule
	placeholder_mesh.material_override = suit
	placeholder_mesh.position = Vector3(0, _stand_height * 0.5, 0)
	player.add_child(placeholder_mesh)

	var visor_mesh := BoxMesh.new()
	visor_mesh.size = Vector3(0.26, 0.08, 0.06)
	var visor_material := StandardMaterial3D.new()
	visor_material.albedo_color = _team_color * 0.25
	visor_material.emission_enabled = true
	visor_material.emission = _team_color
	visor_material.emission_energy_multiplier = 2.0

	placeholder_visor = MeshInstance3D.new()
	placeholder_visor.name = "Visor"
	placeholder_visor.mesh = visor_mesh
	placeholder_visor.material_override = visor_material
	placeholder_visor.position = Vector3(0, _stand_height - 0.13, -0.30)
	player.add_child(placeholder_visor)


func _wire_hud() -> void:
	var shell: Node = _find_hud_shell()
	if shell == null:
		return
	hud_input = PlayerInputScript.new()
	hud_input.name = "PlayerInput"
	add_child(hud_input)
	hud_input.setup(player, rig, shell)
	if shell.has_method("hide_backdrop"):
		shell.hide_backdrop()


func _find_hud_shell() -> Node:
	var node: Node = get_parent()
	while node != null:
		if node.has_method("hide_backdrop"):
			return node
		node = node.get_parent()
	return null
