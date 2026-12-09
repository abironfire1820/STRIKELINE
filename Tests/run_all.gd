extends SceneTree

# Validates the v1.1 data contract, required reference images, and GameConfig loader.

const GameConfigScript = preload("res://Core/GameConfig.gd")
const EventsScript = preload("res://Core/Events.gd")
const SettingsScript = preload("res://Core/Settings.gd")
const AudioScript = preload("res://Core/Audio.gd")
const PoolScript = preload("res://Core/Pool.gd")
const SplashScene = preload("res://UI/Splash.tscn")
const SafeAreaScript = preload("res://Core/SafeArea.gd")
const HudLayoutScript = preload("res://Core/HudLayout.gd")
const MainMenuScene = preload("res://UI/MainMenu.tscn")
const SplashScript = preload("res://UI/Splash.gd")
const UiThemeScript = preload("res://UI/UiTheme.gd")
const HudButtonScript = preload("res://UI/HudButton.gd")
const JoystickScript = preload("res://UI/Joystick.gd")
const HudShellScene = preload("res://UI/HudShell.tscn")
const PlayerControllerScript = preload("res://Player/PlayerController.gd")
const CameraRigScript = preload("res://Player/CameraRig.gd")
const PlayerInputScript = preload("res://Player/PlayerInput.gd")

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
const REFERENCE_FILES: Array[String] = [
	"front_team_a.png",
	"back_team_a.png",
	"front_team_b.png",
	"back_team_b.png",
]

var failures: int = 0


func _init() -> void:
	print("=== STRIKELINE TEST RUNNER ===")
	_test_data_files()
	_test_teams()
	_test_operative()
	_test_hud_palette()
	_test_reference_images()
	_test_no_legacy_team_tokens()
	_test_game_config()
	_test_events()
	await _test_settings()
	_test_audio()
	_test_pool()
	_test_safe_area()
	_test_fonts()
	_test_ui_theme()
	_test_hud_layout()
	_test_hud_editor_model()
	_test_hud_button()
	_test_joystick()
	await _test_hud_shell()
	await _test_multi_touch()
	await _test_hud_editor()
	await _test_splash_scene()
	_test_main_scene()
	_test_main_menu()
	await _test_player_controller()
	await _test_camera_rig()
	await _test_player_input()
	await _test_graybox()
	await _test_camera_projection()

	if failures > 0:
		push_error("TESTS FAILED: %d check(s) failed" % failures)
		quit(1)
		return

	print("=== ALL TESTS PASSED ===")
	quit(0)


func _test_data_files() -> void:
	for file_name: String in DATA_FILES:
		var path: String = "res://Data/%s.json" % file_name
		if not FileAccess.file_exists(path):
			_expect(false, "missing %s" % path)
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		_expect(parsed != null, "%s is not valid JSON" % path)


func _test_teams() -> void:
	var match_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://Data/match.json"))
	if not _expect(match_data is Dictionary, "match.json root must be an object"):
		return

	var teams: Variant = match_data.get("teams", null)
	if not _expect(teams is Array, "match.teams must be an array"):
		return

	var team_a_index: int = teams.find_custom(
		func(team: Variant) -> bool:
			return team is Dictionary and team.get("id", "") == "team_a"
	)
	var team_b_index: int = teams.find_custom(
		func(team: Variant) -> bool:
			return team is Dictionary and team.get("id", "") == "team_b"
	)
	if not _expect(team_a_index >= 0, "teams array must contain team_a"):
		return
	if not _expect(team_b_index >= 0, "teams array must contain team_b"):
		return

	var team_a: Dictionary = teams[team_a_index]
	var team_b: Dictionary = teams[team_b_index]
	_expect(team_a.get("name", "") == "CYAN", "team_a must be named CYAN")
	_expect(team_a.get("color", "") == "#2FD0FF", "team_a must use #2FD0FF")
	_expect(team_b.get("name", "") == "AMBER", "team_b must be named AMBER")
	_expect(team_b.get("color", "") == "#FFB020", "team_b must use #FFB020")
	_expect(int(match_data.get("team_size", 0)) == 4, "team_size must be 4")


func _test_operative() -> void:
	var operative_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://Data/operatives.json"))
	if not _expect(operative_data is Dictionary, "operatives.json root must be an object"):
		return

	var operatives: Variant = operative_data.get("operatives", null)
	if not _expect(operatives is Array and operatives.size() == 1, "v1.1 requires exactly one operative"):
		return
	var operative: Variant = operatives[0]
	if not _expect(operative is Dictionary, "operative entry must be an object"):
		return
	_expect(operative.get("id", "") == "OP01", "operative id must be OP01")
	_expect(operative.get("name", "") == "Shade", "operative name must be Shade")
	_expect(
		operative.has("glow_energy_by_state")
			and operative.has("glow_hue_min")
			and operative.has("glow_hue_max"),
		"operative is missing glow parameters"
	)


func _test_hud_palette() -> void:
	var hud_data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://Data/hud_default.json"))
	if not _expect(hud_data is Dictionary, "hud_default.json root must be an object"):
		return
	var colors: Variant = hud_data.get("colors", null)
	if not _expect(colors is Dictionary, "HUD colors must be an object"):
		return
	_expect(colors.has("team_a") and colors.has("team_b"), "HUD palette needs team_a and team_b")
	_expect(colors.get("team_a", "") == "#2FD0FF", "HUD team_a color must be #2FD0FF")
	_expect(colors.get("team_b", "") == "#FFB020", "HUD team_b color must be #FFB020")
	_expect(not colors.has("blue") and not colors.has("red"), "HUD palette must not use blue/red team tokens")


func _test_reference_images() -> void:
	for file_name: String in REFERENCE_FILES:
		var path: String = "res://Characters/reference/%s" % file_name
		_expect(FileAccess.file_exists(path), "missing reference image %s" % path)


func _test_no_legacy_team_tokens() -> void:
	for file_name: String in DATA_FILES:
		var path: String = "res://Data/%s.json" % file_name
		if not FileAccess.file_exists(path):
			continue
		var contents: String = FileAccess.get_file_as_string(path)
		_expect(
			not contents.contains("\"blue\"") and not contents.contains("\"red\""),
			"%s contains a legacy blue/red team token" % path
		)


func _test_game_config() -> void:
	GameConfigScript.clear_cache()
	_expect(GameConfigScript.load_all(), "GameConfig.load_all() should load all approved data files")
	var game_data: Dictionary = GameConfigScript.get_data("game")
	_expect(game_data.get("title", "") == "STRIKELINE", "GameConfig should return game.json data")
	var match_data: Dictionary = GameConfigScript.get_data("match")
	_expect(match_data.get("team_size", 0) == 4, "GameConfig should return match.json data")
	game_data["cache_probe"] = true
	_expect(
		GameConfigScript.get_data("game").get("cache_probe", false),
		"GameConfig should return the cached dictionary"
	)
	GameConfigScript.clear_cache()


func _test_events() -> void:
	var autoload_setting: Variant = ProjectSettings.get_setting("autoload/Events", "")
	_expect(
		str(autoload_setting).ends_with("res://Core/Events.gd"),
		"Events autoload must point to Core/Events.gd"
	)

	var events: Node = EventsScript.new()
	root.add_child(events)
	var received: Array[Dictionary] = []
	events.connect(
		"event_published",
		func(event_name: StringName, payload: Dictionary) -> void:
			received.append({"event_name": event_name, "payload": payload})
	)
	var payload: Dictionary = {"source": "test", "count": 2}
	events.call("publish", &"test_event", payload)
	_expect(received.size() == 1, "Events.publish should emit exactly once")
	if received.size() == 1:
		_expect(received[0]["event_name"] == &"test_event", "Events should preserve the event name")
		_expect(received[0]["payload"] == payload, "Events should preserve the payload")
	events.queue_free()
	await process_frame


func _test_settings() -> void:
	var config_path: String = ProjectSettings.globalize_path("user://settings_test.cfg")
	# Ensure a clean config file for this test
	DirAccess.remove_absolute(config_path)
	var settings: RefCounted = SettingsScript.new(config_path)
	var defaults: Dictionary = {"look_sensitivity": 1.0, "invert_y": false}
	var changed: Array[Dictionary] = []
	settings.connect(
		"settings_changed",
		func(values: Dictionary) -> void:
			changed.append(values)
	)

	var loaded_defaults: Dictionary = settings.call("load_settings", defaults)
	_expect(loaded_defaults == defaults, "Settings should return supplied defaults when no saved file exists")
	settings.call("set_value", &"look_sensitivity", 1.4)
	_expect(changed.size() == 2, "Settings should emit on load and live setting changes")
	var save_error: Error = settings.call("save_settings")
	_expect(save_error == OK, "Settings should save values to user://settings.cfg")

	var reloaded: RefCounted = SettingsScript.new(config_path)
	var loaded_values: Dictionary = reloaded.call("load_settings", defaults)
	_expect(loaded_values.get("look_sensitivity", 0.0) == 1.4, "Settings should restore a saved value")
	_expect(loaded_values.get("invert_y", true) == false, "Settings should retain defaults for unset values")
	_expect(settings.call("get_value", &"look_sensitivity", 0.0) == 1.4, "Settings getter should return live values")
	settings = null
	reloaded = null
	var cleanup_error: Error = DirAccess.remove_absolute(
		ProjectSettings.globalize_path(config_path)
	)
	_expect(cleanup_error == OK, "Settings test should remove its temporary user config")
	await process_frame


