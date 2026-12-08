# TASKS

Live checklist + changelog. Updated at every milestone.
Task format (PRD §0.1): `ID · goal (one sentence) · PRD sections to read · files · pass check · status`.
One task = at most 2 files created or edited (plus its test). After every task: 3 lines in `Docs/PROGRESS.md`
(`done:` / `files:` / `next:`) and a commit `Mxx-Tyy: <title>`.

## Inputs missing from the user (blocking only the milestone in brackets)

| # | Input | Needed by | Notes |
|---|---|---|---|
| 1 | Character reference images | ~~M3~~ **done** | `Characters/reference/` now holds the 4 images (cyan/amber, front/back) plus the original uploads; see `DECISIONS.md` DEC-023 for the open left/right question |
| 2 | Character mesh + ~30 Mixamo clips on **one** skeleton, matching the reference images | M3 | the phone's browser is logged into Mixamo (user statement); download happens through that session, in place, never by password |
| 3 | 17 weapon models (or approval to ship primitives) | M5/M6 | `PLACEHOLDER_*` until then |
| 4 | CC0 gunshot / footstep / impact packs | M10 | licence text per file |
| 5 | Two phones for the LAN test | M11/M13 | manual script below |

## Manual two-phone test script (user runs this, PRD §14.6)

1. Phone A (host): Main menu → PLAY LAN → HOST ROOM → keep the default name → Create.
2. Phone B: Main menu → PLAY LAN → JOIN ROOM → the room must appear within 1 s. If it does not, type
   Phone A's IP (shown in the lobby top bar) and tap Join.
3. Join the opposite team on B, ready up, start on A. Play 10 minutes; write down every disconnect.
4. On B press the Android back button → Leave match → rejoin within 30 s → the score and stats must return.
5. Repeat the whole run 3 times (S5 of PRD §1.1).

## Milestone checklist

| Milestone | State | Next action |
|---|---|---|
| M0 repo/CI/skeleton | **done** — CI green, APK installs (35.3 MB), Splash shows, Main Menu + FPS display work on the reference phone | M0 report delivered; next M01-T02 |
| M1 input/HUD shell | **awaiting phone re-test** — M01-T01…T16 done (T15/T16 fix the phone-reported editor drag and Android back bugs); APK rebuild pending | user re-tests the fixed APK; then M2 on "continue" |
| M2 player controller | not started | **placeholder visual = `PLACEHOLDER_do_not_ship` of §7.9** (black capsule, glowing visor box, team-colour shader) |
| M3 character import | blocked on user assets | **in this order:** (1) check `Characters/reference/` has the 4 images, else list them as missing; (2) import mesh; (3) `Tools/validate_character.gd` checks 1–9; (4) `Characters/operative_team.gdshader` + `set_team_color` + `set_expression`; (5) clip gallery PNGs; (6) `Preview/team_colors_front.png` + `Preview/team_colors_back.png`; (7) `D-ART-1` in `DECISIONS.md` |
| M4 locomotion | not started | — |
| M5 first weapons | not started | the reload takes the new magazine from the **left chest pouches** (§7.3); nothing else changes |
| M6 all weapons | not started | — |
| M7 map | not started | — |
| M8 match offline | not started | scoreboard, banners, killfeed use **CYAN/AMBER** and the §16.1 `team_a`/`team_b` tokens |
| M9 bots/training | not started | — |
| M10 audio | blocked on CC0 packs | — |
| M11 LAN | not started | lobby labels **CYAN / AMBER**, single operative card |
| M12 menus/polish | not started | main-menu 3D showcase = black operative + **team-colour switch** |
| M13 perf/release | not started | — |

### M0 bounded tasks

