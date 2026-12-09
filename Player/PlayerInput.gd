extends Node
class_name PlayerInput

# PRD §9.2 / §9.3 — routes the HUD shell's touch output to the player and the camera rig.
# The shell already resolves multi-touch, tap-vs-hold and the joystick zones, so this node only
# maps names to actions and mirrors the stance back to the joystick (sprint latch off when crouched).

const GameConfigScript = preload("res://Core/GameConfig.gd")

var player = null
var rig = null
var shell = null

var sprint_latched: bool = false
var ads: bool = false
var firing: bool = false


func setup(player_node, camera_rig, hud_shell) -> void:
	player = player_node
	rig = camera_rig
	shell = hud_shell
	if shell != null:
		shell.move_input.connect(_on_move)
		shell.look_delta.connect(_on_look)
		shell.button_tapped.connect(_on_tap)
		shell.button_held.connect(_on_held)
		shell.button_released.connect(_on_released)
		shell.sprint_changed.connect(_on_sprint_changed)
	if player != null and player.has_signal("stance_changed"):
		player.stance_changed.connect(_on_stance_changed)
	_sync_crouch()
	_sync_camera_yaw()
	set_process(true)


# The camera yaw can change without a joystick move (a look drag while standing still),
# so it is re-read every frame to keep the wish direction camera-relative.
func _process(_delta: float) -> void:
	_sync_camera_yaw()


func _on_move(value: Vector2) -> void:
	if player == null:
		return
	# The joystick is screen space (y down); the controller wants y forward.
	player.move_input = Vector2(value.x, -value.y)
	_sync_camera_yaw()


# The joystick is screen space, so the controller needs the camera yaw to turn the wish
# direction into world space (PRD §9.2: forward must mean away from the camera).
func _sync_camera_yaw() -> void:
	if player == null or rig == null:
		return
	if rig.has_method("get_yaw"):
		player.camera_yaw = float(rig.get_yaw())


func _on_look(relative_px: Vector2) -> void:
	if rig != null and rig.has_method("look"):
		rig.look(relative_px)
	_sync_camera_yaw()


func _on_tap(button_name: String) -> void:
	if player == null:
		return
	match button_name:
		"JUMP":
			player.request_jump()
		"CROUCH":
			player.toggle_crouch()
		"PRONE":
			player.toggle_prone()
		"SPRINT":
			_set_sprint(not sprint_latched)
		"ADS":
			_set_ads(not ads)
		"SHOULDER":
			if rig != null and rig.has_method("swap_shoulder"):
				rig.swap_shoulder()


func _on_held(button_name: String) -> void:
	if button_name == "FIRE" or button_name == "FIRE_LEFT":
		firing = true


func _on_released(button_name: String) -> void:
	if button_name == "FIRE" or button_name == "FIRE_LEFT":
		firing = false


func _on_sprint_changed(on: bool) -> void:
	_set_sprint(on)


func _on_stance_changed(_new_stance: int, _previous_stance: int) -> void:
	_sync_crouch()


func _sync_crouch() -> void:
	if shell == null or player == null:
		return
	if shell.joystick != null and shell.joystick.has_method("set_crouched"):
		shell.joystick.set_crouched(str(player.stance_name()) == "crouch")
	if str(player.stance_name()) == "crouch":
		_set_sprint(false)


# Auto-sprint is latched by the joystick beyond 0.92 of the ring and unlatched when it is released
# (PRD §9.2). It is never allowed while crouched or prone.
func _set_sprint(on: bool) -> void:
	if player == null:
		return
	sprint_latched = on and str(player.stance_name()) == "stand"
	if sprint_latched:
		_set_ads(false)
	player.set_sprint(sprint_latched)
	if rig != null and rig.has_method("set_sprint"):
		rig.set_sprint(sprint_latched)


func _set_ads(on: bool) -> void:
	ads = on
	if player != null:
		player.set_ads(on)
	if rig != null and rig.has_method("set_ads"):
		rig.set_ads(on)
	if on:
		# PRD §9.4: ADS cancels the sprint.
		_set_sprint(false)