func _test_audio() -> void:
	var audio_service: RefCounted = AudioScript.new()
	var audio_data: Dictionary = GameConfigScript.get_data("audio")
	_expect(audio_service.call("apply_defaults", audio_data), "Audio service should apply configured bus defaults")

	var buses: Dictionary = audio_data["buses"]
	for bus_name: String in ["Master", "SFX", "UI", "Music", "Ambient"]:
		var bus_index: int = AudioServer.get_bus_index(bus_name)
		var expected_percent: float = float(buses[bus_name]["volume_percent"])
		_expect(bus_index >= 0, "default audio layout should include %s" % bus_name)
		if bus_index >= 0:
			var expected_db: float = linear_to_db(expected_percent / 100.0)
			_expect(
				is_equal_approx(AudioServer.get_bus_volume_db(bus_index), expected_db),
				"Audio service should apply %s volume from audio.json" % bus_name
			)
			_expect(not AudioServer.is_bus_mute(bus_index), "%s should not be muted by its default" % bus_name)

	_expect(audio_service.call("set_volume_percent", &"SFX", 35.0), "Audio service should accept a valid volume")
	var sfx_index: int = AudioServer.get_bus_index("SFX")
	_expect(
		is_equal_approx(AudioServer.get_bus_volume_db(sfx_index), linear_to_db(0.35)),
		"Audio service should apply runtime volume changes"
	)
	_expect(audio_service.call("set_volume_percent", &"SFX", 0.0), "zero volume should be accepted")
	_expect(AudioServer.is_bus_mute(sfx_index), "zero volume should mute the bus to avoid negative infinity")
	_expect(audio_service.call("set_volume_percent", &"SFX", 100.0), "full volume should be accepted")
	_expect(not AudioServer.is_bus_mute(sfx_index), "full volume should unmute the bus")


func _test_pool() -> void:
	var first_item: Dictionary = {"id": 1}
	var second_item: Dictionary = {"id": 2}
	var pool: RefCounted = PoolScript.new([first_item, second_item])
	_expect(pool.call("capacity") == 2, "Pool should retain its initial capacity")
	_expect(pool.call("available_count") == 2, "Pool should expose its initially available items")

	var acquired_first: Variant = pool.call("acquire")
	var acquired_second: Variant = pool.call("acquire")
	_expect(acquired_first != null and acquired_second != null, "Pool should acquire available items")
	_expect(acquired_first != acquired_second, "Pool should not issue one item twice while checked out")
	_expect(pool.call("acquire") == null, "Pool should return null when exhausted")
	_expect(pool.call("checked_out_count") == 2, "Pool should track checked-out items")
	_expect(pool.call("release", acquired_first), "Pool should release an item it issued")
	_expect(not pool.call("release", acquired_first), "Pool should reject a duplicate release")
	_expect(pool.call("acquire") == acquired_first, "Pool should reuse a released item")
	_expect(not pool.call("release", []), "Pool should reject an item it did not issue")


func _test_safe_area() -> void:
	SafeAreaScript.reset_cache()
	var safe: Rect2 = SafeAreaScript.get_safe_area()
	_expect(safe is Rect2, "SafeArea.get_safe_area should return a Rect2")
	_expect(safe.position.x >= 0 and safe.position.y >= 0, "SafeArea insets should be non-negative")
	_expect(safe.size.x >= 0 and safe.size.y >= 0, "SafeArea insets should be non-negative")

	# 2400x1080 phone, 36 px status bar and 30 px navigation bar.
	var scaled: Rect2 = SafeAreaScript.insets_for(Vector2(2400, 1080), Rect2(0, 36, 2400, 1014))
	_expect(is_equal_approx(scaled.position.y, 24.0), "top inset should scale 36 px to 24 base px")
	_expect(is_equal_approx(scaled.size.y, 20.0), "bottom inset should scale 30 px to 20 base px")
	_expect(is_equal_approx(scaled.position.x, 0.0), "no horizontal inset was given")
	_expect(is_equal_approx(scaled.size.x, 0.0), "no right inset was given")
	_expect(SafeAreaScript.insets_for(Vector2.ZERO, Rect2()).size == Vector2.ZERO,
		"no screen means no insets")

	var base: Rect2 = Rect2(100, 200, 800, 400)
	var adjusted: Rect2 = SafeAreaScript.apply_to_rect(base)
	_expect(adjusted is Rect2, "apply_to_rect should return a Rect2")
	_expect(adjusted.position.x >= base.position.x, "adjusted rect should account for left inset")
	_expect(adjusted.position.y >= base.position.y, "adjusted rect should account for top inset")
	_expect(adjusted.size.x <= base.size.x, "adjusted rect width should not exceed base")
	_expect(adjusted.size.y <= base.size.y, "adjusted rect height should not exceed base")

	SafeAreaScript.set_viewport(Vector2(1600, 720))
	var safe_rect: Rect2 = SafeAreaScript.get_safe_rect()
	_expect(is_equal_approx(safe_rect.size.x, 1600.0 - safe.position.x - safe.size.x),
		"safe rect width should subtract both horizontal insets")
	SafeAreaScript.reset_viewport()


