extends CharacterBody3D
class_name PlayerController

# PRD §9.1 — body, stances and jump. Every number comes from Data/controls.json.

const GameConfigScript = preload("res://Core/GameConfig.gd")

enum Stance { STAND, CROUCH, PRONE }

signal stance_changed(new_stance: int, previous_stance: int)
signal jumped
signal landed(impact_speed: float)

# §9.1 body
var capsule_radius: float = 0.35
var capsule_height_stand: float = 1.75
var capsule_height_crouch: float = 1.20
var capsule_height_prone: float = 0.50
var gravity: float = 20.0
var jump_velocity: float = 6.0
var jump_cooldown: float = 0.6
var coyote_time: float = 0.10
var jump_buffer: float = 0.12

# §9.1 speeds
var walk_speed: float = 2.4
var jog_speed: float = 4.2
var sprint_speed: float = 6.4
var crouch_speed: float = 2.3
var prone_speed: float = 1.1
var ground_accel: float = 25.0
var ground_decel: float = 30.0
var air_control: float = 0.35
var max_slope_deg: float = 40.0
var stick_walk_threshold: float = 0.5
var ads_speed_mult: float = 0.60
# §8.2 body yaw: the body follows the camera yaw while moving, and turns at 360°/s once
# the camera is more than 70° away while standing still.
var body_yaw_max_rate_deg: float = 540.0
var body_yaw_idle_rate_deg: float = 360.0
var body_yaw_idle_threshold_deg: float = 70.0

# §9.1 stance transitions
var stance_durations: Dictionary = {
	"stand_crouch": 0.20,
	"crouch_stand": 0.25,
	"crouch_prone": 0.35,
	"prone_crouch": 0.40,
}
var stand_headroom_required: float = 1.75
var prone_enabled: bool = false

# State
var stance: int = Stance.STAND
var capsule_height: float = 1.75
var current_speed: float = 0.0
var sprint_latched: bool = false
var ads: bool = false
# Local wish direction (x right, y forward), fed by PlayerInput (M02-T04).
var move_input: Vector2 = Vector2.ZERO
# Camera yaw in radians, written by PlayerInput from the CameraRig. The joystick is relative
# to the camera, so the controller needs the yaw to turn the wish direction into world space.
var camera_yaw: float = 0.0
var collision_shape: CollisionShape3D = null

var _from_height: float = 1.75
var _to_height: float = 1.75
var _transition_left: float = 0.0
var _transition_duration: float = 0.0
var _coyote_left: float = 0.0
var _buffer_left: float = 0.0
var _cooldown_left: float = 0.0
var _was_on_floor: bool = false
var _fall_speed: float = 0.0


func _ready() -> void:
	# project.godot layers: 1 world, 2 hitboxes, 3 player_bodies. The player collides with the
	# world only; the camera sphere-cast on layer 1 therefore never hits its own body.
	collision_layer = 1 << 2
	collision_mask = 1
	_load_config()
	_build_collision()
	floor_max_angle = deg_to_rad(clampf(max_slope_deg, 0.0, 89.0))
	# A jump request on the very first frame should not be swallowed.
	_coyote_left = coyote_time


func _load_config() -> void:
	var controls: Dictionary = GameConfigScript.get_data("controls")
	if controls.is_empty():
		return
	capsule_radius = float(controls.get("capsule_radius", capsule_radius))
	capsule_height_stand = float(controls.get("capsule_height_stand", capsule_height_stand))
	capsule_height_crouch = float(controls.get("capsule_height_crouch", capsule_height_crouch))
	capsule_height_prone = float(controls.get("capsule_height_prone", capsule_height_prone))
	gravity = float(controls.get("gravity", gravity))
	jump_velocity = float(controls.get("jump_velocity", jump_velocity))
	jump_cooldown = float(controls.get("jump_cooldown", jump_cooldown))
	coyote_time = float(controls.get("coyote_time", coyote_time))
	jump_buffer = float(controls.get("jump_buffer", jump_buffer))
	walk_speed = float(controls.get("walk_speed", walk_speed))
	jog_speed = float(controls.get("jog_speed", jog_speed))
	sprint_speed = float(controls.get("sprint_speed", sprint_speed))
	crouch_speed = float(controls.get("crouch_speed", crouch_speed))
	prone_speed = float(controls.get("prone_speed", prone_speed))
	ground_accel = float(controls.get("ground_accel", ground_accel))
	ground_decel = float(controls.get("ground_decel", ground_decel))
	air_control = float(controls.get("air_control", air_control))
	max_slope_deg = float(controls.get("max_slope_deg", max_slope_deg))
	stick_walk_threshold = float(controls.get("stick_walk_threshold", stick_walk_threshold))
	ads_speed_mult = float(controls.get("ads_speed_mult", ads_speed_mult))
	body_yaw_max_rate_deg = float(controls.get("body_yaw_max_rate_deg", body_yaw_max_rate_deg))
	body_yaw_idle_rate_deg = float(controls.get("body_yaw_idle_rate_deg", body_yaw_idle_rate_deg))
	body_yaw_idle_threshold_deg = float(controls.get("body_yaw_idle_threshold_deg", body_yaw_idle_threshold_deg))
	stance_durations["stand_crouch"] = float(controls.get("stance_stand_to_crouch", 0.20))
	stance_durations["crouch_stand"] = float(controls.get("stance_crouch_to_stand", 0.25))
	stance_durations["crouch_prone"] = float(controls.get("stance_crouch_to_prone", 0.35))
	stance_durations["prone_crouch"] = float(controls.get("stance_prone_to_crouch", 0.40))
	stand_headroom_required = float(controls.get("stand_headroom_required", stand_headroom_required))

	var game: Dictionary = GameConfigScript.get_data("game")
	prone_enabled = bool(game.get("prone_enabled", false))


