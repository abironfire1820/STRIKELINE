extends Node3D
class_name CameraRig

# PRD §10.1 — over-the-shoulder camera at the pivot with a colliding spring arm.
# All numbers come from Data/controls.json.

const GameConfigScript = preload("res://Core/GameConfig.gd")

var camera: Camera3D = null
var target: Node3D = null

# §10.1 rig
var pivot_height_stand: float = 1.55
var pivot_height_crouch: float = 1.05
var pivot_height_prone: float = 0.45
var pivot_tween: float = 0.20
var shoulder_x: float = 0.55
var default_distance: float = 2.40
var ads_shoulder_x: float = 0.35
var ads_distance: float = 1.20
# PRD §10.1 says the ADS offset follows `ads_time`; that value lives on each weapon
# (`Data/weapons.json` → `ads`) and arrives with M5. Until then use the pistol's 0.12 s.
var ads_tween: float = 0.12
var fov: float = 70.0
var sprint_fov_add: float = 6.0
var sprint_fov_tween: float = 0.25
var near: float = 0.08
var far: float = 250.0
var collision_radius: float = 0.20
var collision_margin: float = 0.15
var min_distance: float = 0.60
var return_speed: float = 6.0
var shoulder_swap_seconds: float = 0.25

# §9.2 look
var yaw_deg_per_px: float = 0.18
var pitch_deg_per_px: float = 0.14
var sensitivity: float = 1.0
var invert_y: bool = false
var pitch_min_deg: float = -70.0
var pitch_max_deg: float = 60.0

var yaw: float = 0.0
var pitch: float = 0.0
var ads: bool = false
var sprinting: bool = false
var shoulder_side: float = 1.0
# PRD §10.1 acceptance: the character's centre of mass projects between 0.28 and 0.40 of the
# screen width. The literal x +0.55 m offset lands outside that on 16:9 (0.408) and 20:9 (0.426),
# so the lateral offset is derived from this fraction instead (DEC-035).
var character_screen_fraction: float = 0.34

var _pivot_height: float = 1.55
var _pivot_from: float = 1.55
var _pivot_to: float = 1.55
var _pivot_left: float = 0.0
var _shoulder: float = 0.55
var _shoulder_target: float = 0.55
var _shoulder_speed: float = 0.0
var _distance: float = 2.40
var _distance_target: float = 2.40
var _distance_speed: float = 0.0
var _effective_distance: float = 2.40
var _fov: float = 70.0
var _fov_target: float = 70.0
var _fov_speed: float = 0.0


func _ready() -> void:
	_load_config()
	if camera == null:
		camera = get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		add_child(camera)
	camera.near = near
	camera.far = far
	camera.fov = _fov
	camera.current = true
	set_physics_process(true)


func _load_config() -> void:
	var controls: Dictionary = GameConfigScript.get_data("controls")
	if controls.is_empty():
		return
	pivot_height_stand = float(controls.get("camera_pivot_height_stand", pivot_height_stand))
	pivot_height_crouch = float(controls.get("camera_pivot_height_crouch", pivot_height_crouch))
	pivot_height_prone = float(controls.get("camera_pivot_height_prone", pivot_height_prone))
	pivot_tween = float(controls.get("camera_pivot_tween_seconds", pivot_tween))
	shoulder_x = float(controls.get("camera_shoulder_offset_x", shoulder_x))
	default_distance = float(controls.get("camera_distance", default_distance))
	ads_shoulder_x = float(controls.get("camera_ads_offset_x", ads_shoulder_x))
	ads_distance = float(controls.get("camera_ads_distance", ads_distance))
	fov = float(controls.get("camera_fov", fov))
	sprint_fov_add = float(controls.get("camera_sprint_fov_add", sprint_fov_add))
	sprint_fov_tween = float(controls.get("camera_sprint_fov_tween", sprint_fov_tween))
	near = float(controls.get("camera_near", near))
	far = float(controls.get("camera_far", far))
	collision_radius = float(controls.get("camera_collision_radius", collision_radius))
	collision_margin = float(controls.get("camera_collision_margin", collision_margin))
	min_distance = float(controls.get("camera_min_distance", min_distance))
	return_speed = float(controls.get("camera_return_speed", return_speed))
	shoulder_swap_seconds = float(controls.get("camera_shoulder_swap_seconds", shoulder_swap_seconds))
	character_screen_fraction = float(controls.get("camera_character_screen_fraction", character_screen_fraction))
	yaw_deg_per_px = float(controls.get("look_yaw_deg_per_px", yaw_deg_per_px))
	pitch_deg_per_px = float(controls.get("look_pitch_deg_per_px", pitch_deg_per_px))
	pitch_min_deg = float(controls.get("look_pitch_min_deg", pitch_min_deg))
	pitch_max_deg = float(controls.get("look_pitch_max_deg", pitch_max_deg))
	sensitivity = float(controls.get("look_sensitivity_default", sensitivity))
	_fov = fov
	_pivot_height = pivot_height_stand
	_pivot_from = _pivot_height
	_pivot_to = _pivot_height
	_shoulder = _screen_offset(default_distance, shoulder_x) * shoulder_side
	_shoulder_target = _shoulder
	_distance = default_distance
	_distance_target = default_distance
	_effective_distance = default_distance
	_fov_target = _fov


