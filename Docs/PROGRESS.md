# PROGRESS

Append-only log so that a different (or weaker) model can continue without the chat history.
Three lines per task: `done:` · `files:` · `next:`.

---

## 2026-12-07 · M0-setup
done: repository skeleton for M0 — folder layout of PRD §5, project.godot, export preset, audio bus layout,
nine Data/*.json files, Docs (PRD copy, DECISIONS, ASSETS, BUILD, PERF, TASKS), CI workflow,
Tools/check_assets.py, first git commit `M0-setup`.
files: project.godot, export_presets.cfg, Audio/default_bus_layout.tres, Data/*.json, Docs/*.md,
.github/workflows/android.yml, Tools/check_assets.py, .gitignore, .gitkeep files.
next: M00-T01 (see TASKS.md — Splash scene + FPS label + Core autoload + Tests/run_all.gd).

## 2026-12-07 · PRD v1.1 (documentation/data only, no milestone code)
done: applied PRD patch v1.1 — §7 rewritten for OP01 "Shade" (black stealth suit, full-face helmet),
new §0.1 small-task rules, teams renamed CYAN `team_a` `#2FD0FF` / AMBER `team_b` `#FFB020` everywhere a
team means a team, red kept for damage/warning, `accent` no longer means "me".
files: Docs/PRD.md, Data/operatives.json, Data/match.json, Data/hud_default.json, Docs/DECISIONS.md,
Docs/TASKS.md, Docs/PROGRESS.md.
next: M00-T01 — but first push to github.com/abironfire1820/STRIKELINE and confirm the SDK env values.

## M00-T01 · headless data-contract runner
done: replaced the ad-hoc runner with typed checks that fail once and exit non-zero on invalid JSON,
      wrong CYAN/AMBER team records, wrong single Shade operative, missing references, or legacy tokens.
files: Tests/run_all.gd
next: M00-T02 — add GameConfig and test loading, cache reads, and data-file lookup.

## M00-T02 · central JSON GameConfig loader
done: implemented typed JSON loading for all nine approved Data files, dictionary-root validation, contextual
      errors, lazy reads, whole-set loading, and a clearable cache; headless runner passes locally.
files: Core/GameConfig.gd, Tests/run_all.gd
next: M00-T03 — add the typed Events autoload publisher and signal-delivery test.

## M00-T03 · Events autoload signal publisher
done: added the Events node as a project autoload with one typed event_published signal and a publish helper;
      headless test verifies the autoload setting, signal emission, event name, and payload.
files: Core/Events.gd, project.godot, Tests/run_all.gd
next: M00-T04 — implement Settings persistence using `user://settings.cfg` and test save/load safely.

## M00-T04 · Settings persistence service
done: added default merge, typed value access, live change signal, and ConfigFile persistence at the user path;
      tests use an isolated temporary user config, verify defaults, change notification, save/reload, and cleanup.
files: Core/Settings.gd, Tests/run_all.gd
next: M00-T05 — implement Audio bus defaults/runtime volume service and headless tests.

## M00-T05 · Audio bus volume service
done: added a validated AudioService that reads the five bus defaults from audio.json, applies linear
      percentages as bus dB, mutes at zero, and supports runtime bus volume changes; headless tests pass.
files: Core/Audio.gd, Tests/run_all.gd
next: M00-T06 — implement the fixed-capacity object pool and test exhaustion/reuse.

## M00-T06 · fixed-capacity object pool
done: added a prefilled reusable object pool with acquire/release, optional reset hook, and capacity/exhaustion
      tracking; headless tests verify uniqueness, exhaustion, duplicate/foreign release rejection, and reuse.
files: Core/Pool.gd, Tests/run_all.gd
next: M00-T07 — SafeArea helper; then M00-T09 — Splash styling, version text, and underline animation.

## M00-T08 · Splash screen scene structure
done: created the Splash Control scene with title, 6 px underline placeholder, and version label; headless
      runner instantiates the scene and checks its named nodes and title contract.
files: UI/Splash.tscn, Tests/run_all.gd
next: M00-T07 — implement SafeArea helpers and tests before further Splash behavior.

## M00-T09 · Splash data-driven styling and animation
done: attached script to Splash scene applying ink background, Rajdhani Bold 72 title in `text` color
      with `ink` outline, `accent` underline animated 0→full over 0.8 s, version label in `muted`
      using `version_name` from game.json; headless tests verify font size, colors, animation, and version.
files: UI/Splash.gd, UI/Splash.tscn, Tests/run_all.gd
next: M00-T10 — set Splash as main_scene and verify FPS display in project.godot.

## M00-T10 · Splash as main_scene with FPS display
done: set `run/main_scene="res://UI/Splash.tscn"` in project.godot; added FPSLabel to Splash scene
      anchored at (40, 232) updating via Engine.get_frames_per_second(); headless tests verify
      project.godot setting, scene instantiation, and FPSLabel node presence.
files: project.godot, UI/Splash.gd, UI/Splash.tscn, Tests/run_all.gd
next: M0 acceptance — CI green, APK ≤ 90 MB, install test on phone (landscape fullscreen, shows FPS).

## M00-T07 · SafeArea bounds helper
done: added a static SafeArea service that queries `DisplayServer.get_display_safe_area()` on Android
      (falls back to full 1280×720 in headless), with helpers for top/bottom/left/right insets and
      a rect adjustment utility; headless tests verify Rect2 shape, non-negative insets, and
      `apply_to_rect` shrinks correctly.
files: Core/SafeArea.gd, Tests/run_all.gd
next: M00-T09 — apply data-driven Splash styling, version text, and underline animation.

## 2026-12-07 · M0-setup (CI + push)
done: pushed the repo to github.com/abironfire1820/STRIKELINE and made the CI pipeline work end to end —
      SHA-256 clone workaround, runner SDK, export preset fix, APK inspection step; APK exported
      (33.6 MB, arm64-v8a, minSdk 24/targetSdk 35, 4 LAN permissions).
files: .github/workflows/android.yml, export_presets.cfg, Docs/BUILD.md, Docs/PERF.md, Docs/DECISIONS.md,
      Docs/TASKS.md, Docs/PRD.md (§19.1 pointer).
next: M00-T01 — add/fix the headless data-contract runner; then M00-T02 — GameConfig loader.

## M01-T01 · Rajdhani fonts and OFL licence
done: added Rajdhani Bold/SemiBold TTF files named in `Data/hud_default.json` plus the OFL 1.1 text;
      headless test loads both fonts with `FontFile.load_dynamic_font` and checks the licence file.
files: UI/Fonts/Rajdhani-Bold.ttf, UI/Fonts/Rajdhani-SemiBold.ttf, UI/Fonts/OFL.txt, Tests/run_all.gd
next: M01-T02 — build the HUD `Theme` from `hud_default.json` (UI/UiTheme.gd).

## M01-T02 · HUD Theme from data
done: `UiTheme` builds a Theme plus primary/secondary/pressed/disabled button styles and the 2 px
      outlined text style from `Data/hud_default.json`; no colour, font or size is hardcoded.
files: UI/UiTheme.gd, Tests/run_all.gd
next: M01-T03 — resolve HUD element rects from data + safe area (Core/HudLayout.gd).

## M01-T04 · SafeArea base-space insets
done: `SafeArea` now converts `DisplayServer.get_display_safe_area()` pixels into 1280x720 insets
      (left/top/right/bottom), with a pure `insets_for()` function, cache reset and a real safe rect;
      tests cover a 2400x1080 phone with status/navigation bars and the headless fallback.
files: Core/SafeArea.gd, Tests/run_all.gd
next: M01-T03 — resolve HUD element rects from data + safe area (Core/HudLayout.gd).

## M01-T03 · HUD layout resolver
done: `HudLayout` reads all 26 §16.2 elements from `hud_default.json`, resolves anchor-aware centres
      against safe-area insets, scales sizes 70–150%, loads/saves `user://hud_layout.json` (3 slots,
      version 1, unknown version asks for a reset) and clamps rects inside the safe area; tests cover
      FIRE/MINIMAP/crosshair positions, clamping, round trip and version reset.
files: Core/HudLayout.gd, Tests/run_all.gd
next: M01-T05 — reusable HUD button widget (UI/HudButton.gd).

## M01-T05 · HUD button widget
done: `HudButton` draws one circular control with its icon, keeps the 44 px minimum touch target,
      tracks a single finger (tap ≤0.3 s and ≤12 px, hold, slide-off keeps pressed, cancel), applies the
      data pressed scale/alpha, vibrates 15 ms on press behind a haptics flag, and emits tapped/held/released.
files: UI/HudButton.gd, Tests/run_all.gd
next: M01-T06 — floating joystick widget (UI/Joystick.gd).

## M01-T06 · floating joystick
done: `Joystick` is a full-rect control that appears where the first touch lands in the 0–40% x /
      35–100% y zone, applies the 0.12 dead zone and 1.15 response curve from `controls.json`, clamps the
      knob to the 75 px ring, latches auto-sprint at 0.92 (never while crouched), unlatches on release and
      returns the knob in 0.08 s; fixed-joystick mode locks it to the data position.
files: UI/Joystick.gd, Tests/run_all.gd
next: M01-T07 — HUD shell scene + touch routing (UI/HudShell.tscn, UI/HudShell.gd).

## M01-T07 · HUD shell and touch routing
done: `HudShell` builds the 11 visible §16.2 buttons (PRONE stays hidden because `game.json`
      `prone_enabled` is false) plus the floating joystick from data, positions them with safe-area insets,
      applies the theme and routes each finger to button → joystick zone → look zone, with look fingers
      never pressing buttons; FPS label and reset toast included.
files: UI/HudShell.tscn, UI/HudShell.gd, Tests/run_all.gd
next: M01-T08 — explicit 2- and 3-finger multi-touch tests.

## M01-T08 · multi-touch acceptance tests
done: simulated 2- and 3-finger sessions prove: buttons inside the look/joystick zones still win, two
      buttons press independently, sliding off keeps a button pressed, a look finger dragged over FIRE
      never presses it, a joystick finger leaving its zone stays a joystick, and out-of-order releases
      only free the matching finger (PRD §9.2, §20.1 M1).
files: Tests/run_all.gd
next: M01-T09 — HUD editor model (Core/HudLayout.gd).

## M01-T09 · HUD editor model
done: added the §16.3 editor model to `HudLayout`: 8 px snap, movement clamped inside the safe area,
      70–150% size and 20–100% opacity, per-slot edits, overlap detection (circles for round controls) and
      a 20-step undo state; the default PRD layout reports zero overlaps.
files: Core/HudLayout.gd (tests follow with M01-T10's commit)
next: M01-T10 — HUD editor overlay UI (UI/HudEditor.gd).

## M01-T10 · HUD editor overlay
done: `HudEditor` overlays the live HUD on a dimmed backdrop with slot A/B/C switches, 8 px snap toggle,
      size/opacity sliders (data clamps), Reset/Undo/Save/Cancel/Test, the overlap warning in `hp_low`,
      the confirm-before-save dialog and `user://hud_layout.json` persistence; selection draws the accent
      outline plus four corner handles. Tests drive select/move/size/opacity/overlap/undo/reset/slots/
      test-mode/save/cancel headlessly.
files: UI/HudEditor.gd, UI/HudShell.gd, Tests/run_all.gd
next: M01-T11 — temporary HUD TEST entry from the placeholder Main Menu, then build the APK for phone testing.

## M01-T11 · temporary HUD test entries
done: the placeholder Main Menu now follows the §17.3 left column at x 80 and carries two temporary
      buttons (DEC-028): HUD TEST opens `UI/HudShell.tscn`, EDIT HUD opens the shell plus the editor
      overlay; both are removed at M12.
files: UI/MainMenu.tscn, UI/MainMenu.gd, Tests/run_all.gd
next: M01-T12 — Android back from the HUD shell returns to the placeholder menu.

## M01-T12 · back navigation from the HUD shell
done: Android back (`NOTIFICATION_WM_GO_BACK_REQUEST`, plus Esc for desktop) closes the HUD editor first
      and otherwise returns to the placeholder Main Menu, following the §17.1 one-step-back rule; tested
      headlessly through `handle_back()`.
files: UI/HudShell.gd, Tests/run_all.gd
next: M1 milestone report + phone test with the M1 APK (then M2 on user's "continue").

## M01-T13 · real-viewport HUD anchoring
done: `HudLayout` now keeps the actual design-space viewport (1600x720 on a 20:9 phone with `expand`)
      and anchors right/bottom elements to that edge while left/top stay put; centre elements follow the
      real centre, editor clamping uses the real safe rect. Headless (square) runs keep the 1280x720 base
      so tests stay deterministic.
files: Core/HudLayout.gd, UI/HudShell.gd, Tests/run_all.gd
next: M01-T14 — joystick/look zones on the real viewport width.

## M01-T14 · real-viewport touch zones
done: the joystick area is now 0–40% of the real viewport width/35–100% height (640 px on a 1600 px
      wide phone instead of 512) and the look zone starts at the same 40% line, so a 20:9 screen gets
      the same reach as 16:9; tests cover x=550 (left) and x=700 (look) on 1600x720.
files: UI/Joystick.gd, UI/HudShell.gd, Tests/run_all.gd
next: M1 milestone report and phone test (M2 starts on the user's "continue").

## M01-T15 · HUD editor drag on the phone
done: the editor now handles `_gui_input` (mouse emulation of touch) as well as `_input`, is
      `MOUSE_FILTER_STOP` while editing and `MOUSE_FILTER_IGNORE` during its Test mode; the Main Menu
      instantiates `HudShell.tscn` directly instead of `change_scene_to_file`, so `open_editor()` always
      runs on the live shell. Tests drive press/drag/release through `_gui_input`.
files: UI/HudEditor.gd, UI/MainMenu.gd, Tests/run_all.gd
next: rebuild the APK for the phone.

## M01-T16 · Android back no longer quits
done: `config/quit_on_go_back=false`; the Main Menu handles the back request by quitting, while the HUD
      shell keeps the §17.1 one-step rule (editor → shell → menu). Test asserts the project setting.
files: project.godot, UI/MainMenu.gd, UI/HudShell.gd, Tests/run_all.gd
next: rebuild the APK and re-test on the phone.

## M01-T17 · editor touch drag on the phone
done: the editor now moves the selection on `InputEventScreenDrag` in `_input` as well as on GUI mouse
      motion; Android sends the drag to `_input` without a mouse-motion copy, which is why dragging did
      nothing on the phone even though selection worked.
files: UI/HudEditor.gd, Tests/run_all.gd
next: rebuild the APK.

## M01-T18 · stable APK signing
done: one test keystore is stored in secret `ANDROID_KEYSTORE_BASE64` (backup in
      `Download/strikeline_keystore/`), so every CI APK shares a signature; `version/code` now comes from
      the run number. The old install must be uninstalled once.
files: .github/workflows/android.yml, Docs/BUILD.md, Docs/DECISIONS.md
next: build and hand the APK to the user.

## M01-T19 · 20:9 drag anchor + no slot switcher
done: `HudLayout` separates the stored base coordinate from the anchor offset (`anchor_offset`) so a drag
      on a 20:9 phone no longer adds the right-edge offset twice (controls flew to the right); the editor
      toolbar no longer shows SLOT A/B/C and edits a single layout.
files: Core/HudLayout.gd, UI/HudEditor.gd, Tests/run_all.gd
next: T20 polish on the phone drag feel.

## M01-T20 · grab point, slot A, valid autoloads
done: dragging keeps the touched point under the finger instead of snapping the centre to it (grab offset
      kept even when Android delivers both a touch and an emulated mouse press); the editor forces slot A
      on open (DEC-031); removed the duplicate `[autoload]` entries for the RefCounted SafeArea/HudLayout
      scripts, which failed to instantiate at startup.
files: UI/HudEditor.gd, project.godot, Tests/run_all.gd
next: CI build and phone test.

## M01-T21 · one FPS meter next to the version
done: the duplicate FPS labels are gone. Splash and Main Menu show `vX.Y.Z` at the bottom-left (x 20) with
      `FPS: n` at x 150 beside it; the match HUD keeps the PRD FPS element but hides it (Show FPS off,
      DEC-032). Splash no longer has the extra top-left label.
files: UI/Splash.tscn, UI/Splash.gd, UI/MainMenu.tscn, UI/HudShell.gd, Tests/run_all.gd
next: CI build and phone check of the new FPS row.

## M02-T02 · stances and jump
done: `PlayerController` now owns stand/crouch/prone with smooth capsule-height transitions (0.20/0.25/0.35/0.40 s),
      a ceiling check that blocks standing up under 1.75 m, stance speed limits, and jump with `coyote_time`
      0.10 s, `jump_buffer` 0.12 s and `jump_cooldown` 0.6 s; horizontal movement runs on `move_input` with
      ground accel/decel and air control.
files: Player/PlayerController.gd, Tests/run_all.gd
next: M02-T03 camera rig.

## M02-T03 · over-the-shoulder camera rig
done: `CameraRig` sits 1.55/1.05/0.45 m above the feet (0.20 s tween), 0.55 m over the right shoulder and
      2.40 m back, pulls to 1.20/0.35 m in ADS, FOV 70 (+6 sprint), and sphere-casts (r 0.20) toward the
      camera so it stops 0.15 m short of a wall (min 0.60 m) and returns at 6 m/s. Player is now on the
      `player_bodies` layer so the camera cast never hits its own body.
files: Player/CameraRig.gd, Player/PlayerController.gd, Tests/run_all.gd
next: M02-T04 input routing from the HUD shell.

## M02-T04 · HUD input routing
done: `PlayerInput` maps the shell's `move_input` (screen y inverted to forward), `look_delta`, and the
      JUMP/CROUCH/PRONE/SPRINT/ADS/SHOULDER taps onto the controller and rig; auto-sprint latches from the
      joystick, is dropped when crouched, and ADS cancels it. `PlayerController` now applies the §9.1 gait
      (walk ≤ 0.5 stick, jog above, sprint latched, ADS ×0.60) and keeps sprint off while crouched.
files: Player/PlayerInput.gd, Player/PlayerController.gd, Tests/run_all.gd
next: M02-T05 graybox map and placeholder visual.

## M02-T05 · graybox map and placeholder visual
done: `World/Maps/Graybox.tscn` is a 40 x 40 arena (floor, four 6 m walls, five crouch-cover barriers, a
      1.30 m tunnel that blocks standing, a 0.6 m platform, a 2.5 m camera wall) built from boxes only, with
      the player, camera rig, HUD wiring and the `PLACEHOLDER_do_not_ship` capsule + glowing team-color visor
      that follows the stance height. `HudShell.attach_world()` hosts a 3D world behind the HUD and hides the
      backdrop; the menu has a temporary `GRAYBOX TEST` entry (DEC-028).
files: World/Maps/Graybox.gd, World/Maps/Graybox.tscn, UI/HudShell.gd, UI/MainMenu.gd, UI/MainMenu.tscn, Tests/run_all.gd
next: M02-T06 screen-width projection and camera-in-wall acceptance.

## M02-T06 · screen-width projection acceptance
done: measured that the literal PRD offset x +0.55 m projects the character at 0.408 (16:9) and 0.426 (20:9),
      outside the 0.28-0.40 acceptance band. The rig now derives the lateral offset from
      `camera_character_screen_fraction = 0.34` at the current FOV/aspect (DEC-035) and keeps x +0.55 as the
      fallback. Headless test checks the fraction on 1280x720, 1600x720 and 2340x1080 and that the camera
      stays in front of a wall in stand and crouch.
files: Player/CameraRig.gd, Data/controls.json, Tests/run_all.gd, Docs/DECISIONS.md, Docs/TASKS.md
next: M2 done — run the full acceptance report and build an APK for the phone.
build: CI run 48165742329 green, artifact `Strikeline-v63`, APK copied to /storage/emulated/0/Download/Strikeline.apk
       (35,789,604 bytes, versionCode 63, sha256 6e2ef81f…).

## fix · restore green suite after the M3–M13 stubs
done: `Core/Audio.gd` again applies `audio.json` bus volumes and runtime percent control (the stub commit
      had removed them and failed 6 audio checks); `HudEditor` adds its toolbar column once, so the editor
      no longer logs "already has a parent" on every open. Full headless suite green again.
files: Core/Audio.gd, UI/HudEditor.gd, Docs/PROGRESS.md
next: build a new APK from this green state for the M2 phone test.
build: CI run 48283977360 green, artifact `Strikeline-v76`, APK copied to /storage/emulated/0/Download/Strikeline.apk
       (35,799,033 bytes, versionCode 76, sha256 9c39d865…, signer CN=STRIKELINE Test 1f733244…).

## fix · compact HUD editor panel
done: the editor toolbar is now a 570 x 190 PUBG-style panel in the top-centre band: SIZE row, OPACITY row,
      SNAP + selected name row, and five equal-width action buttons. No duplicate children are added any
      more; the headless editor test asserts the panel size, centring and that every row fits inside it.
files: UI/HudEditor.gd, Tests/run_all.gd, Docs/DECISIONS.md
next: build an APK so the user can check the new panel on the phone.
build: CI run 48316128835 green, artifact `Strikeline-v78`, APK replaced at /storage/emulated/0/Download/Strikeline.apk
       (35,799,033 bytes, versionCode 78, sha256 292371fa…, same stable signer).

## M03-T01a · operative mesh in Blender
done: `Tools/build_operative.py` builds the operative from parametric plates (pelvis, tapered chest/abdomen,
      helmet + V visor, pauldrons with the 3 left-side fins, arm/leg armour, belt + left magazine pouches,
      chunky boots) with team-colour seams built as thin glowing strips. Output: 3,780 tris, 1 material,
      height 1.75 m, feet at 0, plus `Characters/mesh/operative_source.{blend,glb,fbx}` and three Cycles
      preview PNGs (validate_front, team_colors_front AMBER, team_colors_back CYAN).
files: Tools/build_operative.py, Characters/mesh/*, Preview/*.png, Docs/ASSETS.md
next: M03-T01b — import the GLB in Godot, check it against `Tools/validate_character.gd` item by item.

## M03-T01b · Godot-side character validation
done: `Tools/validate_character.gd` now walks PRD §7.9 items 1–9 and prints PASS/FAIL/PENDING per item with
      the measurement behind it. On the current mesh: 1 MeshInstance3D + 1 material + 3,780 tris; height
      1.750 m with the feet at y 0; toes point to -Z (Godot forward); no texture (vertex masks); arm axis
      2.0° off horizontal on both sides; fins L30/R0 and pouches L48/R0 (LEFT only, -X); team shader exposes
      the team_color emission and both evidence PNGs exist. Items 2, 4, 8 are PENDING until Mixamo adds the
      65-bone rig. `Characters/operative_team.gdshader` fixed (invalid uniform default, now uses the R/G
      vertex masks).
files: Tools/validate_character.gd, Characters/operative_team.gdshader, Docs/DECISIONS.md
next: M03-T02 — Mixamo auto-rig once the user's logged-in browser is attached.

## M03-T01c · operative proportions and fin set
done: second modelling pass on the same generator — 7.5-head proportions (head 0.23 m instead of 0.30 m),
      shoulder yoke plus wider pauldrons, three separated swept blades on the left shoulder, chunkier
      forearms/boots and a less skirt-like pelvis. Now 3,824 tris, width 1.560 m, height still 1.750 m;
      `validate_character.gd` passes every measurable item (fins L36/R0, pouches L80/R24, arm axis 2.7°).
files: Tools/build_operative.py, Characters/mesh/*, Preview/*.png
next: user review of the three preview PNGs, then Mixamo auto-rig.

## fix · keep source assets out of the Godot import scan
done: `Characters/mesh/`, `Characters/reference/` and `Preview/` now have a `.gdignore`. The `.blend`/`.fbx`/
      `.glb` sources are raw files for the tools only, and Godot's `--import` step no longer hangs on them.
files: Characters/mesh/.gdignore, Characters/reference/.gdignore, Preview/.gdignore, Docs/DECISIONS.md
next: confirm the CI import step is back to ~15 s and the APK builds.

## fix · asset checker ignores .gdignore, preview labels read from both sides
done: `Tools/check_assets.py` skips the `.gdignore` markers (CI run 48325509780 failed only on those two
      files, not on an asset). The preview labels are now created per view with the right rotation, so the
      back render no longer shows mirrored "LEFT"/"RIGHT".
files: Tools/check_assets.py, Tools/build_operative.py
next: rerun CI to confirm the import step and the APK.
build: CI run 48325903915 green (import back to normal), artifact `Strikeline-v82`, APK replaced at
       /storage/emulated/0/Download/Strikeline.apk — 28,145,749 bytes, versionCode 82, sha256 acdddb84…,
       same stable signer. The APK is 7.6 MB smaller because reference/preview PNGs are no longer imported.

## M03-T02 · Mixamo auto-rig attempt (blocked)
done: filled the Mixamo auto-rigger path end to end — upload accepted, Orient and Marker steps pass, then the
      rig job always fails with "Unknown error while generating motion". A minimal control model fails the
      same way, so the service is at fault, not the mesh (DEC-040). Scene fix kept: normals are recalculated
      outwards before export, which removed ten inside-out shells.
files: Tools/build_operative.py, Characters/mesh/*, Preview/*.png, Docs/DECISIONS.md
next: rig in Blender instead (Mixamo-compatible bone names) or retry the service later.