func _build_collision() -> void:
	collision_shape = get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision_shape == null:
		collision_shape = CollisionShape3D.new()
		collision_shape.name = "CollisionShape3D"
		add_child(collision_shape)
	if not (collision_shape.shape is CapsuleShape3D):
		collision_shape.shape = CapsuleShape3D.new()
	var capsule: CapsuleShape3D = collision_shape.shape as CapsuleShape3D
	capsule.radius = capsule_radius
	capsule_height = capsule_height_stand
	_apply_shape()


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	_buffer_left = maxf(0.0, _buffer_left - delta)

	if is_on_floor():
		_coyote_left = coyote_time
	else:
		_coyote_left = maxf(0.0, _coyote_left - delta)
		velocity.y -= gravity * delta

	# A buffered press during the coyote window jumps immediately.
	if _buffer_left > 0.0 and _coyote_left > 0.0 and _cooldown_left <= 0.0:
		_start_jump()

	_update_stance_height(delta)

	var wish: Vector3 = _wish_velocity(delta)
	velocity.x = wish.x
	velocity.z = wish.z
	move_and_slide()

	current_speed = Vector2(velocity.x, velocity.z).length()
	_update_landing()
	_update_body_yaw(delta)


func _update_stance_height(delta: float) -> void:
	if _transition_left <= 0.0:
		return
	_transition_left = maxf(0.0, _transition_left - delta)
	var alpha: float = 1.0
	if _transition_duration > 0.0:
		alpha = 1.0 - _transition_left / _transition_duration
	capsule_height = lerpf(_from_height, _to_height, clampf(alpha, 0.0, 1.0))
	_apply_shape()


# Godot capsules cannot be shorter than their diameter, so the prone height (0.50 m) is
# raised to 2 × radius (0.70 m) for the collider; the logical height stays per PRD (DEC-033).
func _apply_shape() -> void:
	if collision_shape == null:
		return
	var shape_height: float = maxf(capsule_height, capsule_radius * 2.0)
	var capsule: CapsuleShape3D = collision_shape.shape as CapsuleShape3D
	if capsule != null:
		capsule.height = shape_height
	collision_shape.position = Vector3(0.0, shape_height * 0.5, 0.0)


func _wish_velocity(delta: float) -> Vector3:
	# The joystick is screen space: "forward" must mean "away from the camera", so the
	# wish direction is rotated by the camera yaw before it becomes a world vector.
	var direction: Vector2 = move_input.limit_length(1.0)
	var wish: Vector3 = _camera_relative(direction) * speed_limit()
	var rate: float = ground_accel
	if not is_on_floor():
		rate = ground_accel * air_control
	elif direction.length() < 0.01:
		rate = ground_decel
	var horizontal: Vector2 = Vector2(velocity.x, velocity.z).move_toward(
		Vector2(wish.x, wish.z), rate * delta
	)
	return Vector3(horizontal.x, velocity.y, horizontal.y)


# Rotates a screen-space joystick vector (x right, y forward) into the camera's yaw frame.
# Camera yaw 0 looks down -Z, so a forward push must go to -Z and a right push to +X.
func _camera_relative(direction: Vector2) -> Vector3:
	var yaw: float = camera_yaw
	var forward: Vector3 = Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right: Vector3 = Vector3(cos(yaw), 0.0, -sin(yaw))
	return (right * direction.x + forward * direction.y).limit_length(1.0)