func setup(player: Node3D) -> void:
	target = player
	if camera != null and is_inside_tree():
		camera.current = true


func _physics_process(delta: float) -> void:
	_update_pivot(delta)
	_update_shoulder(delta)
	_update_distance(delta)
	_update_fov(delta)
	if camera == null or target == null:
		return

	var basis: Basis = Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var pivot: Vector3 = target.global_position + Vector3.UP * _pivot_height
	# +basis.z is behind the camera forward (-Z), i.e. over the shoulder and back.
	var offset: Vector3 = basis.x * _shoulder + basis.z * _distance
	var allowed: float = _collision_distance(pivot, offset)
	if allowed < _effective_distance:
		_effective_distance = allowed
	else:
		# PRD §10.1: the camera returns to its full distance at 6 m/s, never snapping.
		_effective_distance = minf(allowed, _effective_distance + return_speed * delta)
	var offset_length: float = offset.length()
	if offset_length <= 0.001:
		camera.global_transform = Transform3D(basis, pivot)
		return
	camera.global_transform = Transform3D(basis, pivot + offset / offset_length * _effective_distance)


func _update_pivot(delta: float) -> void:
	var wanted: float = pivot_height_stand
	if target != null and target.has_method("stance_name"):
		match str(target.stance_name()):
			"crouch":
				wanted = pivot_height_crouch
			"prone":
				wanted = pivot_height_prone
	if not is_equal_approx(wanted, _pivot_to):
		_pivot_from = _pivot_height
		_pivot_to = wanted
		_pivot_left = pivot_tween
	if _pivot_left <= 0.0:
		_pivot_height = _pivot_to
		return
	_pivot_left = maxf(0.0, _pivot_left - delta)
	var alpha: float = 1.0 if pivot_tween <= 0.0 else 1.0 - _pivot_left / pivot_tween
	_pivot_height = lerpf(_pivot_from, _pivot_to, clampf(alpha, 0.0, 1.0))


# Lateral camera offset that puts the character's centre at `character_screen_fraction` of the
# screen width: frac = 0.5 - offset / (2 * distance * tan(fov/2) * aspect).
func _screen_offset(distance: float, fallback: float) -> float:
	if character_screen_fraction <= 0.02 or character_screen_fraction >= 0.48:
		return fallback
	var aspect: float = 16.0 / 9.0
	var viewport: Viewport = get_viewport()
	if viewport != null:
		var size: Vector2 = viewport.get_visible_rect().size
		if size.x > 1.0 and size.y > 1.0:
			aspect = size.x / size.y
	var tan_v: float = tan(deg_to_rad(_fov) * 0.5)
	return 2.0 * (0.5 - character_screen_fraction) * distance * tan_v * aspect