| ID | Goal · PRD sections · files · pass check | Status |
|---|---|---|
| M00-T01 | Add the headless data-contract runner · PRD §0.1, §20.1, §21.1 · `Tests/run_all.gd` · `GODOT_SILENCE_ROOT_WARNING=1 godot --headless --path . --script res://Tests/run_all.gd` | **done locally**; push will verify CI |
| M00-T02 | Add the central JSON `GameConfig` loader · PRD §0.2, §5, §21.1 · `Core/GameConfig.gd` + `Tests/run_all.gd` · same headless runner | done; CI run 47854832494 passed |
| M00-T03 | Add the typed `Events` autoload publisher · PRD §5, §21.1 · `Core/Events.gd`, `project.godot`, `Tests/run_all.gd` · same headless runner | done; CI run 47856841819 passed |
| M00-T04 | Add persistent settings load/get/set/save service · PRD §17.4 · `Core/Settings.gd` + `Tests/run_all.gd` · same headless runner | done; CI run 47872349984 passed |
| M00-T05 | Add Audio bus volume service using configured defaults · PRD §5, §17.4, §18.1 · `Core/Audio.gd` + `Tests/run_all.gd` · same headless runner | done; CI run 47874054832 passed |
| M00-T06 | Add fixed-capacity reusable object pool · PRD §4.4, §5, §21.1 · `Core/Pool.gd` + `Tests/run_all.gd` · same headless runner | **done locally**; CI push pending |
| M00-T07 | Add SafeArea bounds helper · PRD §1.1, §5, §16 · `Core/SafeArea.gd` + `Tests/run_all.gd` · same headless runner | **done locally**; CI push pending |
| M00-T08 | Add Splash screen scene structure · PRD §17.3 · `UI/Splash.tscn` + `Tests/run_all.gd` · headless scene node check | done; CI run 47881713628 passed |
| M00-T09 | Apply data-driven Splash styles, version text, and underline animation · PRD §17.3 · `UI/Splash.gd` + `Tests/run_all.gd` · headless node/style/animation checks | done; CI run 47893087137 passed |
| M00-T10 | Set Splash as main_scene and add FPS display · PRD §17.3, §20.1 · `project.godot`, `UI/Splash.gd`, `UI/Splash.tscn`, `Tests/run_all.gd` · headless main_scene/FPS node checks | **done locally**; CI push pending |

### M1 bounded tasks

| ID | Goal · PRD sections · files · pass check | Status |
|---|---|---|
| M01-T01 | Ship the Rajdhani Bold/SemiBold fonts and their OFL text · PRD §16.1, DEC-009 · `UI/Fonts/Rajdhani-Bold.ttf`, `UI/Fonts/Rajdhani-SemiBold.ttf`, `UI/Fonts/OFL.txt` (+ `Tests/run_all.gd`) · headless font-load check | done |
| M01-T02 | Build the HUD `Theme` from `hud_default.json` palette/fonts/outline · PRD §16.1, §17.2 · `UI/UiTheme.gd` + test · headless theme checks | done |
| M01-T04 | Fix `SafeArea` to report base-space insets from the display safe area · PRD §1.1, §16 · `Core/SafeArea.gd` + test · headless inset checks | done (ran before T03) |

| M01-T05 | Add the reusable HUD button widget (tap/hold, pressed scale, slide-off, haptics, icons) · PRD §9.3, §16.2 · `UI/HudButton.gd` + test · headless button checks | done |
| M01-T06 | Add the floating joystick (zone, deadzone response, knob return, sprint latch) · PRD §9.2, §16.2 · `UI/Joystick.gd` + test · headless joystick checks | done |
| M01-T07 | Assemble the HUD shell and touch routing (buttons first, then joystick/look zones) · PRD §9.2, §9.3, §16.2 · `UI/HudShell.tscn`, `UI/HudShell.gd` (+ test) · headless scene checks | done |
| M01-T08 | Simulate 2- and 3-finger touches; prove a button never steals the look finger · PRD §9.2, §20.1 M1 · `Tests/run_all.gd` · headless multi-touch checks | done |
| M01-T09 | HUD editor model: select/drag/snap 8 px/safe clamp/overlap detection/undo 20 · PRD §16.3 · `Core/HudLayout.gd` + test · headless editor-model checks | done |
| M01-T10 | HUD editor overlay UI: handles, size/opacity sliders, Reset/Undo/Save/Cancel/Test, 3 slots · PRD §16.3 · `UI/HudEditor.gd` + test · headless editor checks | done |
| M01-T11 | Temporary "HUD TEST" entry from the placeholder Main Menu so the phone can open the M1 shell · PRD §16.3, §20.1 M1 · `UI/MainMenu.tscn`, `UI/MainMenu.gd` (+ test) · CI APK + phone test | done (entry); phone test with the M1 APK |

---

## Changelog

### 2026-12-07 · M0-setup, CI brought to green-minus-tests
- Pushed to `github.com/abironfire1820/STRIKELINE` (branch `main`); the repository is **SHA-256**, so
  `actions/checkout` cannot fetch it — the workflow clones by branch name with the workflow token.
- Fixed, each confirmed by a CI run: export-template install path, runner's preinstalled Android SDK
  (`android-actions/setup-android@v3` fails there), export preset (`min/target` SDK cannot be overridden
  without a gradle build), `aapt2 dump badging` step.
- Verified from the built APK (run 47843900019, probe branch): package `com.strikeline.game`, version
  0.1.0/1, minSdk 24, targetSdk 35, `native-code: 'arm64-v8a'`, exactly 4 LAN permissions, 33.6 MB.