func _test_hud_editor() -> void:
	var layout_path: String = "user://hud_layout.json"
	var absolute_path: String = ProjectSettings.globalize_path(layout_path)
	if FileAccess.file_exists(layout_path):
		DirAccess.remove_absolute(absolute_path)

	var shell: Control = HudShellScene.instantiate()
	get_root().add_child(shell)
	await process_frame
	shell.open_editor()
	await process_frame
	var editor: Control = shell.get_node_or_null("HudEditor")
	_expect(editor != null, "HudShell.open_editor should add the editor overlay")
	_expect(shell.editing, "the shell should stop routing touches while the editor is open")
	_expect(editor.toolbar.visible and editor.dim.visible, "the editor should show its toolbar over a dimmed HUD")

	# User request: the compact PUBG-style panel must fit the marked top-centre area.
	_expect(editor.toolbar.size.is_equal_approx(Vector2(570, 190)),
		"the editor panel should be 570 x 190, got %s" % editor.toolbar.size)
	var viewport_width: float = root.get_visible_rect().size.x
	_expect(absf(editor.toolbar.position.x + editor.toolbar.size.x * 0.5 - viewport_width * 0.5) < 1.5,
		"the editor panel should stay horizontally centred, got x %.1f" % editor.toolbar.position.x)
	_expect(editor.toolbar.position.y >= 0.0 and editor.toolbar.position.y + editor.toolbar.size.y < 240.0,
		"the editor panel should sit inside the top band, got y %.1f" % editor.toolbar.position.y)
	var rows: Node = editor.toolbar.get_child(0)
	_expect(rows != null and rows.get_child_count() == 4, "the panel should hold the four rows")
	for row: Node in rows.get_children():
		var row_control: Control = row as Control
		_expect(row_control.position.x + row_control.size.x <= editor.toolbar.size.x - 12.0,
			"every panel row must stay inside the panel width, got right %.1f" % (row_control.position.x + row_control.size.x))
	_expect(rows.get_child(3).get_child_count() == 5, "the action row should hold five buttons")

	# Slots A/B/C removed from the UI by user request (DEC-031); the editor always edits slot A.
	_expect(HudLayoutScript.active_slot(shell.layout) == "A", "the editor should always edit slot A")

	_expect(editor.select("FIRE"), "FIRE should be selectable")
	_expect(not editor.select("SCORE_PANEL"), "non-editable parts cannot be selected")

	# GUI path used on the phone: press on FIRE, then drag.
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = shell.buttons["FIRE"].global_position + shell.buttons["FIRE"].size * 0.5
	editor._gui_input(press)
	_expect(editor.selected_name == "FIRE", "a GUI press on FIRE should select it")
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(703, 407)
	editor._gui_input(motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = Vector2(703, 407)
	editor._gui_input(release)
	_expect(not editor.dragging, "releasing the GUI pointer should stop dragging")

	var fire: Control = shell.buttons["FIRE"]
	var fire_center: Vector2 = fire.global_position + fire.size * 0.5
	# Delta from (1150,520) to (703,407) puts the centre at (703,407); 8 px snap gives (704,408).
	_expect(fire_center.distance_to(Vector2(704, 408)) < 0.5,
		"dragging FIRE should snap to the 8 px grid, got %s" % fire_center)
	editor.move_selected(Vector2(1152, 520))
	fire_center = fire.global_position + fire.size * 0.5
	_expect(fire_center.distance_to(Vector2(1152, 520)) < 0.5,
		"moving FIRE back should land on the snapped centre, got %s" % fire_center)

	# Touch path (what Android actually sends): press, ScreenDrag, release through `_input`.
	var touch_press := InputEventScreenTouch.new()
	touch_press.index = 0
	touch_press.pressed = true
	touch_press.position = Vector2(1150, 520)
	editor._input(touch_press)
	_expect(editor.dragging, "a touch press on FIRE should start dragging")
	var touch_drag := InputEventScreenDrag.new()
	touch_drag.index = 0
	touch_drag.position = Vector2(900, 450)
	editor._input(touch_drag)
	fire_center = fire.global_position + fire.size * 0.5
	_expect(fire_center.distance_to(Vector2(904, 448)) < 0.5,
		"an Android ScreenDrag should move FIRE, got %s" % fire_center)
	var touch_release := InputEventScreenTouch.new()
	touch_release.index = 0
	touch_release.pressed = false
	touch_release.position = Vector2(900, 450)
	editor._input(touch_release)
	_expect(not editor.dragging, "lifting the finger should stop the drag")
	editor.move_selected(Vector2(1152, 520))

	editor.set_size_percent(150)
	_expect(is_equal_approx(fire.draw_diameter, 180.0), "150% size should draw FIRE at 180 px")
	editor.set_opacity_percent(40)
	_expect(is_equal_approx(fire.idle_alpha, 0.4), "40% opacity should reach the button")

	editor.move_selected(Vector2(1030, 420))
	_expect(not editor.overlap_pairs.is_empty(), "moving FIRE onto ADS should raise the overlap warning")
	_expect(editor.save(false) == false, "saving with overlaps should wait for the confirm dialog")
	_expect(FileAccess.file_exists(layout_path) == false, "the blocked save must not write the file yet")

	editor.undo()
	fire_center = fire.global_position + fire.size * 0.5
	_expect(fire_center.distance_to(Vector2(1152, 520)) < 0.5, "Undo should return FIRE to the previous spot")

	editor.reset_layout()
	fire_center = fire.global_position + fire.size * 0.5
	_expect(fire_center.distance_to(Vector2(1150, 520)) < 0.5, "Reset should restore the PRD default")

	# 20:9 phone: the pointer must stay on the grabbed point, not 320 px to the left of it.
	HudLayoutScript.set_viewport(Vector2(1600, 720))
	shell.apply_layout()
	fire_center = fire.global_position + fire.size * 0.5
	_expect(fire_center.distance_to(Vector2(1470, 520)) < 0.5,
		"FIRE should render at the real right edge before dragging, got %s" % fire_center)
	var edge_press := InputEventMouseButton.new()
	edge_press.button_index = MOUSE_BUTTON_LEFT
	edge_press.pressed = true
	edge_press.position = fire_center
	editor._gui_input(edge_press)
	var edge_motion := InputEventMouseMotion.new()
	edge_motion.position = Vector2(1320, 496)
	editor._gui_input(edge_motion)
	fire_center = fire.global_position + fire.size * 0.5
	_expect(fire_center.distance_to(Vector2(1320, 496)) < 0.5,
		"dragging on a 20:9 phone should keep FIRE under the finger, got %s" % fire_center)
	var edge_release := InputEventMouseButton.new()
	edge_release.button_index = MOUSE_BUTTON_LEFT
	edge_release.position = Vector2(1320, 496)
	editor._gui_input(edge_release)
	HudLayoutScript.reset_viewport()
	editor.reset_layout()
	fire_center = fire.global_position + fire.size * 0.5
	_expect(fire_center.distance_to(Vector2(1150, 520)) < 0.5,
		"FIRE should return to the base centre after the viewport test")

	# Slots A/B/C removed by user request (2026-12-08) - slot tests skipped
	# editor.select("FIRE")
	# editor.move_selected(Vector2(800, 500))
	# _expect(is_equal_approx(HudLayoutScript.element("FIRE", shell.layout, "B")["x"], 800.0),
	# _expect(is_equal_approx(HudLayoutScript.element("FIRE", shell.layout, "A")["x"], 1150.0),

	editor.start_test()
	_expect(shell.editing == false and editor.test_mode, "Test mode should let the controls be pressed")
	_expect(editor.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"Test mode must let touches reach the HUD controls")
	editor.end_test()
	_expect(shell.editing == true, "leaving Test mode should restore editing")
	_expect(editor.mouse_filter == Control.MOUSE_FILTER_STOP,
		"editing must capture touches so they do not reach the HUD")

	_expect(editor.save(true), "forcing Save should succeed even with the overlap warning")
	_expect(FileAccess.file_exists(layout_path), "Save should write user://hud_layout.json")
	await process_frame
	_expect(not shell.editing, "saving should close the editor")
	_expect(shell.get_node_or_null("HudEditor") == null, "the editor overlay should be freed after Save")

	shell.open_editor()
	await process_frame
	editor = shell.get_node_or_null("HudEditor")
	editor.select("FIRE")
	editor.move_selected(Vector2(600, 500))
	editor.cancel_edit()
	await process_frame
	fire_center = shell.buttons["FIRE"].global_position + shell.buttons["FIRE"].size * 0.5
	_expect(fire_center.distance_to(Vector2(1150, 520)) < 0.5,
		"Cancel should reload the last saved layout")

	shell.open_editor()
	await process_frame
	_expect(shell.handle_back() == "editor", "Android back should close the editor first (§17.1)")
	await process_frame
	_expect(not shell.editing and shell.get_node_or_null("HudEditor") == null,
		"back from the editor should return to the HUD shell")
	_expect(shell.has_method("handle_back"), "HUD shell should expose the back step")

	shell.queue_free()
	if FileAccess.file_exists(layout_path):
		DirAccess.remove_absolute(absolute_path)
	await process_frame


func _test_splash_scene() -> void:
	var splash: Control = SplashScene.instantiate()
	_expect(splash != null, "Splash scene should instantiate")
	if splash == null:
		return
	var title: Label = splash.get_node_or_null("Content/Title")
	var underline: ColorRect = splash.get_node_or_null("Content/Underline")
	var version: Label = splash.get_node_or_null("Version")
	_expect(title != null and title.text == "STRIKELINE", "Splash should show the game title")
	_expect(underline != null and is_equal_approx(underline.custom_minimum_size.y, 6.0), "Splash underline should be 6 px")
	_expect(version != null, "Splash should include a version label")
	root.add_child(splash)
	await process_frame
	_expect(title.get_theme_font_size("font_size") == 72, "Title should be 72 px")
	_expect(_color_equals(title.get_theme_color("font_color"), Color("#F4F6F8")), "Title color should be text token")
	_expect(_color_equals(underline.color, Color("#FF8A1F")), "Underline color should be accent token")
	_expect(_color_equals(version.get_theme_color("font_color"), Color("#9AA4B2")), "Version color should be muted token")
	_expect(version.text.begins_with("v"), "Version label should show version prefix")

	var initial_width: float = underline.custom_minimum_size.x
	await process_frame
	await process_frame
	var animating_width: float = underline.custom_minimum_size.x
	_expect(animating_width >= initial_width, "Underline animation should increase width")
	splash.queue_free()
	await process_frame


func _test_fonts() -> void:
	var hud_data: Dictionary = GameConfigScript.get_data("hud_default")
	var text_cfg: Dictionary = hud_data.get("text", {})
	for key: String in ["title_font", "label_font"]:
		var path: String = text_cfg.get(key, "")
		_expect(path != "", "hud_default.text.%s should name a font file" % key)
		var font := FontFile.new()
		var load_error: Error = font.load_dynamic_font(path)
		_expect(load_error == OK, "%s should load as a TTF (error %d)" % [path, load_error])
		_expect(font.get_font_name().begins_with("Rajdhani"), "%s should be Rajdhani, got %s" % [path, font.get_font_name()])

	var ofl_path: String = "res://UI/Fonts/OFL.txt"
	_expect(FileAccess.file_exists(ofl_path), "UI/Fonts/OFL.txt must ship with the fonts (DEC-009)")
	if FileAccess.file_exists(ofl_path):
		var ofl: String = FileAccess.get_file_as_string(ofl_path)
		_expect(ofl.contains("SIL Open Font License"), "OFL.txt should carry the SIL Open Font License text")


func _test_ui_theme() -> void:
	var hud_data: Dictionary = GameConfigScript.get_data("hud_default")
	var colors: Dictionary = hud_data.get("colors", {})

	var theme: Theme = UiThemeScript.build()
	_expect(theme != null, "UiTheme.build should return a Theme")
	_expect(theme.default_font_size == int(hud_data.get("text", {}).get("min_size_px", 14)),
		"theme default font size should be the data minimum size")
	_expect(theme.default_font != null and theme.default_font.get_font_name().begins_with("Rajdhani"),
		"theme default font should be Rajdhani SemiBold")
	_expect(theme.get_constant("outline_size", "Label") == int(hud_data.get("text", {}).get("outline_px", 2)),
		"labels should use the data outline width")
	_expect(_color_equals(theme.get_color("font_color", "Label"), Color(str(colors.get("text", "#F4F6F8")))),
		"label font colour should be the `text` token")

	var primary: StyleBoxFlat = UiThemeScript.button_style("primary")
	_expect(_color_equals(primary.bg_color, Color(str(colors.get("fire", "#E8742A")))),
		"primary button fill should be the `fire` token")
	_expect(primary.corner_radius_top_left == 10, "buttons should have a 10 px radius (§17.2)")

	var secondary: StyleBoxFlat = UiThemeScript.button_style("secondary")
	_expect(_color_equals(secondary.border_color, Color(str(colors.get("accent", "#FF8A1F")))),
		"secondary button border should be `accent`")
	_expect(secondary.border_width_left == 2, "secondary button border should be 2 px")

	var pressed: StyleBoxFlat = UiThemeScript.button_style("primary_pressed")
	_expect(pressed.bg_color.v < primary.bg_color.v, "pressed primary button should be 12% darker")

	var disabled: StyleBoxFlat = UiThemeScript.button_style("disabled")
	_expect(is_equal_approx(disabled.bg_color.a, 0.4), "disabled button alpha should be 40%")

	var label := Label.new()
	UiThemeScript.apply_text_style(label, 12)
	_expect(label.get_theme_font_size("font_size") >= 14, "text size should never go below 14 px")
	label.free()


func _test_hud_layout() -> void:
	var layout: Dictionary = HudLayoutScript.default_layout()
	_expect(layout["version"] == 1, "HUD layout version should be 1")
	# Slots removed by user request (2026-12-08)
	# _expect(layout["slots"]["A"].size() == 26, "slot A should hold all 26 §16.2 elements")

	var fire: Dictionary = HudLayoutScript.element("FIRE", layout)
	_expect(is_equal_approx(fire["x"], 1150) and is_equal_approx(fire["y"], 520),
		"FIRE should default to (1150, 520)")
	_expect(HudLayoutScript.size("FIRE", fire) == Vector2(120, 120), "FIRE should be 120 px across")
	_expect(HudLayoutScript.size("FIRE_LEFT", HudLayoutScript.element("FIRE_LEFT", layout)) == Vector2(71.4, 71.4),
		"FIRE-LEFT should draw its 84 px circle at 85%")

	var scaled: Dictionary = {"x": 1150, "y": 520, "scale": 1.5, "alpha": 1.0}
	_expect(HudLayoutScript.size("FIRE", scaled) == Vector2(180, 180), "150% should scale FIRE to 180 px")
	scaled["scale"] = 2.0
	_expect(HudLayoutScript.clamp_scale(2.0) == 1.5, "scale should clamp to the data maximum")
	_expect(HudLayoutScript.clamp_alpha(0.05) == 0.2, "alpha should clamp to the data minimum")

	var insets: Rect2 = Rect2(0, 24, 0, 20)
	var fire_center: Vector2 = HudLayoutScript.center("FIRE", fire, insets)
	_expect(fire_center == Vector2(1150, 500), "right-bottom FIRE should rise by the bottom inset")
	var minimap: Dictionary = HudLayoutScript.element("MINIMAP", layout)
	_expect(HudLayoutScript.center("MINIMAP", minimap, insets) == Vector2(118, 142),
		"left-top MINIMAP should drop by the top inset")
	var crosshair: Dictionary = HudLayoutScript.element("CROSSHAIR", layout)
	_expect(HudLayoutScript.center("CROSSHAIR", crosshair, insets) == Vector2(640, 360),
		"centre elements do not move with insets")

	var fire_rect: Rect2 = HudLayoutScript.rect("FIRE", fire, insets)
	_expect(fire_rect.position == Vector2(1090, 440) and fire_rect.size == Vector2(120, 120),
		"FIRE rect should be the circle's bounding box")
	var pushed: Rect2 = HudLayoutScript.clamp_rect_to_safe(Rect2(-40, 700, 120, 120), insets)
	_expect(pushed.position.x >= insets.position.x, "editor clamp should keep elements inside the left inset")
	_expect(pushed.position.y + pushed.size.y <= 720.0 - insets.size.y,
		"editor clamp should keep elements above the bottom inset")

	var temp_path: String = "user://hud_layout_test.json"
	var loaded_missing: Dictionary = HudLayoutScript.load_layout(temp_path)
	_expect(loaded_missing["reset"] == false, "a missing layout file should silently use defaults")
	# Slots removed by user request (2026-12-08) - slot B tests skipped
	# var saved: Dictionary = HudLayoutScript.default_layout()
	# saved["slots"]["B"]["FIRE"] = {"x": 600, "y": 300, "scale": 1.3, "alpha": 0.5}
	# _expect(HudLayoutScript.save_layout(saved, temp_path) == OK, "layout should save")
	# var reloaded: Dictionary = HudLayoutScript.load_layout(temp_path)
	# _expect(reloaded["reset"] == false, "a version-1 layout should load without a reset")
	# _expect(is_equal_approx(HudLayoutScript.element("FIRE", reloaded["layout"], "B")["x"], 600),
	# 	"slot B FIRE should survive a save/load round trip")

	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	file.store_string('{"version":99,"active":"A","slots":{}}')
	file.close()
	var unknown: Dictionary = HudLayoutScript.load_layout(temp_path)
	_expect(unknown["reset"] == true, "an unknown layout version should ask for a reset (toast)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))

	# A 20:9 phone gives a 1600x720 viewport with `expand`; edge-anchored controls must follow the edge.
	HudLayoutScript.set_viewport(Vector2(1600, 720))
	_expect(HudLayoutScript.center("FIRE", fire, Rect2()) == Vector2(1470, 520),
		"right-anchored FIRE should move to the real right edge on a 1600-wide viewport")
	_expect(HudLayoutScript.center("MINIMAP", minimap, Rect2()) == Vector2(118, 118),
		"left-anchored MINIMAP should not move")
	_expect(HudLayoutScript.center("CROSSHAIR", crosshair, Rect2()) == Vector2(800, 360),
		"the crosshair should stay centred in the real viewport")
	_expect(HudLayoutScript.center("SCORE_PANEL", HudLayoutScript.element("SCORE_PANEL", layout), Rect2()) == Vector2(800, 34),
		"top-centre score panel should follow the real centre")
	HudLayoutScript.reset_viewport()


func _test_hud_editor_model() -> void:
	var insets: Rect2 = Rect2(0, 24, 0, 20)
	var state = HudLayoutScript.EditState.new(HudLayoutScript.default_layout(), insets)

	var snapped: Dictionary = state.move("FIRE", Vector2(1153, 521), true)
	_expect(is_equal_approx(snapped["x"], 1152) and is_equal_approx(snapped["y"], 540),
		"editor should snap to the 8 px grid (1152, 540), got %s" % snapped)
	var unsnapped: Dictionary = state.move("FIRE", Vector2(1153, 521), false)
	_expect(is_equal_approx(unsnapped["x"], 1153), "turning snap off should keep the exact centre")

	var clamped: Dictionary = state.move("FIRE", Vector2(5000, 5000), false)
	_expect(is_equal_approx(clamped["x"], 1220), "FIRE should stop at the right safe edge (1600−60)")
	_expect(is_equal_approx(clamped["y"], 660), "FIRE should stop above the bottom safe inset (700−60) with anchor offset")

	var scaled: Dictionary = state.set_scale("FIRE", 2.0)
	_expect(is_equal_approx(scaled["scale"], 1.5), "editor size slider should clamp to 150%")
	state.set_alpha("FIRE", 0.05)
	_expect(is_equal_approx(HudLayoutScript.element("FIRE", state.layout)["alpha"], 0.2),
		"editor opacity slider should clamp to 20%")

	var non_editable: Dictionary = state.move("SCORE_PANEL", Vector2(400, 400), false)
	_expect(is_equal_approx(non_editable["x"], 640), "non-editable HUD parts must not move")

	var default_overlaps: Array = HudLayoutScript.overlaps(HudLayoutScript.default_layout(), insets)
	_expect(default_overlaps.is_empty(), "the PRD default layout must have no overlapping controls, got %s" % [default_overlaps])

	state.reset()
	state.move("FIRE", Vector2(1030, 420), false)
	var overlaps: Array = state.overlaps()
	var found: bool = false
	for pair: Array in overlaps:
		if pair.has("FIRE") and pair.has("ADS"):
			found = true
	_expect(found, "dragging FIRE onto ADS should raise the overlap warning")

	_expect(state.undo(), "undo should be available after a move")
	_expect(is_equal_approx(HudLayoutScript.element("FIRE", state.layout)["x"], 1150),
		"undo should restore FIRE to 1150")

	var before_count: int = state.undo_stack.size()
	for index: int in range(25):
		state.move("FIRE", Vector2(600 + index, 500), false)
	_expect(state.undo_stack.size() == 20, "undo history should cap at 20 steps, got %d" % state.undo_stack.size())
	for index: int in range(20):
		state.undo()
	_expect(not state.has_undo(), "20 undos should empty a capped history")
	_expect(state.undo_stack.size() == 0 and before_count <= 20, "undo stack should stay capped")

	state.reset()
	_expect(is_equal_approx(HudLayoutScript.element("FIRE", state.layout)["x"], 1150),
		"Reset should restore hud_default positions")

	# Slots removed by user request (2026-12-08) - slot B tests skipped
	# HudLayoutScript.set_active_slot(state.layout, "B")
	# state.move("FIRE", Vector2(800, 500), false)
	# _expect(is_equal_approx(HudLayoutScript.element("FIRE", state.layout, "B")["x"], 800),
	# 	"slot B should hold the edited position")
	# _expect(is_equal_approx(HudLayoutScript.element("FIRE", state.layout, "A")["x"], 1150),
	# 	"slot A must stay untouched while editing slot B")


func _test_hud_button() -> void:
	var button: Control = HudButtonScript.new()
	get_root().add_child(button)
	button.setup("SHOULDER", 48.0, Color("#2FD0FF"), "swap_side", 0.55, false)
	button.position = Vector2(100, 100)

	_expect(button.button_name == "SHOULDER", "button should keep its element name")
	_expect(button.touch_diameter >= 44.0, "touch target must be at least 44 px (§16.1)")
	_expect(button.hit_rect().has_point(Vector2(100 + 24, 100 + 24)), "hit rect should cover the circle")
	_expect(not button.hit_rect().has_point(Vector2(100 + 80, 100 + 80)), "hit rect should not cover far away")

	var small: Control = HudButtonScript.new()
	get_root().add_child(small)
	small.setup("SHOULDER", 30.0, Color.WHITE, "dot", 0.55, false)
	_expect(is_equal_approx(small.touch_diameter, 44.0), "a 30 px button should grow to a 44 px touch target")

	var taps: Array = []
	var releases: Array = []
	button.tapped.connect(func(name: String) -> void: taps.append(name))
	button.released.connect(func(name: String) -> void: releases.append(name))

	_expect(button.press(0, 1000), "a free finger should press the button")
	_expect(button.is_pressed, "button should enter the pressed state")
	_expect(not button.press(1, 1010), "a second finger must not take over a pressed button")
	button.release(0, 5.0, 1100)
	_expect(not button.is_pressed, "release should clear the pressed state")
	_expect(taps.size() == 1 and taps[0] == "SHOULDER", "a short press with 5 px movement is a tap")

	button.press(0, 2000)
	button.release(0, 4.0, 2600)
	_expect(taps.size() == 1, "presses longer than 0.3 s are not taps")

	button.press(0, 3000)
	button.release(0, 30.0, 3050)
	_expect(taps.size() == 1, "moving more than 12 px is not a tap")

	button.press(0, 4000)
	button.cancel()
	_expect(releases.size() == 4 and not button.is_pressed, "cancel should release a held button")

	button.enabled = false
	_expect(not button.press(2, 5000), "a disabled button cannot be pressed")
	_expect(not button.contains_point(button.global_position + Vector2(24, 24)),
		"a disabled button should not receive touches")

	button.queue_free()
	small.queue_free()


func _test_joystick() -> void:
	var controls: Dictionary = GameConfigScript.get_data("controls")
	var stick: Control = JoystickScript.new()
	get_root().add_child(stick)
	stick.setup(Vector2(170, 560), 75.0, 34.0, controls)

	_expect(stick.zone.position == Vector2(0, 252) and stick.zone.size == Vector2(512, 468),
		"joystick zone should be x 0–40%, y 35–100% of 1600x720")
	_expect(not stick.begin(0, Vector2(900, 300)), "a touch outside the zone must not start the joystick")
	_expect(stick.begin(0, Vector2(200, 600)), "the first touch inside the zone starts the joystick")
	_expect(stick.center == Vector2(200, 600), "floating joystick appears where the finger landed")
	_expect(not stick.begin(1, Vector2(250, 620)), "a second finger cannot take the joystick")

	var outputs: Array[Vector2] = []
	stick.moved.connect(func(value: Vector2) -> void: outputs.append(value))
	stick.drag(0, Vector2(237.5, 600))
	var expected: float = pow((0.5 - 0.12) / 0.88, 1.15)
	_expect(is_equal_approx(stick.output.x, expected), "half stick should apply the 1.15 response curve")
	_expect(is_equal_approx(stick.output.y, 0.0), "straight drag should have no vertical output")

	stick.drag(0, Vector2(204, 600))
	_expect(stick.output == Vector2.ZERO, "a drag inside the 0.12 dead zone should output zero")

	stick.drag(0, Vector2(400, 600))
	_expect(stick.output.length() <= 1.0001, "output should never exceed 1")
	_expect(is_equal_approx(stick.knob_offset.length(), 75.0), "knob should stop at the ring radius")
	_expect(stick.is_sprint_latched, "pushing past 0.92 should latch auto-sprint")

	stick.set_crouched(true)
	_expect(not stick.is_sprint_latched, "crouching must unlatch sprint")
	stick.set_crouched(false)
	stick.drag(0, Vector2(400, 600))
	_expect(stick.is_sprint_latched, "standing at full push latches sprint again")

	stick.end(0)
	_expect(stick.output == Vector2.ZERO, "releasing the stick zeroes the output")
	_expect(not stick.is_sprint_latched, "releasing the stick unlatches sprint")
	stick.tick(0.04)
	_expect(stick.knob_offset.length() > 0.0, "knob should still be returning after half the 0.08 s")
	stick.tick(0.05)
	_expect(stick.knob_offset == Vector2.ZERO, "knob should be back at centre after 0.08 s")

	stick.set_fixed_mode(true)
	_expect(stick.center == Vector2(170, 560), "fixed joystick locks to the default HUD position")

	# On a 20:9 phone the zone must cover 40% of 1600 px, not of the 1600 base width.
	HudLayoutScript.set_viewport(Vector2(1600, 720))
	stick.set_fixed_mode(false)
	stick.setup(Vector2(170, 560), 75.0, 34.0, controls)
	_expect(is_equal_approx(stick.zone.size.x, 640.0), "joystick zone should be 40% of the real 1600 px width")
	_expect(stick.begin(5, Vector2(600, 600)), "x=600 is inside the 640 px joystick zone on 20:9")
	stick.end(5)
	HudLayoutScript.reset_viewport()
	stick.queue_free()


func _test_hud_shell() -> void:
	var shell: Control = HudShellScene.instantiate()
	get_root().add_child(shell)
	await process_frame

	_expect(shell.buttons.size() == 11, "HUD shell should build 11 buttons, got %d" % shell.buttons.size())
	_expect(not shell.buttons.has("PRONE"), "PRONE must be hidden while prone_enabled is false (game.json)")
	_expect(shell.buttons.has("FIRE") and shell.buttons.has("FIRE_LEFT"), "both fire buttons should exist")
	_expect(shell.joystick != null, "HUD shell should create the joystick")
	_expect(not shell.fps_label.visible, "the match HUD keeps Show FPS off (DEC-032)")

	var fire: Control = shell.buttons["FIRE"]
	var fire_center: Vector2 = fire.global_position + fire.size * 0.5
	_expect(fire_center.distance_to(Vector2(1150, 520)) < 0.5,
		"FIRE should sit at its §16.2 centre, got %s" % fire_center)
	_expect(fire.touch_diameter >= 44.0, "FIRE touch target should meet the 44 px minimum")

	var held: Array = []
	var released: Array = []
	var tapped: Array = []
	shell.button_held.connect(func(name: String) -> void: held.append(name))
	shell.button_released.connect(func(name: String) -> void: released.append(name))
	shell.button_tapped.connect(func(name: String) -> void: tapped.append(name))
	var looks: Array[Vector2] = []
	shell.look_delta.connect(func(value: Vector2) -> void: looks.append(value))
	var moves: Array[Vector2] = []
	shell.move_input.connect(func(value: Vector2) -> void: moves.append(value))

	_expect(shell.handle_press(0, fire_center) == "button", "a touch on FIRE belongs to FIRE")
	_expect(fire.is_pressed, "FIRE should be pressed by finger 0")
	shell.handle_release(0, fire_center)
	_expect(tapped.size() == 1 and tapped[0] == "FIRE", "a short FIRE touch should tap")

	_expect(shell.handle_press(1, Vector2(100, 600)) == "joystick", "a left-zone touch starts the joystick")
	shell.handle_drag(1, Vector2(170, 600))
	_expect(moves.size() >= 1 and moves[moves.size() - 1].y == 0.0 and moves[moves.size() - 1].x > 0.0,
		"joystick drag should emit a move")
	shell.handle_release(1, Vector2(170, 600))

	# A look finger that slides over FIRE must keep looking and never press the button.
	_expect(shell.handle_press(2, Vector2(800, 300)) == "look", "a right-zone touch is a look finger")
	shell.handle_drag(2, fire_center)
	_expect(looks.size() == 1 and looks[0] == fire_center - Vector2(800, 300),
		"look finger should emit the pixel delta")
	_expect(not fire.is_pressed, "sliding a look finger over FIRE must not press it")
	_expect(held.size() == 1, "only the deliberate FIRE touch should emit held")
	_expect(shell.active_fingers() == 1, "only the look finger should remain bound")

	# Three simultaneous fingers: joystick + look + FIRE.
	shell.handle_release(2, Vector2(800, 300))
	_expect(shell.handle_press(0, Vector2(120, 600)) == "joystick", "finger 0 joystick")
	_expect(shell.handle_press(1, Vector2(700, 300)) == "look", "finger 1 look")
	_expect(shell.handle_press(2, fire_center) == "button", "finger 2 FIRE")
	_expect(shell.active_fingers() == 3, "three fingers should stay bound to their own controls")
	_expect(fire.is_pressed, "FIRE stays pressed while the other two fingers move")
	shell.handle_release(0, Vector2(120, 600))
	shell.handle_release(1, Vector2(700, 300))
	shell.handle_release(2, fire_center)
	_expect(shell.active_fingers() == 0 and not fire.is_pressed, "all fingers should release cleanly")

	HudLayoutScript.set_viewport(Vector2(1600, 720))
	_expect(not shell._in_look_zone(Vector2(550, 300)),
		"x=550 is 34% of 1600 and still belongs to the left thumb zone")
	_expect(shell._in_look_zone(Vector2(700, 300)), "x=700 is past 40% of 1600 and is a look touch")
	HudLayoutScript.reset_viewport()

	shell.queue_free()
	await process_frame


func _test_multi_touch() -> void:
	var shell: Control = HudShellScene.instantiate()
	get_root().add_child(shell)
	await process_frame

	var looks: Array[Vector2] = []
	var moves: Array[Vector2] = []
	shell.look_delta.connect(func(value: Vector2) -> void: looks.append(value))
	shell.move_input.connect(func(value: Vector2) -> void: moves.append(value))

	# Buttons win even when they sit inside the look zone (SETTINGS) or the joystick zone (FIRE-LEFT).
	_expect(shell.handle_press(0, Vector2(1232, 40)) == "button", "SETTINGS inside the look zone is still a button")
	_expect(shell.handle_press(1, Vector2(130, 400)) == "button", "FIRE-LEFT inside the joystick zone is still a button")
	shell.handle_release(0, Vector2(1232, 40))
	shell.handle_release(1, Vector2(130, 400))

	# Two fingers on two buttons are independent.
	var fire: Control = shell.buttons["FIRE"]
	var ads: Control = shell.buttons["ADS"]
	var fire_center: Vector2 = fire.global_position + fire.size * 0.5
	var ads_center: Vector2 = ads.global_position + ads.size * 0.5
	_expect(shell.handle_press(0, fire_center) == "button", "finger 0 on FIRE")
	_expect(shell.handle_press(1, ads_center) == "button", "finger 1 on ADS at the same time")
	_expect(fire.is_pressed and ads.is_pressed, "both buttons should be pressed together")
	shell.handle_release(0, fire_center)
	_expect(not fire.is_pressed and ads.is_pressed, "releasing FIRE must not release ADS")

	# A finger that slides off a button keeps it pressed until release.
	var reload: Control = shell.buttons["RELOAD"]
	var reload_center: Vector2 = reload.global_position + reload.size * 0.5
	_expect(shell.handle_press(2, reload_center) == "button", "finger 2 on RELOAD")
	shell.handle_drag(2, Vector2(700, 300))
	_expect(reload.is_pressed, "sliding off a button keeps it pressed (PRD §9.2)")
	shell.handle_release(2, Vector2(700, 300))
	_expect(not reload.is_pressed, "release ends the slid-off button")
	_expect(ads.is_pressed, "ADS is still held by finger 1")
	shell.handle_release(1, ads_center)

	# A joystick finger that slides into the look zone stays the joystick.
	_expect(shell.handle_press(0, Vector2(100, 600)) == "joystick", "finger 0 starts the joystick")
	var move_count_before: int = moves.size()
	shell.handle_drag(0, Vector2(700, 300))
	_expect(moves.size() > move_count_before, "joystick keeps emitting after leaving its zone")
	_expect(looks.size() == 0, "joystick drag must not become a look drag")
	_expect(shell.handle_press(1, Vector2(300, 600)) == "", "a second touch cannot join the active joystick")
	shell.handle_release(0, Vector2(700, 300))

	# Three fingers, released out of order.
	shell.handle_press(0, Vector2(120, 600))
	shell.handle_press(1, Vector2(800, 300))
	shell.handle_press(2, fire_center)
	shell.handle_release(1, Vector2(800, 300))
	_expect(shell.active_fingers() == 2 and fire.is_pressed, "releasing the look finger leaves stick and FIRE")
	shell.handle_release(2, fire_center)
	shell.handle_release(0, Vector2(120, 600))
	_expect(shell.active_fingers() == 0, "all three fingers released")

	shell.queue_free()
	await process_frame


func _test_main_menu() -> void:
	var main_menu: Control = MainMenuScene.instantiate()
	_expect(main_menu != null, "MainMenu scene should instantiate")
	if main_menu != null:
		var title: Label = main_menu.get_node_or_null("Title")
		var fps_label: Label = main_menu.get_node_or_null("FPSLabel")
		var hud_test: Button = main_menu.get_node_or_null("HudTest")
		var edit_hud: Button = main_menu.get_node_or_null("EditHud")
		_expect(title != null and title.text == "STRIKELINE", "MainMenu should show its title")
		_expect(title != null and is_equal_approx(title.position.x, 80.0),
			"MainMenu title should sit in the left column at x 80 (§17.3)")
		_expect(fps_label != null, "MainMenu should have one FPSLabel node")
		_expect(main_menu.get_node_or_null("%FPSLabel") != null,
			"MainMenu must keep the FPSLabel unique name used by its script")
		_expect(fps_label != null and is_equal_approx(fps_label.position.y, 695.0)
			and is_equal_approx(fps_label.position.x, 150.0),
			"the only FPS meter should sit bottom-left next to the version (DEC-032)")
		_expect(hud_test != null and hud_test.text == "HUD TEST", "M1 temporary HUD TEST entry should exist")
		_expect(edit_hud != null and edit_hud.text == "EDIT HUD", "M1 temporary EDIT HUD entry should exist")
		_expect(main_menu.has_method("_open_hud"), "MainMenu should route to the HUD shell")
		main_menu.queue_free()


func _test_player_controller() -> void:
	var world := Node3D.new()
	world.name = "PlayerTestWorld"
	root.add_child(world)

	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var floor_collision := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(60, 1, 60)
	floor_collision.shape = floor_box
	floor_body.add_child(floor_collision)
	floor_body.position = Vector3(0, -0.5, 0)
	world.add_child(floor_body)

	var controller: CharacterBody3D = PlayerControllerScript.new()
	controller.position = Vector3(0, 0.02, 0)
	world.add_child(controller)
	await process_frame

	_expect(controller is CharacterBody3D, "PlayerController must be a CharacterBody3D")
	_expect(controller.walk_speed > 0.0 and controller.jog_speed > 0.0 and controller.sprint_speed > 0.0,
		"movement speeds should be loaded from controls.json")
	_expect(controller.stance == PlayerControllerScript.Stance.STAND, "the player starts standing")
	_expect(is_equal_approx(controller.capsule_height, 1.75), "the stand capsule should be 1.75 m")
	_expect(controller.collision_shape != null and controller.collision_shape.shape is CapsuleShape3D,
		"the controller should own a capsule collider")
	_expect(is_equal_approx(controller.speed_limit(), 2.4),
		"an idle stick should use walk speed 2.4, got %.2f" % controller.speed_limit())
	controller.move_input = Vector2(0, 1)
	_expect(is_equal_approx(controller.speed_limit(), 4.2),
		"a stick above 0.5 should use jog 4.2 m/s, got %.2f" % controller.speed_limit())
	controller.move_input = Vector2.ZERO

	# §0.2: the numbers live in controls.json and must stay consistent with each other.
	var controls: Dictionary = GameConfigScript.get_data("controls")
	var expected_height: float = float(controls.get("jump_height_expected", 0.90))
	var theoretical: float = controller.jump_velocity * controller.jump_velocity / (2.0 * controller.gravity)
	_expect(absf(theoretical - expected_height) < 0.02,
		"jump_velocity 6.0 / gravity 20.0 should give the expected 0.90 m, got %.2f" % theoretical)
	_expect(is_equal_approx(float(controller.stance_durations["stand_crouch"]), 0.20)
		and is_equal_approx(float(controller.stance_durations["crouch_stand"]), 0.25)
		and is_equal_approx(float(controller.stance_durations["crouch_prone"]), 0.35)
		and is_equal_approx(float(controller.stance_durations["prone_crouch"]), 0.40),
		"stance transition times should come from controls.json")

	await _physics_steps(6)
	_expect(controller.is_on_floor(), "the controller should settle on the test floor")

	# --- stances (§9.1) ---
	_expect(not controller.set_stance(PlayerControllerScript.Stance.PRONE),
		"prone must be refused while game.json has prone_enabled=false")
	controller.prone_enabled = true
	_expect(controller.set_stance(PlayerControllerScript.Stance.CROUCH), "stand to crouch should start")
	_expect(is_equal_approx(controller.capsule_height, 1.75),
		"the capsule must not snap to the crouch height on the first frame")
	await _physics_steps(8)
	_expect(controller.capsule_height < 1.75 and controller.capsule_height > 1.2,
		"the capsule height should change smoothly, got %.2f" % controller.capsule_height)
	await _physics_steps(8)
	_expect(absf(controller.capsule_height - 1.20) < 0.01,
		"the crouch capsule should end at 1.20 m, got %.2f" % controller.capsule_height)
	controller.move_input = Vector2(0, 1)
	_expect(is_equal_approx(controller.speed_limit(), 2.3), "crouch speed should be 2.3 m/s at full stick")
	await _physics_steps(30)
	_expect(absf(controller.current_speed - 2.3) < 2.3 * 0.03,
		"crouch movement should reach 2.3 m/s within 3%%, got %.2f" % controller.current_speed)
	controller.move_input = Vector2.ZERO
	await _physics_steps(20)
	_expect(controller.current_speed < 0.05, "released movement should decelerate to a stop")

	# A ceiling at 1.40 m blocks the 1.75 m stand-up.
	var ceiling := StaticBody3D.new()
	ceiling.collision_layer = 1
	ceiling.collision_mask = 0
	var ceiling_collision := CollisionShape3D.new()
	var ceiling_box := BoxShape3D.new()
	ceiling_box.size = Vector3(4, 0.2, 4)
	ceiling_collision.shape = ceiling_box
	ceiling.add_child(ceiling_collision)
	ceiling.position = Vector3(0, 1.5, 0)
	world.add_child(ceiling)
	await _physics_steps(1)
	_expect(not controller.has_headroom(1.75), "a 1.40 m ceiling should be detected")
	_expect(not controller.set_stance(PlayerControllerScript.Stance.STAND),
		"standing up under a low ceiling must be blocked")
	_expect(controller.stance == PlayerControllerScript.Stance.CROUCH,
		"a blocked stand-up should leave the player crouched")
	ceiling.position = Vector3(0, 2.5, 0)
	await _physics_steps(1)
	_expect(controller.has_headroom(1.75), "2.40 m of space should allow standing")
	_expect(controller.set_stance(PlayerControllerScript.Stance.STAND), "crouch to stand should start")
	await _physics_steps(20)
	_expect(absf(controller.capsule_height - 1.75) < 0.01,
		"the stand capsule should end at 1.75 m, got %.2f" % controller.capsule_height)
	ceiling.queue_free()
	await _physics_steps(2)

	# prone (P1) works but stays hidden behind prone_enabled
	_expect(controller.set_stance(PlayerControllerScript.Stance.PRONE), "stand to prone should start")
	await _physics_steps(3)
	_expect(controller.capsule_height < 1.75 and controller.capsule_height > 0.50,
		"the prone height should ease in, got %.2f" % controller.capsule_height)
	await _physics_steps(25)
	_expect(absf(controller.capsule_height - 0.50) < 0.01,
		"the prone logical height should be 0.50 m, got %.2f" % controller.capsule_height)
	controller.move_input = Vector2(0, 1)
	_expect(is_equal_approx(controller.speed_limit(), 1.1), "prone speed should be 1.1 m/s at full stick")
	controller.move_input = Vector2.ZERO
	var prone_capsule: CapsuleShape3D = controller.collision_shape.shape
	_expect(absf(prone_capsule.height - 0.70) < 0.001,
		"the prone collider is clamped to 2x radius (DEC-033), got %.2f" % prone_capsule.height)
	_expect(not controller.set_stance(PlayerControllerScript.Stance.PRONE),
		"setting the current stance again should be ignored")
	_expect(controller.set_stance(PlayerControllerScript.Stance.STAND), "prone to stand should be allowed")
	await _physics_steps(30)
	_expect(absf(controller.capsule_height - 1.75) < 0.01,
		"the player should return to the stand height, got %.2f" % controller.capsule_height)

	# --- jump (§9.1) ---
	var jumps: Array = []
	controller.jumped.connect(func() -> void: jumps.append(true))
	controller.jump_cooldown = 0.6
	await _physics_steps(10)

	# jump_cooldown refuses a second jump even after being put back on the floor
	controller.request_jump()
	await _physics_steps(1)
	_expect(jumps.size() == 1, "a grounded jump request should jump, got %d" % jumps.size())
	_expect(controller.velocity.y > 0.0, "a jump should give upward velocity")
	controller.global_position = Vector3(0, 0.05, 0)
	controller.velocity = Vector3(0, -1.0, 0)
	await _physics_steps(2)
	_expect(controller.is_on_floor(), "the body should be back on the floor for the cooldown check")
	controller.request_jump()
	await _physics_steps(1)
	_expect(jumps.size() == 1, "jump_cooldown 0.6 s must refuse a second jump")

	await _physics_steps(45)
	_expect(controller.is_on_floor(), "the player should land inside the jump test window")

	# jump height 0.90 m
	var base_y: float = controller.global_position.y
	var before_height: int = jumps.size()
	controller.request_jump()
	var peak: float = 0.0
	for i in 40:
		await physics_frame
		peak = maxf(peak, controller.global_position.y - base_y)
	_expect(jumps.size() == before_height + 1, "the height jump should fire exactly once")
	_expect(absf(peak - 0.90) < 0.08, "jump height should be about 0.90 m, got %.2f" % peak)

	# coyote time: a jump just after leaving the floor is still allowed
	await _physics_steps(5)
	controller.global_position = Vector3(0, 0.32, 0)
	controller.velocity = Vector3.ZERO
	await _physics_steps(2)
	var before_coyote: int = jumps.size()
	controller.request_jump()
	await _physics_steps(1)
	_expect(jumps.size() == before_coyote + 1, "a jump inside coyote_time (0.10 s) should be allowed")

	# coyote time expires 0.10 s after leaving the floor
	await _physics_steps(45)
	controller.global_position = Vector3(0, 0.62, 0)
	controller.velocity = Vector3.ZERO
	await _physics_steps(10)
	var before_late: int = jumps.size()
	controller.request_jump()
	await _physics_steps(1)
	_expect(jumps.size() == before_late, "coyote_time 0.10 s should have expired in the air")

	# jump buffer: a press 0.10 s before touchdown still jumps on landing
	await _physics_steps(45)
	controller.global_position = Vector3(0, 0.62, 0)
	controller.velocity = Vector3.ZERO
	await _physics_steps(10)
	var before_buffer: int = jumps.size()
	controller.request_jump()
	await _physics_steps(8)
	_expect(jumps.size() == before_buffer + 1,
		"jump_buffer 0.12 s should turn the landing into a jump")

	controller.move_input = Vector2.ZERO
	world.queue_free()
	await process_frame


func _test_camera_rig() -> void:
	var world := Node3D.new()
	world.name = "CameraTestWorld"
	root.add_child(world)

	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var floor_collision := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(60, 1, 60)
	floor_collision.shape = floor_box
	floor_body.add_child(floor_collision)
	floor_body.position = Vector3(0, -0.5, 0)
	world.add_child(floor_body)

	var player: CharacterBody3D = PlayerControllerScript.new()
	player.position = Vector3(0, 0.02, 0)
	world.add_child(player)

	var rig: Node3D = CameraRigScript.new()
	world.add_child(rig)
	await process_frame
	rig.setup(player)
	await _physics_steps(3)

	_expect(rig.camera != null and rig.camera.current, "the rig should own the current Camera3D")
	_expect(is_equal_approx(rig.camera.near, 0.08) and is_equal_approx(rig.camera.far, 250.0),
		"camera near/far should be 0.08 / 250 m")
	_expect(is_equal_approx(rig.camera.fov, 70.0), "default FOV should be 70")
	_expect(absf(rig.pivot_height() - 1.55) < 0.01,
		"the stand pivot should be 1.55 m, got %.2f" % rig.pivot_height())

	# Full distance behind the right shoulder on an empty floor (PUBG-like closer view).
	_expect(absf(rig.camera.global_position.z - 1.80) < 0.02,
		"the camera should sit 1.80 m behind, got z %.2f" % rig.camera.global_position.z)
	# §10.1 acceptance: the character's centre of mass must project at 0.28-0.40 of the width.
	var com: Vector3 = player.global_position + Vector3(0, 0.95, 0)
	var vp: Vector2 = rig.camera.get_viewport().get_visible_rect().size
	var frac: float = rig.camera.unproject_position(com).x / vp.x
	_expect(frac >= 0.28 and frac <= 0.40,
		"the character must project at 0.28-0.40 of the width, got %.3f" % frac)
	_expect(rig.camera.global_position.x > 0.2,
		"the camera should sit right of the character, got x %.2f" % rig.camera.global_position.x)

	# §9.2 look: 100 px right turns 18 deg; pitch clamps at -70/+60.
	rig.look(Vector2(100, 0))
	_expect(absf(rig.yaw + deg_to_rad(18.0)) < 0.001,
		"100 px of right look should turn 18 degrees, got %.2f deg" % rad_to_deg(rig.yaw))
	rig.look(Vector2(0, 10000))
	_expect(absf(rad_to_deg(rig.pitch) + 70.0) < 0.01,
		"pitch should clamp at -70, got %.2f" % rad_to_deg(rig.pitch))
	rig.look(Vector2(0, -10000))
	_expect(absf(rad_to_deg(rig.pitch) - 60.0) < 0.01,
		"pitch should clamp at +60, got %.2f" % rad_to_deg(rig.pitch))
	rig.yaw = 0.0
	rig.pitch = 0.0

	# Sprint FOV +6 over 0.25 s.
	rig.set_sprint(true)
	await _physics_steps(20)
	_expect(absf(rig.camera.fov - 76.0) < 0.05, "sprint should raise the FOV to 76, got %.2f" % rig.camera.fov)
	rig.set_sprint(false)
	await _physics_steps(20)

	# Pivot follows the stance with a 0.20 s tween.
	_expect(player.set_stance(PlayerControllerScript.Stance.CROUCH), "the rig test needs a crouch")
	await _physics_steps(4)
	_expect(rig.pivot_height() < 1.55 and rig.pivot_height() > 1.05,
		"the pivot should ease down, got %.2f" % rig.pivot_height())
	await _physics_steps(12)
	_expect(absf(rig.pivot_height() - 1.05) < 0.01,
		"the crouch pivot should be 1.05 m, got %.2f" % rig.pivot_height())
	_expect(player.set_stance(PlayerControllerScript.Stance.STAND), "the rig test needs a stand-up")
	await _physics_steps(16)
	_expect(absf(rig.pivot_height() - 1.55) < 0.01, "the pivot should return to 1.55 m")

	# ADS pulls the camera in to 1.20 m over the right shoulder.
	rig.set_ads(true)
	await _physics_steps(30)
	_expect(absf(rig.camera.global_position.z - 1.20) < 0.06,
		"ADS should pull the camera to 1.20 m behind, got z %.2f" % rig.camera.global_position.z)
	_expect(rig.camera.global_position.x < 0.55 and rig.camera.global_position.x > 0.0,
		"ADS should bring the camera toward the centre, got x %.2f" % rig.camera.global_position.x)
	rig.set_ads(false)
	await _physics_steps(40)
	_expect(absf(rig.camera.global_position.z - 1.80) < 0.06,
		"leaving ADS should return the camera to 1.80 m, got z %.2f" % rig.camera.global_position.z)

	# A wall behind the player shortens the camera and the camera never enters it.
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var wall_collision := CollisionShape3D.new()
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(4, 4, 0.2)
	wall_collision.shape = wall_box
	wall.add_child(wall_collision)
	wall.position = Vector3(0, 2, 1.3)
	world.add_child(wall)
	await _physics_steps(3)
	_expect(rig.camera.global_position.z < 1.0,
		"a wall 1.2 m behind should shorten the camera, got z %.2f" % rig.camera.global_position.z)
	_expect(rig.camera_distance() >= 0.60,
		"the camera must not come closer than 0.60 m, got %.2f" % rig.camera_distance())
	_expect(rig.camera.global_position.z < 1.0,
		"the camera must stay out of the wall, got z %.2f" % rig.camera.global_position.z)

	# Removing the wall returns the camera at 6 m/s, not by snapping.
	wall.queue_free()
	await _physics_steps(6)
	var mid_z: float = rig.camera.global_position.z
	_expect(mid_z > 0.9 and mid_z < 2.2,
		"the camera should return gradually, got z %.2f" % mid_z)
	await _physics_steps(40)
	_expect(absf(rig.camera.global_position.z - 1.80) < 0.06,
		"the camera should be back at 1.80 m, got z %.2f" % rig.camera.global_position.z)

	# §10.4 aim point stops at world geometry on layers 1-2.
	var front_wall := StaticBody3D.new()
	front_wall.collision_layer = 1
	front_wall.collision_mask = 0
	var front_collision := CollisionShape3D.new()
	var front_box := BoxShape3D.new()
	front_box.size = Vector3(4, 4, 0.2)
	front_collision.shape = front_box
	front_wall.add_child(front_collision)
	front_wall.position = Vector3(0, 2, -2.0)
	world.add_child(front_wall)
	await _physics_steps(2)
	var hit_point: Vector3 = rig.aim_point()
	_expect(hit_point.z < -1.5 and hit_point.z > -2.3,
		"the aim point should stop at the wall 4.4 m ahead, got %s" % hit_point)

	world.queue_free()
	await process_frame


func _test_player_input() -> void:
	var world := Node3D.new()
	world.name = "InputTestWorld"
	root.add_child(world)

	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var floor_collision := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(60, 1, 60)
	floor_collision.shape = floor_box
	floor_body.add_child(floor_collision)
	floor_body.position = Vector3(0, -0.5, 0)
	world.add_child(floor_body)

	var player = PlayerControllerScript.new()
	player.position = Vector3(0, 0.02, 0)
	world.add_child(player)
	var rig = CameraRigScript.new()
	world.add_child(rig)

	var shell: Control = HudShellScene.instantiate()
	root.add_child(shell)
	await process_frame
	rig.setup(player)

	var input = PlayerInputScript.new()
	root.add_child(input)
	input.setup(player, rig, shell)
	await _physics_steps(5)

	shell.move_input.emit(Vector2(1, 0))
	_expect(player.move_input.is_equal_approx(Vector2(1, 0)), "stick right should move right")
	shell.move_input.emit(Vector2(0, 1))
	_expect(player.move_input.is_equal_approx(Vector2(0, -1)),
		"pushing the stick down should move backwards, got %s" % player.move_input)
	_expect(is_equal_approx(player.speed_limit(), 4.2), "a full stick should jog at 4.2 m/s")
	shell.move_input.emit(Vector2(0.2, 0))
	_expect(is_equal_approx(player.speed_limit(), 2.4), "a stick at 0.2 should walk at 2.4 m/s")
	shell.move_input.emit(Vector2.ZERO)

	var yaw_before: float = rig.yaw
	shell.look_delta.emit(Vector2(100, 0))
	_expect(absf(rig.yaw - yaw_before + deg_to_rad(18.0)) < 0.001,
		"a 100 px look drag should turn the rig 18 degrees")
	rig.yaw = 0.0

	shell.button_tapped.emit("CROUCH")
	_expect(player.stance == PlayerControllerScript.Stance.CROUCH, "CROUCH tap should crouch")
	_expect(shell.joystick.crouched, "the joystick should know about the crouch (no sprint latch)")
	shell.button_tapped.emit("CROUCH")
	_expect(player.stance == PlayerControllerScript.Stance.STAND, "CROUCH tap again should stand")

	shell.button_tapped.emit("SPRINT")
	_expect(input.sprint_latched and player.sprint_latched, "SPRINT tap should latch sprint")
	_expect(rig.sprinting, "the rig should widen the FOV while sprinting")
	shell.move_input.emit(Vector2(0, 1))
	_expect(is_equal_approx(player.speed_limit(), 6.4), "sprinting should use 6.4 m/s")
	shell.move_input.emit(Vector2.ZERO)

	shell.button_tapped.emit("ADS")
	_expect(input.ads and player.ads and rig.ads, "ADS tap should enable ADS everywhere")
	_expect(not player.sprint_latched and not input.sprint_latched, "ADS must cancel the sprint")
	shell.move_input.emit(Vector2(0, 1))
	_expect(absf(player.speed_limit() - 2.52) < 0.01,
		"ADS should scale the jog speed to 0.60, got %.2f" % player.speed_limit())
	shell.move_input.emit(Vector2.ZERO)
	shell.button_tapped.emit("ADS")
	_expect(not input.ads and not rig.ads, "a second ADS tap should leave ADS")

	var side_before: float = rig.shoulder_side
	shell.button_tapped.emit("SHOULDER")
	_expect(is_equal_approx(rig.shoulder_side, -side_before), "SHOULDER should mirror the camera rig")

	shell.button_held.emit("FIRE")
	_expect(input.firing, "holding FIRE should set the firing flag")
	shell.button_released.emit("FIRE")
	_expect(not input.firing, "releasing FIRE should clear the firing flag")

	shell.button_tapped.emit("PRONE")
	_expect(player.stance == PlayerControllerScript.Stance.STAND,
		"PRONE must do nothing while game.json hides it")

	shell.button_tapped.emit("SPRINT")
	_expect(input.sprint_latched, "sprint should latch again")
	shell.button_tapped.emit("CROUCH")
	_expect(not input.sprint_latched, "crouching must drop the sprint latch")
	shell.button_tapped.emit("CROUCH")
	await _physics_steps(3)

	var jumps: Array = []
	player.jumped.connect(func() -> void: jumps.append(true))
	shell.button_tapped.emit("JUMP")
	await _physics_steps(2)
	_expect(jumps.size() == 1, "the JUMP button should jump, got %d" % jumps.size())

	# Test camera-relative joystick movement
	# In Godot, turning right is negative yaw around +Y.
	# Shell sends (0, -1) for forward (up), which PlayerInput converts to (0, 1)
	rig.yaw = deg_to_rad(-90.0) # Look right
	input._sync_camera_yaw()
	shell.move_input.emit(Vector2(0, -1)) # Joystick forward
	_expect(player.move_input.is_equal_approx(Vector2(0, 1)), "Joystick forward is local Vector2(0, 1)")
	await _physics_steps(2)
	# At yaw -90 deg, camera forward is +X, so world velocity.x should be positive
	_expect(player.velocity.x > 0.0, "Moving forward at -90 deg yaw (facing right) should move on world +X")
	_expect(absf(player.velocity.z) < 0.1, "Moving forward at -90 deg yaw should have no Z movement")

	# Stop movement and let player decelerate before testing idle body yaw
	shell.move_input.emit(Vector2.ZERO)
	await _physics_steps(25)
	_expect(player.current_speed < 0.05, "Player should come to a stop")

	# Reset both rig and player rotation to 0 for a clean body yaw test
	rig.yaw = 0.0
	input._sync_camera_yaw()
	player.rotation.y = 0.0

	# Test idle body yaw: shouldn't turn if difference <= 70 deg
	rig.yaw = deg_to_rad(45.0)
	input._sync_camera_yaw()
	await _physics_steps(3)
	_expect(absf(player.rotation.y) < 0.01, "Body shouldn't turn below 70 deg threshold")

	# Turn enough to cross threshold (70 deg) -> body should start turning towards camera
	rig.yaw = deg_to_rad(100.0)
	input._sync_camera_yaw()
	await _physics_steps(30)
	_expect(player.rotation.y > 0.05, "Body should turn to follow the camera once over threshold")
	rig.yaw = 0.0
	input._sync_camera_yaw()


func _test_graybox() -> void:
	var shell: Control = HudShellScene.instantiate()
	root.add_child(shell)
	await process_frame

	shell.attach_world(preload("res://World/Maps/Graybox.tscn"))
	await _physics_steps(2)
	var world: Node = shell.get_node_or_null("World")
	_expect(world != null, "HudShell should instance the graybox world")
	if world == null:
		shell.queue_free()
		await process_frame
		return
	_expect(world.get_node_or_null("Floor") != null, "the graybox needs a floor")
	_expect(world.get_node_or_null("Wall_North") != null and world.get_node_or_null("Wall_South") != null,
		"the graybox needs its perimeter walls")
	_expect(world.get_node_or_null("Tunnel_Roof") != null, "the graybox needs the low crouch tunnel")
	_expect(not shell.backdrop.visible, "the graybox hides the HUD backdrop so the world is visible")

	var player = world.get_node_or_null("Player")
	var rig = world.get_node_or_null("CameraRig")
	_expect(player != null, "the graybox should spawn the player")
	_expect(rig != null and rig.camera != null and rig.camera.current,
		"the graybox should own the current camera")
	_expect(world.get_node_or_null("Player/PLACEHOLDER_do_not_ship") != null,
		"the player visual must be named PLACEHOLDER_do_not_ship (PRD 7.9)")

	await _physics_steps(10)
	_expect(player.is_on_floor(), "the player should stand on the graybox floor")
	_expect(player.global_position.y < 0.1,
		"the player should rest at floor level, got %.2f" % player.global_position.y)

	var hud_input = world.get_node_or_null("PlayerInput")
	_expect(hud_input != null, "the graybox should wire the HUD shell to the player")
	shell.move_input.emit(Vector2(0, 1))
	_expect(player.move_input.y < 0.0, "the joystick should reach the graybox player")
	shell.move_input.emit(Vector2.ZERO)

	var jumps: Array = []
	player.jumped.connect(func() -> void: jumps.append(true))
	shell.button_tapped.emit("JUMP")
	await _physics_steps(2)
	_expect(jumps.size() == 1, "the JUMP button should jump in the graybox, got %d" % jumps.size())

	# Crouching under the 1.30 m tunnel roof keeps the player crouched when standing is blocked.
	player.global_position = Vector3(-13, 0.02, -2)
	player.velocity = Vector3.ZERO
	shell.button_tapped.emit("CROUCH")
	await _physics_steps(10)
	_expect(player.stance == PlayerControllerScript.Stance.CROUCH, "the player should be crouched in the tunnel")
	_expect(not player.set_stance(PlayerControllerScript.Stance.STAND),
		"the graybox tunnel must block standing up")

	shell.queue_free()
	await process_frame

	# DEC-028: the temporary menu entry that opens the graybox for phone testing.
	var menu: Control = MainMenuScene.instantiate()
	root.add_child(menu)
	await process_frame
	var graybox_button: Button = menu.get_node_or_null("GrayboxTest") as Button
	_expect(graybox_button != null and graybox_button.text == "GRAYBOX TEST",
		"the main menu needs the temporary GRAYBOX TEST entry")
	menu.queue_free()
	await process_frame


# PRD M2 acceptance: on a 16:9 tablet and a 20:9 phone the character's centre of mass stays
# between 0.28 and 0.40 of the screen width, and the camera never enters world geometry.
func _test_camera_projection() -> void:
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(2340, 1080)]:
		root.size = size
		await process_frame
		await process_frame

		var world := Node3D.new()
		root.add_child(world)
		var floor_body := StaticBody3D.new()
		floor_body.collision_layer = 1
		floor_body.collision_mask = 0
		var floor_shape := CollisionShape3D.new()
		var floor_box := BoxShape3D.new()
		floor_box.size = Vector3(80, 1, 80)
		floor_shape.shape = floor_box
		floor_body.add_child(floor_shape)
		floor_body.position = Vector3(0, -0.5, 0)
		world.add_child(floor_body)

		var player = PlayerControllerScript.new()
		player.position = Vector3(0, 0.02, 0)
		world.add_child(player)
		var rig = CameraRigScript.new()
		world.add_child(rig)
		await process_frame
		rig.setup(player)
		await _physics_steps(10)

		var vp: Vector2 = rig.camera.get_viewport().get_visible_rect().size
		var label: String = "%.3f" % (vp.x / vp.y)
		var com: Vector3 = player.global_position + Vector3(0, 0.95, 0)
		var frac: float = rig.camera.unproject_position(com).x / vp.x
		_expect(frac >= 0.28 and frac <= 0.40,
			"on a %s aspect the character must project at 0.28-0.40, got %.3f" % [label, frac])
		_expect(frac < 0.5, "on a %s aspect the character must stay off the crosshair, got %.3f" % [label, frac])
		_expect(absf(rig.camera.global_position.z - 1.80) < 0.05,
			"on a %s aspect the camera keeps its 1.80 m distance" % label)

		# Every stance keeps the camera out of a wall placed right behind the player.
		var wall := StaticBody3D.new()
		wall.collision_layer = 1
		wall.collision_mask = 0
		var wall_shape := CollisionShape3D.new()
		var wall_box := BoxShape3D.new()
		wall_box.size = Vector3(6, 5, 0.3)
		wall_shape.shape = wall_box
		wall.add_child(wall_shape)
		wall.position = Vector3(0, 2.5, 1.5)
		world.add_child(wall)
		await _physics_steps(4)

		for stance: int in [
			PlayerControllerScript.Stance.STAND,
			PlayerControllerScript.Stance.CROUCH,
			PlayerControllerScript.Stance.STAND,
		]:
			player.set_stance(stance)
			await _physics_steps(20)
			var cam_z: float = rig.camera.global_position.z
			_expect(cam_z < 1.35,
				"on a %s aspect (%s) the camera should stay in front of the wall, got z %.2f"
					% [label, player.stance_name(), cam_z])

		world.queue_free()
		await process_frame

	root.size = Vector2i(1280, 720)
	await process_frame
	await process_frame


func _physics_steps(count: int) -> void:
	for i in count:
		await physics_frame


func _color_equals(a: Color, b: Color) -> bool:
	return is_equal_approx(a.r, b.r) and is_equal_approx(a.g, b.g) and is_equal_approx(a.b, b.b) and is_equal_approx(a.a, b.a)


func _test_main_scene() -> void:
	var project_text: String = FileAccess.get_file_as_string("res://project.godot")
	_expect(project_text.contains("run/main_scene=\"res://UI/Splash.tscn\""), "project.godot main_scene should be set to Splash.tscn")
	_expect(project_text.contains("config/quit_on_go_back=false"),
		"Android back must be handled by the game, not the OS quit-on-back default")

	var splash: Control = SplashScene.instantiate()
	_expect(splash != null, "Splash scene should instantiate from main_scene")
	if splash != null:
		var version: Label = splash.get_node_or_null("Version")
		var fps_version: Label = splash.get_node_or_null("FPSVersion")
		_expect(version != null and fps_version != null, "Splash should show the version and one FPS meter")
		_expect(splash.get_node_or_null("FPSLabel") == null, "Splash must not keep a second FPS label")
		_expect(fps_version != null and is_equal_approx(fps_version.offset_left, 150.0),
			"Splash FPS should sit bottom-left next to the version (DEC-032)")
		splash.queue_free()


func _expect(condition: bool, message: String) -> bool:
	if not condition:
		failures += 1
		push_error("FAIL: %s" % message)
		return false
	return true