# Linear tweens: the rate is fixed when the target changes, so the move always finishes in
# exactly `seconds` (an exponential ease would still be visibly short after 0.25 s).
func _update_shoulder(delta: float) -> void:
	# The wanted offset depends on the current FOV and viewport aspect, so sprint FOV changes and
	# rotated/short screens keep the character on the same screen fraction.
	var wanted: float = _screen_offset(
		ads_distance if ads else default_distance,
		ads_shoulder_x if ads else shoulder_x
	) * shoulder_side
	# A 1 cm dead band keeps the sprint FOV ramp from restarting the tween every frame.
	if absf(wanted - _shoulder_target) > 0.01:
		_shoulder_target = wanted
		_shoulder_speed = absf(wanted - _shoulder) / maxf(ads_tween if ads else shoulder_swap_seconds, 0.0001)
	_shoulder = move_toward(_shoulder, _shoulder_target, _shoulder_speed * delta)


func _update_distance(delta: float) -> void:
	var wanted: float = ads_distance if ads else default_distance
	if not is_equal_approx(wanted, _distance_target):
		_distance_target = wanted
		_distance_speed = absf(wanted - _distance) / maxf(ads_tween if ads else shoulder_swap_seconds, 0.0001)
	_distance = move_toward(_distance, _distance_target, _distance_speed * delta)


func _update_fov(delta: float) -> void:
	var wanted: float = fov + (sprint_fov_add if sprinting else 0.0)
	if not is_equal_approx(wanted, _fov_target):
		_fov_target = wanted
		_fov_speed = absf(wanted - _fov) / maxf(sprint_fov_tween, 0.0001)
	_fov = move_toward(_fov, _fov_target, _fov_speed * delta)
	if camera != null:
		camera.fov = _fov


# Sphere-cast from the pivot to the wanted camera position (§10.1).
func _collision_distance(pivot: Vector3, offset: Vector3) -> float:
	var full_length: float = offset.length()
	if not is_inside_tree() or full_length <= 0.001:
		return full_length
	var world: World3D = get_world_3d()
	if world == null:
		return full_length
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	if space == null:
		return full_length
	var sphere := SphereShape3D.new()
	sphere.radius = collision_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, pivot)
	query.motion = offset
	query.collision_mask = 1
	if target is CollisionObject3D:
		query.exclude = [(target as CollisionObject3D).get_rid()]
	var hit: PackedFloat32Array = space.cast_motion(query)
	if hit.size() < 2:
		return full_length
	var fraction: float = clampf(hit[0], 0.0, 1.0)
	if fraction >= 1.0:
		return full_length
	return maxf(min_distance, full_length * fraction - collision_margin)


# PRD §9.2: right-zone drag turns the view; positive drag x turns right (yaw down).
func look(relative_px: Vector2) -> void:
	var yaw_delta: float = relative_px.x * yaw_deg_per_px * sensitivity
	var pitch_delta: float = relative_px.y * pitch_deg_per_px * sensitivity
	if invert_y:
		pitch_delta = -pitch_delta
	yaw = wrapf(yaw - deg_to_rad(yaw_delta), -PI, PI)
	pitch = clampf(
		pitch - deg_to_rad(pitch_delta),
		deg_to_rad(pitch_min_deg),
		deg_to_rad(pitch_max_deg)
	)


func set_ads(on: bool) -> void:
	ads = on


func set_sprint(on: bool) -> void:
	sprinting = on


func swap_shoulder() -> void:
	shoulder_side = -shoulder_side


func pivot_height() -> float:
	return _pivot_height


# The current camera yaw in radians (0 looks down -Z). PlayerInput reads it so the joystick
# can be turned into world space.
func get_yaw() -> float:
	return yaw


func camera_distance() -> float:
	return _effective_distance


# PRD §10.4: the aim point is the first hit on layers 1–2 along the camera forward, max 300 m.
func aim_point(max_distance: float = 300.0) -> Vector3:
	if camera == null:
		return global_position - global_basis.z * max_distance
	var from: Vector3 = camera.global_position
	var forward: Vector3 = -camera.global_basis.z
	var to: Vector3 = from + forward * max_distance
	if is_inside_tree() and get_world_3d() != null:
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		if space != null:
			var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 2)
			var hit: Dictionary = space.intersect_ray(query)
			if not hit.is_empty():
				return hit["position"]
	return to