- At the original setup push, the test runner was missing; M00-T01 subsequently added it and CI run 47850432893 passed with artifact `Strikeline-v11`.
- The temporary probe branch used to validate export without tests was deleted afterwards.

### 2026-12-07 · PRD v1.1 (Teams CYAN/AMBER, one black-stealth operative)
- `Docs/PRD.md` → version 1.1: §7 replaced (7.1–7.10), new §0.1 (small-task rules for weaker models),
  D14/D15 added, §2.1 gains "more than one operative (P2)".
- Renamed Blue/Red → **CYAN (`team_a` `#2FD0FF`)** / **AMBER (`team_b` `#FFB020`)** in §13, §15.2, §15.3,
  §16.1, §16.2, §17.3 (training setup, room lobby), §20.1 M2/M3, §22.
- Kept **red** where it means warning/damage: `hp_low` health bar, damage arc (`hp_low`), red kill X,
  red ping dot, `reddot` sight, flesh puff, red crosshair option, red vignette under 25 HP.
- "Me / my kill" accents changed from `accent` `#FF8A1F` to `text` `#F4F6F8` (killfeed highlight,
  minimap arrow); `accent` stays menu decoration only.
- `Data/operatives.json` v2: one entry `OP01 "Shade"` with `glow_energy_by_state` and
  `glow_hue_min/max`; all skin/hair/scarf/jacket/mustache fields removed; suit QA targets kept (DEC-019).
- `Data/match.json`: `teams` is now an array of `{id,name,color}` with `team_a`/`team_b`.
- `Data/hud_default.json`: palette tokens `team_a`/`team_b` (DEC-020).
- `Docs/DECISIONS.md`: D14, D15, D16, DEC-019 … DEC-023; G14/G15 added to the gap table.
- `Characters/reference/`: the 4 user sheets are present; canonical-named copies made (originals untouched).
- Not started on purpose: any milestone code.

### 2026-12-07 · M0-setup (repository skeleton, no game code)
- Created the exact folder layout of PRD §5 (`Core`, `Data`, `Characters/{rig,anims,tex,mesh}`,
  `Weapons/{mesh,tex}`, `Player`, `Bots`, `Match`, `Net`, `World/{Maps,Props,navmesh}`, `UI`,
  `Audio/{sfx,ui,music,ambient}`, `FX`, `Tests`, `Tools`, `Docs`, `Preview`, `.github/workflows`).
- `project.godot`: Godot 4.5 features, `gl_compatibility`, 1280×720 base with `canvas_items`/`expand`,
  sensor-landscape, 60 physics ticks/s, gravity 20, physics layer names (world/hitboxes/player bodies).
- `export_presets.cfg`: Android, APK, arm64-v8a only, min 24 / target 34, immersive, the four LAN
  permissions and nothing else, export exclusions.
- `Audio/default_bus_layout.tres`: Master → SFX/UI/Music/Ambient.
- All nine `Data/*.json` files written from the PRD numbers: 17 weapons (with TTK targets), controls,
  bots (3 difficulties), match rules, HUD elements, audio (57 sound ids), network.
- Docs: `PRD.md` (copy), `DECISIONS.md` (decisions + the §22 gap table), `ASSETS.md` (slots + licence
  rules), `BUILD.md` (CI + phone-browser steps + local headless), `PERF.md`, `TASKS.md`.
- CI: `.github/workflows/android.yml` (SHA-512 pinned Godot and templates, asset check, tests, APK, 90 MB
  gate, artifacts) and `Tools/check_assets.py`.
- Verified: all nine data files parse; all 17 TTK values reproduce the PRD table within 0.02 s
  (after the two rounding rules DEC-005 and DEC-006); Godot 4.5 runs headless in the proot Ubuntu
  container; `TwoBoneIK3D` is absent (DEC-016).
- Not started on purpose: any GDScript, any scene, any asset.
| M01-T15 | Fix HUD editor drag on phone (GUI input path, filter in Test mode, no scene-change race) · PRD §16.3 · `UI/HudEditor.gd`, `UI/MainMenu.gd` + test · headless GUI-path checks | done |
| M01-T16 | Android back must step back, not quit the app · PRD §17.1 · `project.godot`, `UI/MainMenu.gd`, `UI/HudShell.gd` + test · headless notification checks | done |
| M01-T17 | Fix HUD editor drag on the phone (`ScreenDrag` in `_input`) · PRD §16.3 · `UI/HudEditor.gd` + test · headless touch-drag check | done |
| M01-T18 | Stable APK signing so updates install over the previous build · PRD §19.2 · CI workflow, `Docs/BUILD.md` · CI green + APK update test | done |