# PRD §8.2: the body yaw follows the camera while moving, aiming or firing. Standing still and
# not aiming, the body waits until the camera is more than 70° away, then turns at 360°/s.
func _update_body_yaw(delta: float) -> void:
	var target_yaw: float = camera_yaw
	var difference: float = wrapf(target_yaw - rotation.y, -PI, PI)
	var magnitude: float = absf(rad_to_deg(difference))
	var moving: bool = current_speed > 0.1
	var rate_deg: float = body_yaw_max_rate_deg
	if not moving:
		if magnitude <= body_yaw_idle_threshold_deg:
			return
		rate_deg = body_yaw_idle_rate_deg
	var max_step: float = deg_to_rad(rate_deg) * delta
	rotation.y += clampf(difference, -max_step, max_step)


func _update_landing() -> void:
	var on_floor: bool = is_on_floor()
	if on_floor and not _was_on_floor:
		landed.emit(_fall_speed)
		_fall_speed = 0.0
	elif not on_floor:
		_fall_speed = maxf(0.0, -velocity.y)
	_was_on_floor = on_floor


func _start_jump() -> void:
	velocity.y = jump_velocity
	_buffer_left = 0.0
	_coyote_left = 0.0
	_cooldown_left = jump_cooldown
	jumped.emit()


# Called by PlayerInput (M02-T04) and by the JUMP button: the press is buffered, so it
# still jumps when it lands inside jump_buffer.
func request_jump() -> void:
	_buffer_left = jump_buffer


func toggle_crouch() -> void:
	if stance == Stance.CROUCH:
		set_stance(Stance.STAND)
	else:
		set_stance(Stance.CROUCH)


func toggle_prone() -> void:
	if not prone_enabled:
		return
	if stance == Stance.PRONE:
		set_stance(Stance.CROUCH)
	else:
		set_stance(Stance.PRONE)


func set_stance(target: int) -> bool:
	if target < Stance.STAND or target > Stance.PRONE:
		return false
	if target == stance:
		return false
	if target == Stance.PRONE and not prone_enabled:
		return false
	if target == Stance.STAND and not has_headroom(stand_headroom_required):
		return false

	var previous: int = stance
	stance = target
	if target != Stance.STAND:
		sprint_latched = false
	_from_height = capsule_height
	_to_height = stance_height(target)
	_transition_duration = _transition_seconds(previous, target)
	_transition_left = _transition_duration
	stance_changed.emit(stance, previous)
	return true


func stance_height(value: int = -1) -> float:
	var target: int = stance if value < 0 else value
	match target:
		Stance.CROUCH:
			return capsule_height_crouch
		Stance.PRONE:
			return capsule_height_prone
		_:
			return capsule_height_stand


func stance_name(value: int = -1) -> String:
	var target: int = stance if value < 0 else value
	match target:
		Stance.CROUCH:
			return "crouch"
		Stance.PRONE:
			return "prone"
		_:
			return "stand"


# PRD §9.1: the minimum applies when several sources are active — gait (walk ≤ 0.5 stick,
# jog above it, sprint when latched), stance speed, then the ADS multiplier.
func speed_limit() -> float:
	var magnitude: float = move_input.length()
	var base: float = jog_speed
	match stance:
		Stance.CROUCH:
			base = crouch_speed * clampf(magnitude, 0.5, 1.0)
		Stance.PRONE:
			base = prone_speed * clampf(magnitude, 0.5, 1.0)
		_:
			if sprint_latched:
				base = sprint_speed
			elif magnitude <= stick_walk_threshold:
				base = walk_speed
	return base * (ads_speed_mult if ads else 1.0)


# Sprint is only valid standing (PRD §9.2) and ADS cancels it (§9.4).
func set_sprint(on: bool) -> void:
	sprint_latched = on and stance == Stance.STAND


func set_ads(on: bool) -> void:
	ads = on
	if on:
		sprint_latched = false


# PRD §9.1: a stand-up is blocked when a ceiling is lower than stand_headroom_required.
func has_headroom(height: float) -> bool:
	if not is_inside_tree():
		return true
	var world: World3D = get_world_3d()
	if world == null:
		return true
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	if space == null:
		return true
	var probe := CapsuleShape3D.new()
	probe.radius = capsule_radius
	probe.height = maxf(height, capsule_radius * 2.0)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (height * 0.5))
	query.collision_mask = 1
	query.exclude = [get_rid()]
	return space.intersect_shape(query, 1).is_empty()


func _transition_seconds(from_stance: int, to_stance: int) -> float:
	if to_stance == Stance.PRONE:
		return float(stance_durations.get("crouch_prone", 0.35))
	if from_stance == Stance.PRONE:
		return float(stance_durations.get("prone_crouch", 0.40))
	if from_stance == Stance.STAND and to_stance == Stance.CROUCH:
		return float(stance_durations.get("stand_crouch", 0.20))
	if from_stance == Stance.CROUCH and to_stance == Stance.STAND:
		return float(stance_durations.get("crouch_stand", 0.25))
	return 0.0
