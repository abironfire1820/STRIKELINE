# PRD: "STRIKELINE" — Offline LAN Team Deathmatch Shooter (Android)

Document version: 1.1 · Date: 2026-12-07 · Status: Approved for build
Working title: **STRIKELINE** (placeholder; change in `Data/game.json` only).

---

## 0. How the coding agent must use this document

1. This PRD is the single source of truth. If code, chat and PRD disagree, the PRD wins.
2. Every number in this document is a **required default**. Put every number in a data file under `res://Data/` (never hardcode). Names of data keys are given in each section.
3. Do not ask the user to decide something this PRD already decides. If a value is missing, choose the most conservative value, write it to `Docs/DECISIONS.md` (ID, date, reason) and continue.
4. Never invent assets. Never claim a visual result is correct without evidence. Evidence is a screenshot or a recorded frame sequence you produced, or the user's phone video. If you cannot produce evidence, write `NOT VERIFIED`.
5. Work in the milestones of section 20. After each milestone: run the tests, write the report in the format of section 20.3, then STOP and wait for the user's word "continue".
6. One task at a time. Do not refactor or "improve" anything outside the current milestone.
7. Any change that must be reverted must be reverted with git. Commit at the end of every milestone with the message `Mxx: <title>`.
8. Words: **MUST** = required, **SHOULD** = required unless impossible (then log a decision), **MAY** = optional, **P0** = release blocker, **P1** = needed for release but after P0 is green, **P2** = later.
9. Also follow section 0.1.

---

## 0.1 Rules for weaker or changing models (the user switches free models)

1. **Small tasks.** Every milestone is split into tasks in `Docs/TASKS.md`. One task = at most **2 files** created or edited (plus its test). Task format: `ID (e.g. M04-T03) · Goal (one sentence) · PRD sections to read · Files · Pass check (one command) · Status`.
2. **Read little.** Before a task, read only the PRD sections named in that task and `Docs/PROGRESS.md`. Do not reload the whole PRD.
3. **Pass check.** After a task, run its pass check. If it fails, fix it, at most **3 attempts**. Then STOP and report the exact error. Do not widen the scope.
4. **Progress file.** After every task, append 3 lines to `Docs/PROGRESS.md`: `done:` (what), `files:` (list), `next:` (the next task ID). A new or different model must be able to continue from `PROGRESS.md` and `TASKS.md` alone, without chat history. Commit after every task: `Mxx-Tyy: <title>`.
5. **Hard files** (`PlayerController.gd`, `CharacterVisual.gd`, `Net.gd`, `BotBrain.gd`): first commit a **skeleton** (class, exported variables, signals, every function signature with a one-line doc comment and `pass`), run the syntax check (`godot --headless --check-only --script <file>`; if unsupported, log it in `DECISIONS.md` and load the scene headless instead). Then fill **one function per task**.
6. **Never:** refactor outside the task · create files not named in the task · rename files or keys · guess a number (read it from `Data/`) · delete or weaken a test to make it pass · claim a visual result is correct without an image or video (write `NOT VERIFIED`) · add plugins or addons · use the network except the LAN · edit values in `Data/` without a `DECISIONS.md` entry · paste whole large files into the report.
7. **Model choice (for the user).** Hardest tasks (M4 locomotion, M5 weapons/IK, M11 LAN) should be run with the strongest model available. Data, UI, audio and docs tasks can use a weaker model.

---

## 1. Vision

A fast, good-looking, lightweight 3D third-person **Team Deathmatch** game for Android phones that two or more friends can play together over the same Wi-Fi or hotspot, with **no internet, no server, no PC, no account**. One phone creates a room, the others join. When fewer than 8 humans are present, bots fill the empty slots. The feel (buttons, HUD, lobby, weapons, sound) is inspired by popular battle-royale shooters, but **every asset, name, logo and layout is original**.

### 1.1 Success criteria (release gate)
| ID | Criterion | How measured |
|---|---|---|
| S1 | Cold start to main menu | ≤ 6 s on the reference phone |
| S2 | Frame rate in a 4v4 match | median ≥ 55 FPS, 1% low ≥ 30 FPS on the reference phone, quality "Medium" |
| S3 | APK size | ≤ 90 MB |
| S4 | RAM in match | ≤ 700 MB |
| S5 | Two phones on one hotspot play a full 10-minute match without a disconnect | manual test, 3 runs |
| S6 | No character shows T-pose, twisted limbs, floating feet or a gun that is not in the hands, in any stance, direction or action | video review by the user |
| S7 | Phone does not become hot enough to throttle in 10 minutes | FPS does not drop more than 15% from minute 1 to minute 10 |

**Reference phone (assumed, not confirmed): 4 GB RAM, Android 11+, a mid-range GPU of the Adreno 610 / Mali-G52 class.** The user has not told us the real phone. The agent MUST add an in-game "Device info" line on the Settings screen (model, RAM, GPU name, Android version) so the real phone can be recorded in `Docs/DECISIONS.md`.

---

## 2. Decisions already made (do not reopen)

| ID | Decision |
|---|---|
| D1 | Engine: **Godot 4.5**, language **GDScript**, renderer **gl_compatibility**. No C#, no Unity. |
| D2 | Platform: **Android only** (arm64-v8a only). Landscape, fullscreen, immersive. |
| D3 | Mode: **Team Deathmatch only**. 4 vs 4. |
| D4 | Camera: **Third-person only** (over-the-shoulder). First-person is out of scope. ADS uses a scope overlay, not a first-person camera. |
| D5 | Art style: **anime-cartoon stylish**, cel-shaded, outlined, low-poly. |
| D6 | UI language: **English only**. |
| D7 | Fully **offline**. No ads, no analytics, no in-app purchases, no network access except the local LAN. |
| D8 | LAN: one phone is the **host and authority**; Godot high-level multiplayer over ENet (UDP). No Node.js, no Termux, no PC. |
| D9 | Bots: **medium** skill by default (section 12). |
| D10 | Build: **GitHub Actions** produces the APK artifact. The player installs only the APK. |
| D11 | Legal: no PUBG/other-game assets, names, logos, sounds, maps or UI art. "PUBG-like" is only a description of the control feel. |
| D12 | Character skeleton: **one single Mixamo skeleton** for the character and for every animation, so no retargeting is needed (section 8.1). |
| D13 | No shadows from lights on Low/Medium quality; blob shadows instead (section 4). |
| D14 | Teams are CYAN (`team_a`, `#2FD0FF`) vs AMBER (`team_b`, `#FFB020`). Never use red/blue as team colors. |
| D15 | The only v1 character is OP01 'Shade', a black stealth suit with a full-face helmet; no skin, face or hair is shown. |

### 2.1 Out of scope for v1
Battle royale, vehicles, parachute, looting, inventory, voice chat, online/internet play, accounts, in-app purchases, clans, ranked mode, replays, first-person camera, destructible environment, weather, day/night, skins shop, tablets-specific UI, iOS, PC, more than one operative (P2).

---

## 3. Glossary and units

- Units: meters (m), seconds (s), degrees (°). Godot axes: +Y up, **−Z is forward**, +X is right.
- **ADS**: aim down sights (scope view). **TTK**: time to kill. **HUD**: on-screen interface in a match.
- **Operative**: a playable character skin. **Rig**: the skeleton. **Clip**: one animation.
- **Base resolution**: 1280×720 px with stretch mode `canvas_items`, aspect `expand`. All HUD pixel values below are in this base space.
- **dp-safe**: HUD must respect the Android display cutout and gesture-bar safe area (use `DisplayServer.get_display_safe_area()`).

---

## 4. Technical requirements

### 4.1 Stack
| Item | Value |
|---|---|
| Engine | Godot 4.5-stable, official build, GDScript only |
| Renderer | `gl_compatibility` (desktop + mobile) |
| Physics | Godot Physics 3D, `physics_ticks_per_second = 60` |
| Network | `ENetMultiplayerPeer` (host = server), UDP |
| Navigation | `NavigationServer3D` with a baked navmesh (bots) |
| Textures | ETC2/ASTC import on, VRAM compression on, mipmaps on, max 1024 px |
| Audio | OGG Vorbis, mono for 3D sounds, 44.1 kHz |
| Fonts | Rajdhani Bold and Rajdhani SemiBold (SIL Open Font License). The agent MUST verify the license text and record it in `Docs/ASSETS.md`. |
| CI | GitHub Actions, headless Godot export |

### 4.2 Rendering rules
- Cel shading: custom `ShaderMaterial` `toon_character.gdshader`: 3 light bands (thresholds 0.35 and 0.75), band colors multiply albedo by 0.62 / 0.85 / 1.00, rim light 0.15 strength with a 4 px-equivalent width, **no specular**.
- Outline: inverted-hull outline, mesh scale along normals 0.012 m, color `#0A0C10`, back-face culled front-face. Characters only. Weapons: outline 0.006 m. Map: no outline.
- Shadows: Low and Medium quality = blob shadow (a dark quad decal 0.9 m × 0.9 m under each character, alpha 0.35, follows the ground normal, fades by height 0–1.5 m). High quality = one directional light shadow, 1024 map, max distance 40 m, only on characters and weapons.
- Lights: exactly 1 `DirectionalLight3D` (energy 1.1, color `#FFF3DC`, direction (−0.5, −0.8, −0.3)). Ambient light color `#8FA6C4`, energy 0.55. No other lights. No `OmniLight3D` or `SpotLight3D` anywhere (muzzle flash is an unshaded sprite, not a light).
- Sky: `ProceduralSkyMaterial`, top `#7FAEE8`, horizon `#DCEBFA`, ground `#B8A57A`. Fog off.
- Anti-aliasing off. MSAA off. FXAA off. Render scale from quality setting.

### 4.3 Quality presets (`Settings.quality`)
| Preset | Render scale | FPS cap | Blob shadows | Directional shadow | Outline | Particle count |
|---|---|---|---|---|---|---|
| Low | 0.60 | 30 | yes | no | off | 50% |
| Medium (default) | 0.80 | 60 | yes | no | on | 100% |
| High | 1.00 | 60 | no | yes | on | 100% |

### 4.4 Performance budgets (hard limits, measured in a 4v4 match on the Dustline Yard map, Medium)
| Budget | Limit |
|---|---|
| Visible triangles | ≤ 130,000 |
| Draw calls | ≤ 150 |
| Materials in scene | ≤ 25 (characters share one material per operative, weapons share one atlas material) |
| Character mesh | ≤ 7,000 triangles, ≤ 65 bones, ≤ 4 bone influences per vertex, 1 mesh, 1 material (+1 outline pass) |
| Weapon mesh | ≤ 1,800 triangles each, 1 shared 512×512 atlas for all weapons |
| Character texture | one atlas, square, ≤ 1024×1024, per operative (one in v1) |
| Map textures | one 1024×1024 atlas + one 256×256 detail ground texture |
| Per-frame GDScript | no allocation inside `_process` or `_physics_process` (no `.keys()`, no new Arrays/Dictionaries/Vector3 arrays per frame; reuse) |
| Object pools | muzzle flashes (8), tracers (24), impact decals (32), impact particles (16), damage numbers (12), dropped magazines (8) |
| Bots' AI | each bot thinks at 10 Hz, staggered so that no more than 2 bots think in the same frame |
| Loading | match scene loads in ≤ 4 s |

---

## 5. Repository layout (create exactly this)

```
res://
  project.godot
  export_presets.cfg
  Core/        GameConfig.gd  Settings.gd  Events.gd  Audio.gd  Pool.gd  SafeArea.gd
  Data/        game.json  weapons.json  bots.json  match.json  operatives.json
               hud_default.json  audio.json  controls.json  network.json
  Characters/  Operative.tscn  CharacterVisual.gd  rig/  anims/  tex/  mesh/
  Weapons/     mesh/  tex/  WeaponView.gd  weapon_atlas.png
  Player/      PlayerController.gd  CameraRig.gd  PlayerInput.gd  Health.gd  Loadout.gd
  Bots/        BotBrain.gd  BotSensors.gd  BotCover.gd  BotMovement.gd
  Match/       MatchController.gd  SpawnManager.gd  Scoreboard.gd
  Net/         Lobby.gd  Discovery.gd  NetSession.gd  Snapshot.gd
  World/       Maps/DustlineYard.tscn  Props/  navmesh/
  UI/          Splash.tscn  MainMenu.tscn  RoomLobby.tscn  Loading.tscn
               HUD.tscn  HUDEditor.tscn  Results.tscn  Settings.tscn  Theme.tres
  Audio/       sfx/  ui/  music/  ambient/
  FX/          muzzle_flash.tscn  tracer.tscn  impact_*.tscn  blob_shadow.tscn
  Tests/       (headless tests, section 20)
  Tools/       (preview, profiling, export helpers)
  Docs/        PRD.md  ASSETS.md  DECISIONS.md  BUILD.md  TASKS.md  PERF.md
.github/workflows/android.yml
```
`Docs/ASSETS.md` MUST list every asset file with source URL, author, license, date downloaded, and the exact license text file path. No asset without a recorded license may be shipped; the CI build MUST fail if `ASSETS.md` is missing an entry for a file under `Audio/`, `Characters/`, `Weapons/` or `World/`.

---

## 6. Legal and originality rules

1. Weapon names, map names, UI icons, sound effects and character designs are original or CC0/CC-BY with recorded attribution.
2. Do not copy a real game's HUD artwork pixel for pixel. Layout *conventions* (joystick left, fire right, minimap top-left) are fine.
3. The default operative "Shade" is an original sci-fi stealth soldier made from the user's own approved reference images. It must not copy any film or comic character: no animal ears, no claws, no necklace, no logos, no text.
4. Real gun brand names and logos are forbidden.
5. The attribution screen (Settings → About → Credits) MUST list every CC-BY asset.

---

## 7. Character art specification

All operatives share **one base mesh and one skeleton**. **v1 ships exactly one operative: OP01 "Shade"** (OP02–OP08 are P2). The look is defined by the user's approved reference images in `Characters/reference/` (`front_team_a.png`, `back_team_a.png`, `front_team_b.png`, `back_team_b.png`; the user uploads them). The 3D model and its texture are produced by the user's image-to-3D tool. **The agent never repaints or redesigns the model.** Hex values below are QA targets (to compare against the real texture), not painting instructions. Pixel values assume the operative atlas of up to 1024×1024 px.

### 7.1 Body proportions (meters, T-pose, facing +Z in the source file, rotated to face −Z in game by `Operative.tscn`)
This is Table 7.1 of v1.0 with the v1.1 changes already applied:
| Measure | Value |
|---|---|
| Total height (sole to top of helmet shell) | 1.75 |
| Floor to hip joint | 0.92 |
| Hip joint to shoulder line | 0.50 |
| Neck length | 0.07 |
| Helmet height (chin guard to top of shell, crest excluded) | 0.26 |
| Helmet width | 0.21 |
| Shoulder width (acromion to acromion) | 0.40 |
| Chest depth | 0.22 |
| Waist width | 0.28 |
| Hip width | 0.33 |
| Upper arm / forearm / hand (wrist to middle fingertip) | 0.28 / 0.25 / 0.17 |
| Thigh / shin / ankle height | 0.43 / 0.42 / 0.08 |
| Foot length / width | 0.26 / 0.10 |
Body type: **slim athletic stealth build, about 7 heads tall, legs about 52% of the height, shoulders slightly broader than hips, light plates (not bulky), no exaggerated muscles.**
- The deleted v1.0 row is "Face width at cheekbones" (there is no face).
- The table is a **target**. At M3 the agent measures the real mesh with `validate_character.gd`, writes the measured values to `Docs/DECISIONS.md` as `D-ART-1`, and the pose tests of 8.7 use the measured values (±8%). The agent must not stretch the mesh to match the table. If total height differs by more than 8% it applies one uniform scale in `Operative.tscn` and logs it.

### 7.2 Triangle budget (total ≤ 7,000)
Helmet 1,300 · torso with plates 1,500 · arms with gauntlets 1,100 · hands (both) 900 · legs with plates 1,200 · boots 500 · shoulder pads and fins 250 · small parts (belt, pouches, back module) 250 = **7,000**.

### 7.3 Suit and colors (OP01 "Shade", QA targets)
| Part | Description and target hex |
|---|---|
| Bodysuit | matte black `#14161A`, very fine hex-pattern texture (invisible at game distance, flat is acceptable) |
| Armor plates | glossy black `#0B0C0F`; thin plates on shoulders, chest, forearms, thighs, knees, shins; not bulky |
| Helmet | full-face, angular, glossy black; narrow slanted visor slit; chin guard with vents; no ears, no animal shape |
| Glow lines | visor slit, thin circuit lines on chest, arms, legs, thin line on the boots. Texture is made in **Team A cyan `#2FD0FF`**; at runtime recolored per team (7.6) |
| Left shoulder (character's LEFT) | larger pad with **3 small solid black angular fins**, thin edge line only, not transparent, not glass |
| Right shoulder | smaller pad with one thin silver stripe `#B8BEC6` |
| Magazine pouches | two on the lower **left** chest, `#2B3038`, each 0.07 × 0.10 × 0.03 (the reload takes the new magazine from here) |
| Gloves | dark grey `#2A2E35` |
| Fingertip caps | dark grey metal `#5B6068`, blocky rounded |
| Belt | black, small round buckle `#5B6068`, no logo |
| Boots | black, thin team-colored line |
| Outline | `#0A0C10` (also change section 4.2: character outline color) |
There is **no visible skin, no face, no hair, no scarf, no jacket, no armband, no collar stripe**. The team is shown only by the glow color.

### 7.4 Head and visor (replaces "Face" and "Hair")
No face, no blinking. `CharacterVisual.set_expression(id)` keeps its name (API stability) but now drives the **glow energy** shader parameter `glow_energy`:
| id | Name | `glow_energy` | When |
|---|---|---|---|
| 0 | E0 normal | 1.0 | default |
| 1 | E1 firing | 1.6 | while firing and for 0.4 s after the last shot |
| 2 | E2 hurt | 2.4 (returns to the previous value after 0.15 s) | 0.15 s after taking damage |
| 3 | E3 dead | 0.15 | on death |
| 4 | E4 | unused (reserved) | — |
All values live in `Data/operatives.json` (`glow_energy_by_state`).

### 7.5 Hands and fingers (applies to every operative; replaces old 7.6)
- Five fingers per hand, each visibly modeled with 3 segments and a rounded tip, separated by small gaps. Visible lengths: thumb 0.060, index 0.070, middle 0.078, ring 0.072, little 0.058. Thickness at the base: index 0.016, middle 0.017, ring 0.016, little 0.014, thumb 0.019.
- The whole hand is covered by the dark grey glove; every fingertip has a blocky rounded metal cap. **No claws, no pointed tips, no nails, no skin.**
- Glove wrist cuff starts 0.03 above the wrist.
- Hand poses come only from animation. In the rest pose the fingers are slightly curled (about 15° at every joint).

### 7.6 Team color on the model (NEW)
- File `Characters/operative_team.gdshader`, parameters: `team_color` (Color), `glow_energy` (float, default 1.0).
- Glow detection inside the shader: convert the albedo to HSV; a pixel is "glow" if hue is within 170°–215°, saturation ≥ 0.45 and value ≥ 0.45. For glow pixels: `albedo = mix(albedo, team_color * value, 1.0)` and `emission = team_color * glow_energy`. All other pixels are unchanged.
- `Data/match.json` holds the team colors (Part E). `CharacterVisual.set_team_color(c)` only sets the shader parameter.
- If the real texture's glow hue is outside 170°–215°, the agent measures the real hue range, changes the numbers in `Data/operatives.json` (`glow_hue_min`, `glow_hue_max`) and logs `D-ART-2`. If the detection still fails (suit pixels turn colored, or glow pixels stay cyan), the agent writes `NOT VERIFIED` and asks the user for an alpha-mask texture. It does not guess.
- Evidence: `Preview/team_colors_front.png` and `Preview/team_colors_back.png` showing both teams side by side. The glow must be readable at 30 m on the user's phone video.

### 7.7 The operatives
`Data/operatives.json` has **one** entry in v1: `OP01`, name `Shade`. The operative-select UI shows that single card (the list control stays, so P2 can add more). Bots use the same operative. OP02–OP08 are P2 (idea: different trim and shoulder-stripe patterns; never use cyan or amber for them).

### 7.8 Display rules (replaces old 7.9)
- Allied operatives: a small name plate above the head (text white, outline `#0E1116`, size 14 px equivalent, distance scaled 40–100%), visible through walls up to 50 m, with a downward triangle in the **local team's color**.
- Enemy operatives: **no name plate, no wallhack**. They are readable only by their glow color (the other team's color).
- The local player's own character: normal rendering; when the camera is closer than 0.9 m to the head, fade the character to alpha 0.35.

### 7.9 Model acceptance checklist (`Tools/validate_character.gd` MUST check and print)
1. One MeshInstance3D, one material, ≤ 7,000 triangles.
2. 65 bones, names equal the Mixamo humanoid names. Godot may rename `mixamorig:` to `mixamorig_`: the code MUST find bones by a normalized name (strip everything up to and including the first `:` or `_` after `mixamorig`), once at load, and print the lookup table.
3. Height 1.75 ± 0.03 m (after the optional uniform scale of 7.1), feet on y = 0, facing as expected.
4. No vertex has more than 4 bone influences.
5. Texture is square, a power of two, **≤ 1024×1024**, import compression on.
6. In the T-pose, both upper arms are within 8° of the horizontal.
7. **Left/right (NEW):** the 3-fin shoulder and the magazine pouches are on the character's LEFT. In the source file (facing +Z) the character's left is **+X**. The script prints the x-sign of the bone `LeftShoulder`; the visual check is `Preview/validate_front.png` (front view with the text "LEFT" on the character's left). If rendering is impossible, write `NOT VERIFIED` and ask the user to confirm on the M3 video.
8. **Fingers (NEW):** each of the 10 finger chains (5 per hand) has at least 10 vertices with weight > 0.5. If not, stop and report; fallback is the Mixamo 25-bone "no fingers" rig, which needs a user decision.
9. **Team recolor (NEW):** 7.6 works for both teams (evidence images exist).
If any item fails, stop and report. If the user has not yet supplied the character files, build a placeholder named `PLACEHOLDER_do_not_ship` (a black capsule with a glowing visor box and the same `team_color` shader) so the game can be built, and report it in every milestone report.

### 7.10 Asset pipeline (v1.0 section 7.11, unchanged)
The user prepares the character with an image-to-3D tool, uploads it to Mixamo for auto-rigging, then downloads every clip of section 8.3 for that same character. Files go to `Characters/mesh/` (first download, with skin) and `Characters/anims/` (others, without skin). The agent MUST NOT download from Mixamo unless it demonstrably has the user's already-logged-in browser; it never asks for or stores a password and never works around a login or captcha. If it cannot download, it writes the checklist of missing files in `Docs/TASKS.md` and continues with the clips that exist. The agent first compares the imported mesh with the images in `Characters/reference/` and reports visible differences in the M3 report.

## 8. Rig and animation specification

### 8.1 Skeleton
One skeleton for the character and every clip (Decision D12). Clips are imported into one `AnimationLibrary` named `main`. Mixamo export settings: **FBX Binary, 30 fps, keyframe reduction none, Without Skin (except the first file), In Place ON for locomotion clips**. No clip may use root motion. If a clip's bone names differ from the mesh skeleton, the milestone fails: report instead of retargeting.

### 8.2 Playback rules
- Locomotion clips are played in place; playback speed scale = actual speed ÷ the clip's measured nominal speed, clamped to 0.8–1.25. `Tools/measure_clip_speed.gd` measures nominal speed (foot travel per cycle ÷ cycle time) and writes `Data/anim_speeds.json`.
- Crossfade: locomotion↔locomotion 0.15 s; stance change 0.20 s; fire overlay 0.08 s in, 0.15 s out; reload 0.12 s in, 0.15 s out.
- Body yaw follows the camera yaw at a maximum of 540°/s while moving, aiming or firing. While standing still and not aiming, the body does not turn until the camera yaw differs by more than 70°, then it turns at 360°/s until aligned (this uses the turn clip if present, else turns without a clip).
- Spine pitch: after animation, a `SkeletonModifier3D` adds the camera pitch (clamped −50° to +45°) to Spine, Spine1, Spine2 in the ratio 25% / 35% / 40%. The head gets no extra pitch. Never rotate the hips for aiming.
- Hips and legs always follow the locomotion clip. **No hip twisting and no reversed clips.** Moving backward plays the backward clip; sideways plays the strafe clip.

### 8.3 Required clips (file name → purpose). Mixamo search terms are approximate and **NOT VERIFIED**: the agent reports the exact Mixamo names the user used.
| File | Priority | Loop | Approx. length | Mixamo search hint | Used for |
|---|---|---|---|---|---|
| `rifle_idle` | P0 | yes | 2–4 s | Rifle Aiming Idle | standing, rifle ready |
| `rifle_walk_f/b/l/r` | P0 | yes | 0.9–1.2 s | Rifle Walk, Walking Backwards, Strafe | walk gait, 4 directions |
| `rifle_run_f/b/l/r` | P0 | yes | 0.6–0.8 s | Rifle Run, Run Backward, Strafe Run | jog gait and sprint (forward) |
| `crouch_idle` | P0 | yes | 2–4 s | Crouch Idle (rifle) | crouched, still |
| `crouch_walk_f/b/l/r` | P0 | yes | 0.9–1.2 s | Crouch Rifle Walk | crouched, 4 directions |
| `rifle_fire` | P0 | no | 0.2–0.4 s | Firing Rifle | upper-body fire overlay |
| `rifle_aim_hold` | P0 | yes | 1–2 s | Rifle Aiming / Standing Aim | upper-body ADS overlay |
| `rifle_reload` | P0 | no | 2–3 s | Reloading | reload overlay (section 8.5) |
| `jump_start`, `jump_loop`, `jump_land` | P0 | no/yes/no | 0.25 / 0.5 / 0.30 s | Rifle Jump | jump |
| `death_front`, `death_back`, `death_head` | P0 | no | 1.5–2.5 s | Death From The Front / Back / Headshot | death |
| `hit_chest` | P1 | no | 0.3–0.5 s | Hit Reaction | flinch overlay |
| `rifle_equip` | P1 | no | 0.35 s | Rifle Down To Aim | weapon swap |
| `prone_idle`, `prone_crawl_f` | P1 | yes | 2 s / 1.2 s | Prone Idle, Prone Forward | prone |
| `rifle_turn_l/r` | P2 | no | 0.5 s | Rifle Turn | turn in place |
| `pistol_*` set | P2 | — | — | Pistol Idle/Walk/Run/Reload/Shoot | dedicated pistol hold |
All P0 clips MUST exist before milestone M4 is accepted. Missing P1 clips: the feature stays hidden (a constant in `Data/game.json`: `prone_enabled`, `hit_flinch_enabled`, `equip_clip_enabled`).

### 8.4 Animation tree structure
`AnimationTree` with `AnimationNodeBlendTree` root:
1. **Base layer** (full body): a `StateMachine` with states `Stand`, `Crouch`, `Prone(P1)`, `Air`, `Dead`.
   - `Stand` and `Crouch` each contain a `BlendSpace2D` (parameter: `Vector2(strafe, forward)` in the character's local space, each axis −1..1). Points: idle (0,0); F (0,1); B (0,−1); L (−1,0); R (1,0); the diagonals are produced by the triangulation of the 4 points + centre. `Stand` has two spaces, `walk` and `run`, blended by a `Blend2` with parameter `gait` (0 = walk, 1 = run) which is smoothed over 0.2 s. Sprint is the `run` space with the speed scale for sprint (≤ 1.25) and the aim overlay weight 0.
   - `Air`: sequence start → loop → land.
2. **Upper-body overlay:** a `Blend2` with the filter ON for the bones Spine, Spine1, Spine2, Neck, Head, both Shoulders, Arms, ForeArms, Hands and all finger bones. Input B comes from a one-shot node set that plays `rifle_aim_hold` (ADS), `rifle_fire` (a one-shot per shot), `rifle_reload`, `rifle_equip`, `hit_chest`. Overlay weight smoothing: 0.08 s in, 0.15 s out.
3. **Procedural modifiers** (after the tree): `AimPitchModifier` (8.2), `LeftHandIK` (8.6), recoil kick (11.6).
Writing the tree: `CharacterVisual.gd` exposes exactly these methods: `set_move(local_dir: Vector2, speed: float)`, `set_stance(stance: StringName)`, `set_aim_pitch(deg: float)`, `set_ads(on: bool)`, `play_fire()`, `play_reload(reload_time: float, weapon: StringName)`, `cancel_reload()`, `play_jump()`, `play_death(hit_dir: Vector3, headshot: bool)`, `set_expression(id: int)`, `set_team_color(c: Color)`, `set_weapon(id: StringName)`. No other script touches the AnimationTree or Skeleton3D. `set_expression(id)` drives the glow energy of 7.4; `set_team_color(c)` only sets the shader parameter of 7.6.

### 8.5 Reload (body, hands, rifle, magazine). Rifle class with a 2.3 s reload. Times scale with the weapon's `reload_time` (clip scale = clip length ÷ reload_time, clamped 0.7–1.6; events below are fractions).
| Time (fraction) | Right hand | Left hand | Rifle | Torso / head / legs | Event |
|---|---|---|---|---|---|
| 0.00–0.09 (0.00–0.20 s) | stays on grip | releases the foregrip (IK weight 1→0 over 0.1 s) | stock leaves the shoulder, muzzle drops to 30° below the aim line, held at chest height | torso leans forward 4°; knees +5° bend; head pitches down 15° toward the rifle; feet do not move | `reload_start` |
| 0.09–0.24 (0.20–0.55 s) | tilts the rifle 20° toward the left so the magazine well faces down-left | slides to the magazine, fingers wrap the magazine body | stays at chest | head keeps looking at the rifle | — |
| 0.24–0.37 (0.55–0.85 s) | holds firm | thumb/finger presses the release, pulls the empty magazine out downward 0.25 m | the empty magazine leaves the magwell | torso stays | `mag_release` → spawn the dropped magazine prop falling from the magwell |
| 0.37–0.54 (0.85–1.25 s) | holds firm | goes to the left chest pouch, takes the new magazine (the magazine prop appears in the hand at the pouch) | chest height, steady | head pitches up 5° to check the surroundings for 0.1 s, then back down | `mag_from_pouch` → show hand magazine prop |
| 0.54–0.67 (1.25–1.55 s) | holds firm | pushes the new magazine into the well, short upward push | a 0.01 m upward nudge on insert | torso leans forward +1° more | `mag_in` (sound) |
| 0.67–0.80 (1.55–1.85 s) | holds firm | gives the magazine a quick tug, then (only if the magazine was **empty**: +0.4 s) pulls the charging handle back and releases it | — | — | `bolt_release` (empty reload only; adds 0.4 s to the total, which the weapon data accounts for: `reload_empty`) |
| 0.80–1.00 (1.85–2.30 s) | raises with the rifle | returns to the foregrip (IK weight 0→1 over 0.1 s) | stock returns into the shoulder, muzzle back on the aim line | torso returns to the stance's rest, head to level | `reload_complete` → ammo is applied |
Rules: movement speed during reload is ×0.85; sprint does not cancel the reload but the sprint pose is not shown (reload overlay has priority); weapon swap, death and ADS-toggle off do **not** cancel in a way that loses ammo (swap cancels the reload, ammo unchanged); jump does not cancel it. **The reload is cancelled only by weapon swap or death.** The ammo counts change only at `reload_complete`. The shotgun reloads one shell per loop of 0.55 s (event `shell_in` each loop) and can be interrupted by firing (after the current shell) — loops until the magazine is full. The bolt-action rifle reloads the whole magazine in `reload_time`, and the bolt cycle after each shot is a separate 1.3 s `bolt_cycle` event with the overlay.
- Reload of pistol class (hold_style `pistol`): same sequence, the pistol held at chest, the magazine in the left pouch is the same, total 1.5 s.
- The dropped magazine prop: a pooled mesh (same atlas, 0.03 × 0.10 × 0.14), falls under gravity for 0.35 s with a random tumble, fades over 0.15 s. No physics body.

### 8.6 Gun attachment and the left hand
- Socket: `BoneAttachment3D` named `RightHandSocket` on the right hand bone. Every weapon scene has marker nodes `Grip` (origin), `Foregrip`, `Muzzle`, `MagWell`, `Eject`, `Sight`.
- Per-weapon fields `grip_offset` (Vector3) and `grip_rot` (Vector3, degrees) in `weapons.json` place `Grip` on the socket. The agent MUST tune these with `Tools/weapon_preview.gd`, which renders each weapon at 4 camera angles (front, side, back, top) with the character in `rifle_idle`.
- Acceptance: while holding, distance from the right-hand palm centre to `Grip` ≤ 0.03; distance from the left-hand palm centre to `Foregrip` ≤ 0.03; muzzle direction within 5° of the camera aim direction at idle; the stock touches the right shoulder pocket (stock butt within 0.04 of the right clavicle).
- Left-hand IK: use `TwoBoneIK3D` if it exists in Godot 4.5; otherwise a custom `SkeletonModifier3D` two-bone solver. Root: left upper arm, mid: forearm, tip: left hand. Target: `Foregrip`. Elbow pole: a point 0.25 below and 0.20 to the left of the elbow's rest position. IK weight 1.0 while holding the weapon, 0 during the reload from 0.09 to 0.80 of the reload time (smooth 0.1 s).
- The finger bones of the left hand curl around the foregrip with fixed per-weapon finger curl values (`left_finger_curl`, default 55°), and the right-hand fingers curl around the grip (`right_finger_curl`, default 50°), the index finger of the right hand is straight along the trigger guard while not firing and bent 30° while firing.

### 8.7 Stance pose targets (acceptance numbers, measured by `Tools/pose_report.gd` at the idle frame)
| Stance | Hip joint height | Visor centre height | Torso lean forward | Knee bend | Feet apart (heel centres) |
|---|---|---|---|---|---|
| Stand | 0.92 ± 0.04 | 1.62 ± 0.05 | 4° ± 3° | 8° ± 4° | 0.30 ± 0.05 |
| Crouch | 0.62 ± 0.05 | 1.20 ± 0.06 | 12° ± 4° | 100° ± 10° | 0.35 ± 0.06 |
| Prone (P1) | 0.20 ± 0.05 | 0.35 ± 0.07 | body flat, chest 0.20 ± 0.05 above ground | legs straight | 0.25 ± 0.06 |
| ADS (stand) | as Stand | head tilted 8° toward the rifle | torso turned 25° toward the target | as Stand | as Stand |
| Sprint | 0.90 ± 0.05 | 1.55 ± 0.06 | 15° ± 4° | run cycle | — |
ADS time (idle to full ADS): from the weapon's `ads_time` (section 11).

### 8.8 Death and respawn presentation
- Death clip chosen by: headshot → `death_head`; else if the damage came from within ±100° of behind the character → `death_back`; else `death_front`. The body stays on its last frame for 3.0 s, then dissolves over 0.5 s (shader `dissolve` threshold animation, color edge `#FF8A1F`). The weapon drops with the body (it is part of the visual and fades with it).
- The killer's name appears in a killfeed entry and a "KILLED BY <name>" banner (section 16). After the dissolve the death camera (section 10.5) ends and the respawn countdown starts (section 13).
- No ragdoll in v1.

### 8.9 Visual verification tools (REQUIRED)
1. `Tools/clip_gallery.tscn`: plays each clip for 2.0 s and saves 4 PNGs (front, left, back, 3/4 view) at 960×540 to `Preview/clips/<clip>_<angle>.png`. If rendering is impossible in the agent's environment (e.g. no GPU), say so, try software rendering (Xvfb + `--rendering-driver opengl3`), and if that is also impossible mark every visual item `NOT VERIFIED`, and ask the user for a phone video.
2. `Tools/pose_report.gd`: prints the metrics of section 8.7 and the checks below for every clip.
3. Checks (each is a test failure): T-pose detector (both upper arms within 15° of horizontal while the clip is not meant to be T-pose); any bone with local rotation more than 140° away from its rest rotation; minimum foot height below −0.03 m or above 0.06 m during stand/crouch locomotion (floating or sinking); the rifle's right-hand and left-hand distances (8.6); the hand-magazine prop visible only between `mag_from_pouch` and `mag_in`.

---

## 9. Movement and input

### 9.1 Body and physics (`Data/controls.json`)
| Key | Value |
|---|---|
| `capsule_radius` | 0.35 m |
| `capsule_height_stand / crouch / prone` | 1.75 / 1.20 / 0.50 m (prone is P1) |
| `gravity` | 20.0 m/s² |
| `jump_velocity` | 6.0 m/s (jump height 0.90 m) |
| `jump_cooldown` | 0.6 s; `coyote_time` 0.10 s; `jump_buffer` 0.12 s |
| `walk_speed` | 2.4 m/s (stick magnitude ≤ 0.5) |
| `jog_speed` | 4.2 m/s (stick magnitude > 0.5; this is the default gait) |
| `sprint_speed` | 6.4 m/s |
| `crouch_speed` | 2.3 m/s (scaled by stick magnitude 0.5–1.0) |
| `prone_speed` | 1.1 m/s (P1) |
| `ads_speed_mult` | 0.60 (all stances) |
| `reload_speed_mult` | 0.85 |
| `ground_accel / decel` | 25 / 30 m/s² |
| `air_control` | 0.35 (fraction of ground accel) |
| `max_slope_deg` | 40; `step_height` 0.35 m (stairs and low ledges) |
| `fall_damage` | none in v1 |
Speed priority when several apply: take the minimum. Stance transitions: stand→crouch 0.20 s, crouch→stand 0.25 s (blocked if a ceiling is lower than 1.75 m above), crouch→prone 0.35 s (P1), prone→crouch 0.40 s. Collision capsule height changes smoothly with the stance and the camera height follows (section 10).

### 9.2 Joystick
- Left joystick: base ring radius 75 px, knob radius 34 px (at 1280×720). Dead zone 0.12; response `out = ((m − 0.12) / 0.88) ^ 1.15`. Joystick is "floating within its zone": it appears where the first touch lands inside the left zone (x from 0 to 40% of the screen width, y from 35% to 100%); the settings option "Fixed joystick" locks it to the default position. Knob returns in 0.08 s.
- Push the stick beyond 0.92 of the ring radius while not crouched to latch sprint ("auto-sprint", option on by default); release the stick to unlatch.
- Look: dragging in the right zone (x from 40% to 100% of the screen width, excluding button areas) rotates the camera. Sensitivity base 0.18°/px for yaw and 0.14°/px for pitch, multiplied by the Settings sensitivity (0.3–2.0, default 1.0); scope sensitivity multipliers: iron 0.72, red dot 0.64, 2× 0.56, 3× 0.50, 4× 0.44, 6× 0.38, 8× 0.32. Invert-Y option (off). Pitch limits −70° (down) to +60° (up). No smoothing except a 1-frame low-pass 0.35.
- Priority: a touch that starts on a button belongs to that button even if the button lies inside the joystick or look zone; otherwise the zones decide.
- Multi-touch: each finger is bound to the control where it started; a finger that slides off a button keeps that button pressed until released, except look-drag fingers, which never trigger buttons.

### 9.3 Buttons (names are exact; positions are in section 16)
| Button | Behaviour |
|---|---|
| FIRE (right, large) | hold = automatic fire, tap = semi-auto shot; bursts follow the weapon mode; fires only when the weapon is raised |
| FIRE-LEFT (small, left side) | same as FIRE, for the left thumb; option on by default |
| ADS (scope icon) | tap = toggle ADS; if "Hold to ADS" is on in Settings, hold = ADS |
| RELOAD | starts a reload when magazine < size and reserve > 0; no effect while reloading |
| JUMP | jump |
| CROUCH | tap = toggle crouch (stand↔crouch) |
| PRONE (P1) | tap = toggle prone, hidden when `prone_enabled` is false |
| SPRINT | toggle run latch; highlights when ON; moving forward uses sprint; releasing the stick resets it (when auto-sprint is on) |
| SWAP (weapon icon) | tap = swap primary↔secondary; cancels reload; takes 0.35 s |
| GRENADE | P1; throw a frag grenade (section 11.9) |
| SHOULDER | swap the camera shoulder left↔right; 0.25 s tween |
| SETTINGS, SCOREBOARD | pause-less overlays; the game keeps running (it is a LAN game) |
Tap = press and release within 0.3 s and 12 px. A button's pressed state: scale 0.92, opacity 1.0 (idle opacity from settings, default 0.55). Haptics: 15 ms on press, 25 ms on fire (can be disabled).

### 9.4 Fire rules (per weapon, `weapons.json`)
- A shot happens only when: alive, not reloading, weapon raise ≥ 0.9 (see 9.5), magazine > 0, fire timer elapsed, not sprinting (firing cancels sprint and the sprint latch).
- Magazine empty: pressing FIRE auto-starts a reload after 0.15 s and plays a dry-click sound once.
- ADS and fire together: allowed. Sprint and ADS together: ADS cancels the sprint.
### 9.5 Weapon raise state
`raise` ∈ [0,1]. It rises to 1 over 0.15 s when FIRE or ADS is pressed (over `ads_time` for ADS), and falls to 0 after 1.5 s without firing or ADS. At `raise` < 0.9, FIRE is queued and the shot is released when `raise` reaches 0.9 (queue holds up to 0.25 s). The raise value drives the upper-body overlay weight (section 8.4). In `rifle_idle` the rifle is already in the "ready" pose (stock at the shoulder, muzzle at the aim line), so no hand swap is visible.

### 9.6 Aim assist (option "Aim assist", default ON)
- Cone 4° around the crosshair, range 60 m, only to enemy hitboxes with a clear line of sight from the **camera** to the **same point that the assist pulls toward**. If that point is blocked by anything on collision layer 1, there is no assist. No assist when the target is behind cover, no pull before the player moves the look stick, strength 0.25 (fraction of the angular error corrected per second at 60 FPS), never snaps. Disabled in the first 0.3 s after opening a scope. A unit test MUST assert: a target behind a wall produces zero assist.

---

## 10. Camera

### 10.1 Rig
`CameraRig` is a `Node3D` at the player's shoulder pivot, with a `Camera3D` child on a spring-arm-like raycast.
| Key | Value |
|---|---|
| Pivot height stand / crouch / prone | 1.55 / 1.05 / 0.45 m above the feet (tween 0.20 s) |
| Camera offset (right shoulder) | x +0.55, distance behind the pivot 2.40 m |
| Camera offset while ADS (non-scope) | x +0.35, distance 1.2 m, `ads_time` tween |
| FOV | 70° default; sprint +6° (tween 0.25 s); ADS FOV by sight (section 10.3) |
| Near plane | 0.08 m; far plane 250 m |
| Collision | raycast from the pivot to the desired camera position with a sphere radius 0.20; the camera stops at the hit minus 0.15 m; minimum distance 0.60 m; return speed 6 m/s |
| Shoulder swap | x offset mirrored, 0.25 s ease |
The character MUST NOT block the crosshair: the crosshair always points at the screen centre, the camera offset puts the character on the left side of the screen at 22–32% of the width in the idle stand pose (acceptance: the character's centre of mass projects between x = 0.28 and 0.40 of the screen width).

### 10.2 Camera feel
- Landing bob: when landing from a fall > 0.5 m, drop the camera 0.05 m and recover in 0.2 s.
- Sprint bob: vertical 0.015 m at the step frequency, only while sprinting. Off when the "Reduce motion" option is on.
- Recoil kick: see 11.6. Shake on damage: 0.05° random for 0.15 s. No screen shake from explosions beyond 0.6° for 0.3 s.

### 10.3 ADS and scopes
Sights available: `iron` (FOV 55°), `reddot` (50°), `2x` (40°), `3x` (30°), `4x` (22°), `6x` (14°), `8x` (10°). In v1 each weapon has **one fixed sight** (field `sight`). Scope overlay: a black frame with a circular window of radius 38% of the screen height, centred; reticle lines `#0E1116` 2 px; red-dot reticle `#FF3B30` 6 px for `reddot`; the HUD joystick and buttons remain visible and dimmed to 0.35 opacity. The character is hidden while the scope overlay is on (so the body cannot block the view). The muzzle flash in ADS is reduced to 25% scale and 40% opacity, and its light-sprite is hidden for scopes ≥ 2×. Scope entry never changes the crosshair direction: the camera yaw and pitch at the moment of opening are the same as before.

### 10.4 Over-the-shoulder aiming point
Ray from the camera centre forward, max 300 m, on layers 1 (world) and 2 (hitboxes of enemies and teammates). The hit point (or the 300 m point) is the **aim point**. The muzzle ray goes from the `Muzzle` marker to the aim point; if it hits anything earlier (layer 1/2) that is the real impact. This guarantees the bullet cannot pass through a wall that is between the muzzle and the target.

### 10.5 Death camera
When the local player dies, the camera orbits the dead body slowly (yaw 15°/s, distance 3.0 m, height 1.6 m) for the 3.0 s of the dissolve, then switches to a "spectate teammate" view, which follows the nearest living teammate with the standard rig until the respawn timer ends (if no teammate is alive, it follows the killer). The HUD shows the respawn countdown.

---

## 11. Weapons and combat

### 11.1 Original weapon roster (17 weapons; original names, real-world archetypes only)
Fields: `dmg` damage per bullet; `rpm`; `mag`; `reserve` (spare ammo at spawn); `reload` / `reload_empty` seconds; `fall0` / `fall1` range where damage starts to fall off and where it reaches the minimum (min = 55% of dmg, 40% for shotguns' pellets); `head` headshot multiplier; `ads` time to ADS (s); `spread_hip` / `spread_ads` base cone half-angle (°); `rv` / `rh` recoil per shot, vertical and horizontal (°); `mv` movement multiplier while holding; `mode`.
| # | Name | Class | mode | dmg | rpm | mag | reserve | reload | reload_empty | fall0 | fall1 | head | ads | spread_hip | spread_ads | rv | rh | mv | sight |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | Sparrow P | pistol | semi | 22 | 400 | 12 | 60 | 1.5 | 1.5 | 20 | 50 | 2.0 | 0.12 | 2.4 | 0.9 | 1.1 | 0.30 | 1.00 | iron |
| 2 | Hornet M | pistol | auto | 14 | 700 | 20 | 80 | 1.7 | 1.7 | 15 | 40 | 1.9 | 0.12 | 3.0 | 1.2 | 0.9 | 0.45 | 1.00 | iron |
| 3 | Magnum 357 | pistol | semi | 55 | 120 | 6 | 36 | 2.4 | 2.4 | 25 | 60 | 2.2 | 0.15 | 2.0 | 0.6 | 3.4 | 0.50 | 0.98 | iron |
| 4 | Wasp 9 | smg | auto | 17 | 900 | 25 | 100 | 1.9 | 2.2 | 15 | 45 | 1.8 | 0.14 | 3.2 | 1.4 | 0.55 | 0.30 | 0.97 | reddot |
| 5 | Viper K | smg | auto | 19 | 750 | 30 | 120 | 2.0 | 2.3 | 18 | 50 | 1.8 | 0.15 | 2.9 | 1.2 | 0.60 | 0.28 | 0.96 | reddot |
| 6 | Jackal 45 | smg | auto | 24 | 650 | 25 | 100 | 2.1 | 2.4 | 20 | 55 | 1.8 | 0.15 | 2.8 | 1.1 | 0.75 | 0.32 | 0.95 | reddot |
| 7 | Kestrel AR | ar | auto | 28 | 600 | 30 | 120 | 2.3 | 2.7 | 35 | 80 | 2.1 | 0.18 | 2.6 | 0.9 | 0.85 | 0.34 | 0.93 | reddot |
| 8 | Falcon 7 | ar | auto | 36 | 450 | 30 | 90 | 2.5 | 2.9 | 40 | 90 | 2.1 | 0.20 | 2.8 | 0.8 | 1.20 | 0.40 | 0.91 | 3x |
| 9 | Raven C | ar | auto | 26 | 660 | 30 | 120 | 2.2 | 2.6 | 30 | 70 | 2.1 | 0.17 | 2.5 | 1.0 | 0.80 | 0.30 | 0.94 | reddot |
| 10 | Condor B | ar | burst3 | 30 | 750 | 30 | 90 | 2.4 | 2.8 | 40 | 90 | 2.1 | 0.19 | 2.2 | 0.7 | 1.00 | 0.25 | 0.93 | 2x |
| 11 | Bison LMG | lmg | auto | 27 | 650 | 75 | 150 | 4.2 | 4.8 | 40 | 90 | 2.0 | 0.28 | 3.4 | 1.3 | 0.90 | 0.45 | 0.85 | 3x |
| 12 | Lynx DMR | dmr | semi | 52 | 240 | 15 | 60 | 2.6 | 3.0 | 60 | 130 | 2.3 | 0.26 | 3.0 | 0.4 | 1.60 | 0.20 | 0.90 | 4x |
| 13 | Osprey SLR | dmr | semi | 60 | 210 | 10 | 50 | 2.8 | 3.2 | 70 | 150 | 2.3 | 0.28 | 3.2 | 0.4 | 1.90 | 0.22 | 0.90 | 4x |
| 14 | Harrier SR | sniper | bolt | 95 | 45 | 5 | 30 | 3.2 | 3.2 | 120 | 250 | 2.5 | 0.35 | 4.0 | 0.1 | 3.5 | 0.15 | 0.85 | 8x |
| 15 | Boar 12 | shotgun | pump | 9 ×9 | 70 | 6 | 36 | 0.55 per shell | 0.55 per shell | 8 | 25 | 1.5 | 0.20 | 4.5 | 3.2 | 4.0 | 0.60 | 0.92 | iron |
| 16 | Badger S | shotgun | semi | 9 ×7 | 200 | 5 | 35 | 0.55 per shell | 0.55 per shell | 8 | 22 | 1.5 | 0.20 | 4.8 | 3.5 | 3.0 | 0.60 | 0.92 | iron |
| 17 | Mole DB | shotgun | double | 10 ×8 | 120 | 2 | 24 | 1.8 | 1.8 | 8 | 20 | 1.5 | 0.20 | 5.0 | 3.8 | 5.0 | 0.80 | 0.92 | iron |
Notes: `9 ×9` = damage per pellet × pellet count. Pellet spread uses the `spread_*` cone with a uniform random point in the cone per pellet. Burst3: three shots at 750 rpm, then 0.12 s lockout. Pump: 0.85 s pump cycle between shots (event `pump`). Bolt: 1.3 s bolt cycle (event `bolt_cycle`).
Hold style: `pistol` for #1–3, `long` for all others. Default loadout: primary **Kestrel AR**, secondary **Sparrow P**, 2 grenades (P1).
Damage multipliers by hitbox: head `head` (above), chest 1.0, stomach 1.0, upper arms 0.75, forearms/hands 0.70, thighs 0.75, shins/feet 0.65. Falloff: linear between `fall0` and `fall1`. Maximum rounds on a magazine with a chambered round: ignore (no +1).
TTK is defined as the time from the first to the last bullet needed to kill 100 health with every bullet hitting the body at the optimal range (hits needed = ceil(100 ÷ damage per shot, pellets summed); time = (hits − 1) × the shot interval; for burst3 the 0.12 s lockout counts; pump and bolt weapons use their cycle time). Design targets with the numbers above: Wasp 9 0.33 s, Viper K 0.40 s, Jackal 45 0.37 s, Kestrel AR 0.30 s, Falcon 7 0.27 s, Raven C 0.27 s, Condor B 0.28 s, Bison LMG 0.28 s, Lynx DMR 0.25 s, Osprey SLR 0.29 s, Sparrow P 0.60 s, Hornet M 0.60 s, Magnum 357 0.50 s, Boar 12 0.86 s, Badger S 0.30 s, Mole DB 0.50 s, Harrier SR 1.33 s (a headshot kills in one bullet: 95 × 2.5 = 237). A unit test MUST compute the TTK of every weapon to 0.01 s from the data file, assert it matches this list within 0.02 s, and write the table to `Docs/PERF.md`. A weapon with TTK < 0.25 s, or > 1.2 s (the sniper is exempt from the upper bound), is a balance defect to be reported, not silently fixed.

### 11.2 Weapon art
Each weapon is one mesh ≤ 1,800 triangles from a shared 512×512 weapon atlas, cel-shaded with the outline of 0.006 m. Colors: metal `#5B6068`, dark metal `#2B3038`, polymer `#1F2329`, wood-tone accents (only on #8, #13) `#7A4A2A`, orange tip marker `#FF8A1F` on the muzzle brake of every weapon (a design signature), laser or light: none. Markers per 8.6. Dimensions (length in meters, grip to muzzle tip): pistols 0.22; SMGs 0.45; ARs 0.85; LMG 1.05; DMRs 1.10; Harrier SR 1.25; shotguns 0.95. **No real-world brand text.** If no 3D weapon models are provided, the agent builds primitive placeholders named `PLACEHOLDER_*` and reports it.

### 11.3 Shooting algorithm (server side, authoritative)
1. Client sends fire input with the aim yaw, pitch and a sequence number.
2. The server recomputes the camera ray from the player's server-side pivot, finds the aim point (10.4), applies the spread (11.5) and recoil (11.6) from its own state, then the muzzle ray.
3. The first hit on layer 1/2 determines the result; a hitbox hit applies the damage with the multipliers and falloff, sends `hit_confirm(attacker, victim, damage, headshot)` to the attacker and `damage_taken(direction, amount)` to the victim, and replicates the tracer and the impact to all peers.
4. A kill is registered when health ≤ 0: `kill(attacker, victim, weapon, headshot)` goes to everyone.
5. Friendly fire: **off** (no damage to teammates; bullets pass through allies' hitboxes).
Hit registration uses **no lag compensation in v1** (LAN latency is assumed under 40 ms); the attacker sees a hit marker only after the server confirms (typically < 40 ms).

### 11.4 Hitboxes (per character, layer 2)
Head: sphere r 0.12 at the head bone, +0.03 up. Chest: capsule r 0.20, height 0.38 on Spine2. Stomach: capsule r 0.17, height 0.25 on Spine. Pelvis: box 0.28×0.20×0.20 on Hips. Upper arms and forearms: capsules r 0.07 / 0.06 on the corresponding bones. Thighs / shins: capsules r 0.10 / 0.08. Hitboxes follow the bones every physics frame (one `BoneAttachment3D` each). Crouch and prone move them with the bones automatically.

### 11.5 Spread
Current spread = base (hip or ADS, blended by the ADS progress) × stance factor (stand 1.0, crouch 0.75, prone 0.55) × movement factor (still 1.0, walking 1.3, jogging 1.7, sprint: no firing, jumping 2.5) + bloom (adds 0.18° per shot, capped at 2.5°; decays at 4.0°/s after 0.10 s without firing). The crosshair on the HUD matches the current spread.

### 11.6 Recoil
Camera recoil: each shot adds `rv` degrees of pitch up and a random ±`rh` degrees of yaw. The recoil recovers 60% of its accumulated vertical offset at 8°/s after 0.15 s without firing (the rest stays, which is how the player "pulls down"). A pattern: the first 4 shots of an automatic weapon have a vertical gain 1.0, 1.0, 1.1, 1.15; yaw sign is random for shots 1–2 and then trends in the sign of shot 2. Stance multipliers: crouch 0.72, prone 0.45, ADS 0.80. **Visual kick** on the character: the upper body spine pitches up 1.5° (rifle) / 2.5° (pistol) / 3° (shotgun) per shot and recovers in 0.12 s; the rifle moves 0.015 m back along its axis and recovers in 0.08 s. The visual kick is purely cosmetic and never changes the aim.

### 11.7 Muzzle flash, tracer, impact, shell
- Muzzle flash: an unshaded billboard sprite pair (a star shape `#FFD36B` core `#FFFFFF`), 0.20 m wide, lifetime 0.04 s, random roll; pooled; no light.
- Tracer: a stretched quad 0.012 × 1.4 m, `#FFE2A0`, alpha 0.8, moves at 220 m/s from the muzzle to the impact, shown for every 2nd shot of an automatic weapon and every shot of other weapons; pooled (24).
- Impact: a pooled decal 0.10 m (concrete `#3A3A38`, dirt `#5A4A32`, metal `#2B3038` with a spark particle burst of 6 particles, flesh: a small red `#C0392B` puff of 4 particles, no gore), lifetime 6 s fade 1 s, max 32.
- Shell casing: a pooled tiny mesh (0.006×0.03) ejected from `Eject` with a random velocity, 0.8 s life, no physics body; only on High quality.
- Hit marker: a white X at the crosshair for 0.15 s; red X for a kill, 0.25 s; headshot adds a yellow ring.

### 11.8 Health
Max health 100. Regeneration: starts 6.0 s after the last damage, 8 HP/s, stops on damage. No armor in v1 (P2). No health pickups in v1. Ammo crates: 6 on the map (section 15); standing within 1.2 m refills reserve ammo of the held weapons to their full `reserve` once every 20 s per player (a 1.0 s hold with a progress ring), plays `ammo_refill` sound.

### 11.9 Grenade (P1)
Frag: throw speed 14 m/s at 35° up from the aim, fuse 2.5 s, radius 5.0 m, damage 120 at the centre falling linearly to 20 at the edge, needs line of sight (a ray from the explosion to the chest bone, blocked by layer 1). 2 per life. Cooldown 1.0 s. Visual: a small `#4A5A3A` sphere, with an orange `#FF8A1F` ring on the pin. Sound `grenade_throw`, `grenade_bounce`, `grenade_explode`. Friendly fire off, self-damage on at 50%.

### 11.10 Weapon data file
`Data/weapons.json` holds every field of 11.1 plus `grip_offset`, `grip_rot`, `left_finger_curl`, `right_finger_curl`, `hold_style`, `sight`, `sfx_fire`, `sfx_reload`, `mesh`, `muzzle_offset`, `icon`, `visual_kick`. A test MUST load every weapon, fire it in a headless scene against a dummy for 5 seconds, and assert the number of bullets, the damage, the reload time and the final ammo.

---

## 12. Bots (medium skill by default)

### 12.1 Rules
Bots use the same character, weapons, hitboxes, speeds, spread, recoil, reload times and health as humans. **Bots do not cheat**: no wallhack, no perfect aim, no extra health, no knowledge of enemy positions except by sight, hearing, or a teammate callout. Bots run only on the host and are replicated as players with `is_bot = true`.

### 12.2 Difficulty parameters (`Data/bots.json`; default `medium`)
| Parameter | easy | **medium** | hard |
|---|---|---|---|
| `reaction_time` (s, before the first shot after becoming aware) | 0.80 ± 0.15 | **0.45 ± 0.10** | 0.25 ± 0.06 |
| `spot_time_near` (s of continuous visibility under 30 m) | 0.60 | **0.35** | 0.20 |
| `spot_time_far` (30–70 m) | 1.20 | **0.70** | 0.40 |
| `aim_sigma_base` (°) | 1.40 | **0.55** | 0.30 |
| `aim_sigma_per_m` (°/m) | 0.030 | **0.0175** | 0.010 |
| `aim_turn_speed` (°/s) | 90 | **140** | 220 |
| `burst_len` (shots, automatic weapons) | 3–6 | **4–9** | 6–14 |
| `burst_pause` (s) | 0.45–0.90 | **0.25–0.60** | 0.12–0.35 |
| `fov` (°) | 100 | **110** | 120 |
| `sight_range` (m) | 50 | **70** | 90 |
| `hear_gunshot` (m) | 30 | **45** | 60 |
| `hear_sprint_step` (m) | 6 | **12** | 18 |
| `memory` (s of last known position) | 3 | **4** | 6 |
| `cover_use` (0..1 probability to use cover when hurt or reloading) | 0.4 | **0.8** | 0.95 |
Effective aim error at distance d: `sigma(d) = aim_sigma_base + aim_sigma_per_m × d` (degrees, Gaussian, applied to yaw and pitch independently). The bot's aim point lags toward the target at `aim_turn_speed`.
**Calibration test (REQUIRED):** a bot with Kestrel AR firing bursts at a stationary standing dummy at 20 m must hit the body hitboxes 30–45% of shots over 2,000 shots at `medium` (including weapon spread and recoil). If it is outside the band, tune `aim_sigma_base` only and write the final value to `DECISIONS.md`.
Medium is also validated by the match test (12.6).

### 12.3 Senses
- Vision: every 0.1 s, if an enemy is inside the FOV cone and `sight_range`, cast rays from the bot's eye (1.60 m stand, 1.15 m crouch) to the enemy's head and chest bones; visible if either ray reaches the bone without hitting layer 1. A visible enemy accumulates "awareness time" at 1 s/s; when it reaches `spot_time_near`/`spot_time_far` the bot becomes aware. Awareness decays at 2 s/s when not visible.
- Hearing: an unsuppressed gunshot within `hear_gunshot` m, or a sprinting player's footstep within `hear_sprint_step` m, gives the bot a "noise" memory with the position (error radius 4 m) for `memory` seconds.
- Memory: the last known position of each enemy for `memory` seconds. After that the bot forgets.
- Callouts: when a bot becomes aware, teammate bots within 30 m receive the position as a noise memory (delay 0.6 s).

### 12.4 Behaviour state machine (one `BotBrain.gd`, think rate 10 Hz, staggered)
| State | Entered when | What it does | Leaves when |
|---|---|---|---|
| `Advance` | spawned, or no enemy known | moves along the navmesh toward the map centre or the nearest noise memory; sprints when no enemy is known (6.4 m/s); keeps near allies (within 18 m of the nearest ally if possible) | enemy aware → `Engage`; noise → `Investigate` |
| `Investigate` | noise memory | walks (jog) to the noise position, stops 10 m before it, crouches, looks around for 3 s | sight → `Engage`; timeout → `Advance` |
| `Engage` | aware of an enemy | faces the enemy, jogs or strafes (alternate left/right every 0.8–1.6 s), fires per 12.5, closes to the weapon's preferred range | health < 60 or reloading or 2+ enemies aware → `TakeCover` (with probability `cover_use`); lost sight 4 s → `Search` |
| `TakeCover` | see above | goes to the best cover point (12.5), crouches, waits 1.5–4.0 s (reloads here if needed) | wait over and health ≥ 60 → `Peek`; health < 30 → `Retreat` |
| `Peek` | from cover | stands or leans out for 1.2–2.5 s, fires, returns | enemy lost → `Search`; hurt → `TakeCover` |
| `Retreat` | health < 30 | goes to a cover point on the far side from the last known enemy; heals (regen) until health ≥ 70 | health ≥ 70 → `Advance` |
| `Search` | lost sight | walks to the last known position, crouches, waits 3 s, scans ±60° | enemy aware → `Engage`; 6 s → `Advance` |
| `Reload` | magazine empty or < 30% and no enemy aware | reloads at once; if an enemy is aware and visible, finish moving to cover first (if `cover_use`), then reload | reload done |
| `Dead` | health ≤ 0 | plays death, waits for respawn | respawn → `Advance` |
Weapon-based rules: shotgun bots close to ≤ 15 m before firing; sniper bots hold a cover point with a ≥ 40 m view and fire single shots; SMG bots engage within 35 m; AR/DMR within the weapon's `fall1`.

### 12.5 Cover points
`Tools/bake_cover.gd` generates `World/navmesh/cover_points.json` from the map: sample navmesh points within 0.8 m of a static obstacle whose height ≥ 1.0 m; record the point, the obstacle normal (the direction the cover protects from), and a "peek direction" (left/right). Score at runtime: +30 if not visible from the last known enemy position; +20 minus distance-to-bot/2 (cap at 0); +15 if distance to the enemy 8–40 m; −40 if within 5 m of another bot's reserved cover; choose the best, reserve it. Re-evaluate every 1.0 s.

### 12.6 Match test for bots
A headless 4v4 all-bot match of 600 simulated seconds MUST complete without a crash or stuck state, with: both teams scoring 12–35 kills, no bot stationary for more than 12 s while alive and not in cover/search, no bot walking into a wall for more than 3 s, and the average kill distance between 8 and 45 m. The test prints the numbers.

### 12.7 Bot loadouts and names
Primary (weights): AR 40%, SMG 30%, DMR 10%, shotgun 10%, sniper 5%, LMG 5%; secondary always Sparrow P. Names: Ziko, Mira, Tano, Rhea, Juno, Kabir, Lena, Omar, Sera, Dax, Nila, Rex, Tia, Arlo, Veda, Bruno (no duplicates in one match). Bots use operatives OP02–OP08 at random.

### 12.8 Training mode
Offline, 1 human + 3 bot teammates vs 4 bots, same rules and map as the LAN match, difficulty selector (Easy / Medium / Hard, default **Medium**), kill limit and time as `match.json`. No network is opened in training mode. P1: a separate "Practice Range" scene (static targets at 10/25/50/100 m) reached from the main menu.

---

## 13. Match rules (`Data/match.json`)

| Key | Value |
|---|---|
| `team_size` | 4 (Cyan vs Amber) |
| `kill_limit` | 40 team kills |
| `time_limit` | 600 s |
| `countdown` | 5 s (players frozen but can look around) |
| `overtime_max` | 60 s (if tied at the time limit, the next kill wins; if still tied after 60 s the match is a draw) |
| `respawn_time` | 4.0 s |
| `spawn_protection` | 2.5 s (ends early if the player fires; the character shimmers with a `#FFFFFF` rim at 40% alpha) |
| `friendly_fire` | false |
| `end_freeze` | 3.0 s |
| `results_time` | 15 s (then back to the room lobby automatically; buttons allow it sooner) |

### 13.1 Phases
`Lobby → Loading → Countdown (5 s) → Live → Ending (3 s freeze, banner VICTORY / DEFEAT / DRAW) → Results (scoreboard) → Lobby`. The host is the authority for every transition and sends `phase_changed(phase, server_time)`.

### 13.2 Spawning
Spawn points: 8 per team (section 15.2). Selection: from the team's 8 points discard any point within 12 m of a living enemy or visible to a living enemy within 30 m; score the rest by `min(distance to the nearest living enemy, 60) + 0.25 × min(distance to the nearest living ally, 20)`; pick randomly among the best 3; if no point is left, pick the one with the largest enemy distance. The character spawns facing toward the map centre. Initial loadout: the player's chosen loadout, full magazines, reserve ammo as in 11.1, health 100.

### 13.3 Scoring and stats
Team score = team kills. Personal points (for MVP): kill 100, headshot kill +25, assist 40 (damage ≥ 50 on the victim within 5 s before the kill, not the killer), death 0. Stats per player: K, D, A, headshots, damage, accuracy (hits ÷ shots), points. MVP = the highest points in the winning team (in a draw, the highest overall).

### 13.4 Killfeed and banners
- Killfeed (top-right, under the settings icon): `[Killer name][weapon icon][headshot icon if any][Victim name]`; allies in the local team's color, enemies in the other team's color; max 4 rows, newest on top, each row 5 s, fade 0.4 s; the local player's kills are highlighted with a `text` outline.
- Center banners (over the crosshair area, y = 28% of the height): "ENEMY DOWN" when you kill (0.8 s), "KILLED BY <name>" for 3 s when you die (with the weapon name), "FIRST BLOOD" on the first kill of the match (1.5 s), "MATCH POINT" when a team reaches 35 kills (once, 1.5 s), "30 SECONDS LEFT" (once, 1.5 s).
- Streak counters: at 3 kills in 10 s "TRIPLE KILL" (1.2 s), at 5 without dying "RAMPAGE" (1.5 s).

### 13.5 Scoreboard
Hold or tap the SCOREBOARD button: two team columns, 4 rows each, columns Name, K, D, A, HS, Ping (humans) or "BOT". The local player's row has a `#FF8A1F` left bar. The top shows the team scores and the time.

---

## 14. Networking (LAN)

### 14.1 Architecture
Host-authoritative. The host phone runs the full simulation (players, bots, hits, match rules) and acts as peer 1; clients send inputs and render the replicated state. Godot high-level multiplayer with `ENetMultiplayerPeer`. No dedicated server, no relay, no internet. Decision D8.
| Item | Value |
|---|---|
| Discovery port (UDP) | 47777 |
| Game port (UDP, ENet) | 47778 |
| Max clients | 7 (plus the host = 8 players) |
| Channels | 0 reliable ordered (events), 1 unreliable ordered (snapshots), 2 unreliable (inputs) |
| Version string | `Data/game.json` → `net_version` (integer, start at 1); a mismatch is refused with "Version mismatch: host X, you Y" |

### 14.2 Discovery
- The host broadcasts a JSON packet every 1.0 s to `255.255.255.255:47777` and to the `/24` broadcast address of each local IPv4 interface (for example `192.168.43.255`): `{"g":"STRIKELINE","v":1,"room":"<room name>","host":"<player name>","ip":"<host IPv4>","port":47778,"n":<players>,"max":8,"state":"lobby|live"}`.
- Clients bind `PacketPeerUDP` on 47777 with broadcast enabled and list every room heard in the last 4.0 s. The list row shows: room name, host name, players `n/8`, status, and a green/yellow/red signal dot after a ping probe. A room with a different `v` is shown greyed with the text "Incompatible".
- Manual join: a text field accepts an IPv4 address; the field is pre-filled with `<local IP prefix>.1` (hotspot hosts commonly use `192.168.43.1`; **NOT VERIFIED** on the user's phone). The Join button connects to port 47778.
- If no room is found within 6 s, show the hint: "No rooms found. Put all phones on the same hotspot or Wi-Fi, or join by IP."
- Android may filter incoming broadcast packets on some devices, and some hotspots isolate clients. The agent MUST test and report; the manual IP join is the guaranteed fallback. If the broadcast receive needs a `MulticastLock`, the agent writes a small Android plugin (P1) and reports it.
- Required Android permissions: `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `CHANGE_WIFI_MULTICAST_STATE`. No other permission may be requested (no location, no camera, no microphone, no storage).

### 14.3 Room lobby sync (reliable)
Team select (Cyan/Amber, max 4 each), operative select (OP01 only in v1; the list control stays), loadout (primary, secondary), ready state, "Fill with bots" toggle (host, default ON), room name (host), the Start button (host, enabled when at least 1 human on each side or bots fill: the host alone may start a match against bots). When a human joins a team that has bots, a bot of that team leaves.

### 14.4 In-match replication
- Server physics tick 60 Hz. Snapshots 20 Hz on channel 1. Client input 30 Hz on channel 2.
- Input packet (≈ 12 bytes): sequence (uint16), move x/y (int8 each, −127..127), yaw (uint16, 0–65535 → 0–360°), pitch (int16, ×100 → degrees), buttons bitmask (uint16: fire, ads, reload, jump, crouch, prone, sprint, swap, grenade).
- Snapshot per player (≈ 24 bytes): id (uint8), x and z (int16, 0.01 m units relative to the map centre, range ±327 m), y (int16, 0.01 m, offset +10 m), yaw (uint16), pitch (int16), local move direction (2 × int8) and speed (uint8, 0.05 m/s units), stance (2 bits), flags (reloading, ads, firing, grounded, dead, protected), weapon id (uint8), health (uint8), the owner also receives the magazine and reserve ammo (2 × uint8).
- Target bandwidth: ≤ 12 KB/s downstream per client, ≤ 3 KB/s upstream.
- Own player: client-side prediction with server reconciliation (replay the unacknowledged inputs); correction: if the error ≤ 0.35 m blend over 0.15 s, otherwise snap.
- Remote players: interpolate with a 100 ms buffer; extrapolate for at most 200 ms (then freeze).
- Events on channel 0: `fire(shooter, weapon, muzzle_pos, dir_seed)`, `hit_confirm`, `damage_taken`, `kill`, `respawn`, `phase_changed`, `score`, `ammo_refill`, `grenade_*`, `bot_added/removed`.
- Match time: the host's time; clients keep an offset estimate smoothed over 2 s.
- Ping: ENet round-trip time, shown on the scoreboard; colors green < 40 ms, yellow 40–89 ms, red ≥ 90 ms.

### 14.5 Disconnect and rejoin
- A client that drops: after 1.0 s a bot takes the slot; the human may rejoin within 30 s from the same device (a random `device_id` stored in `user://device_id`) and reclaims the slot with its score and stats; the bot is removed.
- The host leaves: all clients show "The host left the match" and go to the main menu after 3 s.
- Pause/background: if a client's app goes to the background for more than 10 s it is disconnected as above.
- A client that cannot connect within 5 s shows "Could not join. Check the Wi-Fi and the IP." with a Retry button.

### 14.6 Network tests (REQUIRED)
1. Loopback test: one host process and one client process on the same machine (headless), 30 s of a live match, asserting that the client's player states match the host's within 0.05 m after interpolation and that no event is lost.
2. Simulated link test using a network simulator (`Tools/net_sim.gd`: 40 ms ± 20 ms jitter, 3% loss on channel 1 and 2): the match runs 60 s without a desync (no snap larger than 1.0 m, no stuck player).
3. The agent writes a **two-phone manual test script** in `Docs/TASKS.md` (the user runs it): host creates a room, the second phone discovers it, joins, picks a team, starts, plays 10 minutes, one phone leaves and rejoins.

---

## 15. Map: "Dustline Yard"

### 15.1 Concept
An abandoned desert industrial yard: two team bases at the north and south ends, a large warehouse in the middle, a tower on the west, a ruined building on the east, container rows and low cover between. Three lanes (west, centre, east) with different ranges. It is mirror-symmetric about the x axis (north↔south) so both teams are fair. Size 140 × 100 m (x from −70 to +70, z from −50 to +50). Cyan base (`team_a`) at **north (−z)**, Amber base (`team_b`) at **south (+z)**.

### 15.2 Spawn points (8 per team, facing the map centre)
Cyan (`team_a`): `(x, 0, z)` with x ∈ {−14, −10, −6, −2, 2, 6, 10, 14} and z alternating −44, −40, −44, −40, −44, −40, −44, −40, yaw facing +z. Amber (`team_b`): the same with z → −z (+44, +40, …), facing −z. The base yard is bordered by the perimeter wall behind and sandbag walls in front (15.3, S1–S4), so no spawn point is visible from the opposite base.

### 15.3 Objects (center x, z; size w × d × h in meters; y rests on the ground)
| ID | Object | Position (x, z) | Size w×d×h | Notes |
|---|---|---|---|---|
| W1 | Warehouse | (0, 0) | 30 × 18 × 8 | walls 0.4 thick; 4 doors: N wall at x = ±8, S wall at x = ±8, each 3.5 wide × 3.2 high; E and W walls have shooting slits 0.8 wide × 0.6 high at y 1.6 every 6 m; roof flat |
| W1m | Mezzanine catwalk inside W1 | along the N and S inner walls | 26 × 2 × 0.2, top at 3.0 | rails 1.0 high; stairs 1.2 wide at the W end of each catwalk (6 steps of 0.5 rise) |
| W1c | Warehouse crates | (−6,−3), (−6,−1.6), (5,3), (5,1.6), (0,0) | 1.2 cubes (the centre one 2.4 × 1.2 × 1.2) | cover inside |
| T1 | West tower | (−42, 0) | 8 × 8 × 9 | roof platform at 6.0 with a 1.0 m parapet; external stairs along the S wall (width 1.4, 12 steps of 0.5); inner room 3 m high with 1 door on the E side and 2 slits |
| R1 | East ruined building | (42, 0) | 10 × 8 × 5 | the walls are broken to 1.2 m in places (partial cover); two intact corner pillars 1.0 × 1.0 × 5 |
| K1–K4 | Containers, cyan half (`team_a`) | (−24,−22), (−10,−22), (10,−22), (24,−22) | 12 × 2.4 × 2.6 each | K2 and K3 have a second container stacked (not accessible) |
| K5–K8 | Containers, amber half (`team_b`) | (−24, 22), (−10, 22), (10, 22), (24, 22) | same | mirror |
| B1–B10 | Concrete barriers | z = −12: x ∈ {−24, −12, 12, 24}; z = +12: the same; plus (−36, ±6) and (36, ±6) | 2.4 × 0.8 × 1.0 | crouch cover |
| V1–V4 | Wrecked cars | (−30, 12), (30, −12), (−18, −32), (18, 32) | 4.2 × 1.8 × 1.5 | placed at 15° yaw |
| S1–S4 | Base sandbag walls | (−8, −36), (8, −36), (−8, 36), (8, 36) | 3.0 × 0.6 × 1.0 | |
| D1–D2 | Dunes | (−50, −25), (50, 25) | radius 12, height 1.5 | gentle slope under 12° |
| P1–P6 | Ammo crates | (−28, −30), (28, −30), (−28, 30), (28, 30), (−13, 0), (13, 0) | 0.8 × 0.5 × 0.5 | a small orange `#FF8A1F` stripe on the lid |
| Q1–Q8 | Barrel clusters (3 barrels r 0.3, h 0.9) | (−20, 0), (20, 0), (−34, −14), (34, 14), (−34, 14), (34, −14), (0, −26), (0, 26) | — | |
| F1–F2 | Team banners | (0, −48) cyan, (0, 48) amber | 0.1 × 0.1 × 4 poles with a 1.5 × 1.0 flag | color per team |
| PW | Perimeter wall | the border rectangle | 4.0 high, 0.6 thick | an invisible collision to height 20 m behind it |
Lanes: West lane x −60 to −25 (tower, dune, cars); Centre lane x −15 to +15 (warehouse, barriers); East lane x +25 to +60 (ruined building). Longest sightline: diagonal ≈ 120 m; sniper positions: T1 roof, W1 mezzanine.

### 15.4 Colors and materials (a single atlas, flat colors with a 6% noise overlay)
Ground `#B8A57A`; ground detail near objects `#A8956A`; concrete `#9A9A94`; warehouse wall `#8E8A80` with a stripe `#C8A02F` at y = 1.0 (0.3 high); roof `#4B4F55`; perimeter wall `#A39F96`, top cap `#7E7A72`; containers rust `#A5472F`, teal `#2F6F73`, yellow `#C8A02F`, grey-blue `#566A7D` (rotate the colors across K1–K8); wood crates `#8A6A3F`; barrels `#B03A2E` and `#2F6F73`; sandbags `#B8A88A`; cars `#6B6F76` and `#7A4A2A` (rusted, no glass); cyan banner `#2FD0FF`, amber banner `#FFB020`.

### 15.5 Technical
- Visual meshes: boxes and simple extrusions only, ≤ 60,000 triangles total, merged per material where possible (`MeshInstance3D` count ≤ 120), one atlas material for all of them.
- Collision: boxes only (convex), except ramps and stairs (convex wedges); no trimesh collision. Layers: 1 world, 2 hitboxes, 3 player bodies.
- Navmesh: baked with agent radius 0.35, agent height 1.75, max slope 40°, step height 0.35, cell size 0.25; the mezzanine and tower roof are connected with the stairs.
- Occlusion/culling: frustum culling only; `visibility_range_end` 160 m for small props (barrels, crates).
- Ambient: wind loop (section 18). No dynamic objects other than characters.
- The map file also stores `spawn_points_team_a`, `spawn_points_team_b`, `ammo_crates`, `cover_points` as data nodes read by the code.
- A map test MUST check: no spawn point inside a collider, every spawn point connected to every other by the navmesh, every ammo crate reachable, all stairs walkable by the player capsule (no stuck), no gap in the perimeter wall.

---

## 16. In-match HUD (base 1280×720, all positions are element centres unless stated; every element is anchored to the nearest screen edge and offset by the safe area)

### 16.1 Palette and type
| Token | Hex | Use |
|---|---|---|
| `ink` | `#0E1116` | panels (alpha 55%), outlines |
| `navy` | `#1B2A41` | secondary button fill |
| `accent` | `#FF8A1F` | primary accent, highlights |
| `fire` | `#E8742A` | FIRE button fill |
| `team_a` | `#2FD0FF` | Cyan team |
| `team_b` | `#FFB020` | Amber team |
| `hp_good / hp_mid / hp_low` | `#3DDC84` / `#FFC531` / `#FF3B30` | health bar |
| `text` | `#F4F6F8` | main text |
| `muted` | `#9AA4B2` | secondary text |
Fonts: Rajdhani Bold (numbers, titles), Rajdhani SemiBold (labels). Text always has a 2 px outline in `ink` at 80% alpha. Minimum text size 14 px (base space). Minimum touch target 44 × 44 px. The two team colors are the only team indicator in the HUD.

### 16.2 Element table
| Element | Position (centre) | Size | Detail |
|---|---|---|---|
| Joystick | (170, 560) | ring Ø 150, knob Ø 68 | ring `text` at alpha 35%, 2 px; knob `text` at alpha 70%; floating within its zone (9.2) |
| FIRE | (1150, 520) | Ø 120 | fill `fire`, bullet icon `text`; idle alpha 55%, pressed alpha 100% and scale 0.92 |
| ADS | (1030, 420) | Ø 84 | fill `navy` alpha 85%, scope icon `text`, ring `#7FD1FF` 3 px while ADS is on |
| JUMP | (1190, 380) | Ø 72 | fill `navy`, up-arrow icon |
| RELOAD | (1020, 600) | Ø 72 | fill `navy`, circular-arrow icon; shows a progress ring `accent` while reloading |
| CROUCH | (910, 640) | Ø 72 | fill `navy`, crouching icon; ring `accent` when crouched |
| PRONE (P1) | (910, 540) | Ø 72 | fill `navy`, prone icon; hidden when prone is disabled |
| SPRINT | (340, 560) | Ø 64 | fill `navy`, running icon; ring `hp_good` when the latch is ON |
| FIRE-LEFT | (130, 400) | Ø 84 | same look as FIRE at 85% scale |
| SHOULDER | (240, 400) | Ø 48 | fill `navy`, two-arrows icon |
| GRENADE (P1) | (1100, 290) | Ø 64 | fill `navy`, grenade icon, count badge |
| Minimap | (118, 118) | Ø 170 | border `text` 2 px alpha 70%; fill `ink` alpha 55%; radius 60 m; rotates with the camera (setting); local player: a `text` arrow; allies: dots Ø 8 in the local team's color; enemies: dots Ø 8 in the other team's color, shown **only for 1.5 s after they fire** an unsuppressed shot; ammo crates: small orange squares |
| Score panel | (640, 34) | 300 × 44 | `team_a` score left (Ø 28 px, `team_a`), time centre `MM:SS` (22 px, `text`; turns `hp_low` in the last 30 s), `team_b` score right (`team_b`); below it small `muted` text "FIRST TO 40" |
| Ping text | (640, 66) | 12 px | LAN only, color by the ping scale (14.4) |
| Settings icon | (1232, 40) | 48 × 48 | gear icon |
| Scoreboard icon | (1176, 40) | 48 × 48 | list icon |
| Killfeed | right-aligned, starts at y = 84, x right edge 1256 | row height 26, max 4 rows | section 13.4 |
| Weapon bar | (640, 632) | two slots 150 × 48 each, gap 8 | slot: weapon name (14 px) + mode text; the held slot has an `accent` border 2 px; tapping a slot swaps |
| Health bar | (640, 676) | 360 × 14 | 10 segments of 36 × 14 with a 2 px gap (so the visible width is 342); color by health (`hp_good` ≥ 50, `hp_mid` 25–49, `hp_low` < 25); number to its left (20 px); on damage a white ghost segment shrinks over 0.4 s; below 25 health: a red vignette pulse (alpha 0.25 at 1.2 Hz) |
| Ammo readout | (640, 580) | font 28 px | `30` in `text` and `/ 120` in `muted`; the magazine number turns `hp_low` at ≤ 30% of the magazine; "RELOADING" text (14 px, `accent`) at (640, 556); each weapon-bar slot also shows its own `mag/reserve` in 12 px `muted` |
| Crosshair | (640, 360) | 4 arms 8 px long, 2 px thick, 1 px `ink` outline, centre dot 2 px | the gap = the current spread in pixels (min 6 px); style options cross/dot/circle; colors white, green `#3DDC84`, cyan `#7FD1FF`, yellow `#FFC531`, red `#FF3B30`, orange `#FF8A1F`; turns red when over an enemy hitbox |
| Damage indicator | around the crosshair, radius 120 px | arc 40° wide | `hp_low` at 80% alpha, points to the damage source, fades in 0.8 s |
| Banners | (640, 202) | 32 px text | section 13.4 |
| Death banner | (640, 260) | 40 px | "KILLED BY <name>" + weapon name + the respawn timer ring |
| Spawn protection | below the crosshair (640, 420) | 14 px | "PROTECTED" with a shrinking bar |
| FPS counter | (40, 232) | 12 px | optional, off by default |
| Teammate markers | in the world | — | triangle in the local team's color + name (7.8) |
Overlap rule: the default layout above has no overlapping touch areas. The HUD editor must warn if a control overlaps another.

### 16.3 HUD editor (P0 basic, P1 full)
- Open: Settings → HUD → "Edit layout", only. A long press on the settings icon during a match does nothing (to avoid accidents).
- The editor shows the live HUD over a dimmed static background. Tap a control to select it (a `accent` 2 px outline with 4 corner handles). Drag to move (snap to an 8 px grid, can be turned off). A slider per selected control: size 70–150% (step 5%) and opacity 20–100% (step 5%).
- Buttons: Reset (restores `hud_default.json`), Undo (last 20 actions), Save, Cancel, Test (hides the outlines and lets the user press the controls).
- The overlap warning draws a `hp_low` outline on both controls; saving is allowed with a confirm dialog.
- Controls cannot be dragged outside the safe area.
- Three layout slots (A, B, C), the active one is used in matches. Storage: `user://hud_layout.json` with `{"version":1,"active":"A","slots":{"A":{"FIRE":{"x":1150,"y":520,"scale":1.0,"alpha":0.55},…}}}`. An unknown version resets to default and shows a toast "HUD layout was reset".

---

## 17. Screens and flow

### 17.1 Flow
`Splash (1.5 s) → Main menu → { Training setup → Loading → Match | LAN menu → { Host → Room lobby | Join → Room lobby } → Loading → Match → Results → Room lobby | Loadout | Settings }`. Back button (Android back) goes one step back; in the match it opens the "Leave match?" dialog (Leave / Stay). Transitions: fade 0.25 s.

### 17.2 Common widgets
- Primary button 280 × 64, radius 10, fill `fire`, text `ink` (Rajdhani Bold 24). Secondary 240 × 52, fill `navy` alpha 85%, border 2 px `accent`, text `text` (20). Disabled: alpha 40%. Pressed: scale 0.96 and 12% darker, sound `ui_click`. Toggle switches 56 × 28, on = `accent`.
- Toast: a bottom-centre panel 360 × 40, 2.0 s, fade 0.3 s.
- Dialog: 460 × 220 panel centred, `ink` alpha 92%, border 2 px `accent`, two buttons.

### 17.3 Screens
1. **Splash:** `ink` background, the text "STRIKELINE" (Rajdhani Bold 72, `text`) with a 6 px `accent` underline growing left to right in 0.8 s; version text bottom centre (`muted`, 14). No third-party logos.
2. **Main menu:** background vertical gradient `#0E1116` → `#1B2A41`, diagonal 6 px stripes in `accent` at 5% alpha every 48 px. Left column (x 80): title (Rajdhani Bold 64), then buttons PLAY LAN, TRAINING, LOADOUT, SETTINGS, EXIT (primary for PLAY LAN, secondary for the rest, vertical gap 16). Right half: a 3D showcase of the selected operative in `rifle_idle` on a round platform (Ø 1.6 m, `#2B3038`), a rim light, drag horizontally to turn (yaw only), below it the operative name and a CYAN / AMBER team-colour switch that recolours the glow. Top-right: the profile name (tap to edit: 2–16 characters of A–Z a–z 0–9 space and underscore; default `Player` + 4 digits). Bottom-left: version.
3. **Training setup:** difficulty selector (Easy / Medium / Hard, default Medium), team selector (CYAN / AMBER), Start. Shows "Offline — no network is used".
4. **LAN menu:** two cards "HOST ROOM" and "JOIN ROOM" (each 380 × 260). Host: room name field (default `<name>'s Room`), Create. Join: the discovered rooms list (rows 64 high: room, host, `n/8`, status, ping dot), Refresh (auto every 1 s), manual IP field + Join, the hint text of 14.2.
5. **Room lobby:** top bar: room name and, for the host, "Your IP: x.x.x.x" (a copy button). Two columns CYAN (left) / AMBER (right), each 4 slot cards 260 × 64: operative icon, name, "BOT" tag or "READY" check; below each column a "JOIN CYAN" / "JOIN AMBER" button. Bottom row: loadout summary (tap = Loadout screen), READY toggle (clients), START (host), "Fill with bots" switch (host), LEAVE.
6. **Loadout:** left: lists of primary weapons (all non-pistols) and secondary (pistols); right: a rotating 3D preview of the selected weapon and 4 stat bars (Damage, Fire rate, Range, Control) computed from the data and normalised to 0–1 over the roster; SELECT / BACK.
7. **Settings:** tabs Controls / Graphics / Audio / HUD / About, items and defaults in section 17.4.
8. **Loading:** `ink` background, progress bar 480 × 8 (`accent`), tip text (5 tips rotating each 3 s: "Tap ADS for the scope", "Crouch to steady your aim", "Reload behind cover", "Ammo crates refill your ammo", "Stick together with your team"), 4 s max.
9. **Match:** the HUD of section 16.
10. **Results:** the banner VICTORY (`#FFC531`), DEFEAT (`hp_low`), DRAW (`muted`), at 56 px; below it the scoreboard (13.5) and an MVP card (operative portrait + name + points); buttons: REMATCH (host starts again; clients see READY), BACK TO LOBBY, MAIN MENU. Auto-return after 15 s.

### 17.4 Settings and defaults (`Settings.gd`, saved in `user://settings.cfg`)
Controls: Look sensitivity 1.0 (0.3–2.0), scope sensitivity multipliers (9.2), Invert Y off, Aim assist on, Hold-to-ADS off, Auto-sprint on, Fixed joystick off, Left fire button on, Haptics on, Reduce motion off.
Graphics: Quality Medium, FPS cap 60 (30/45/60), Show FPS off, Outline on.
Audio: Master 90%, SFX 100%, Music 60%, Ambient 80%, UI 80%.
HUD: Edit layout, HUD size 100% (70–130%), HUD opacity 55%, Crosshair style/color/thickness (1–4 px), Minimap rotate on.
About: Device info (model, RAM, GPU name, Android version, screen), Credits, Version, "Open source licenses".
Every change applies at once and is saved when the screen closes.

---

## 18. Audio

### 18.1 Buses
`Master` → `SFX`, `UI`, `Music`, `Ambient` (each a child of Master). Weapons, footsteps, impacts, player sounds on `SFX`. `AudioStreamPlayer3D` for world sounds: `unit_size` 12, `max_distance` 120 (weapons), 35 (footsteps; sprint steps 45), 60 (reload), attenuation model inverse-square-clamped; `doppler` off. Voice limit 24 simultaneous; if exceeded, drop the lowest-priority (priority: own weapon > enemy weapon > hits > impacts > footsteps > others). Each weapon sound has a pool of 4 players so it is never cut by itself.

### 18.2 Sound list (all one-shots mono OGG unless marked loop; levels are relative to full scale)
| ID | Length | Level | Notes |
|---|---|---|---|
| `ui_click`, `ui_back`, `ui_confirm`, `ui_toggle`, `ui_error` | 0.05–0.25 s | −12 dB | soft clicks |
| `ready_on`, `countdown_tick` (5 ticks), `countdown_go`, `match_start` | 0.2–1.0 s | −10 dB | |
| `victory`, `defeat`, `draw` | 1.5–2.5 s | −10 dB | short stingers |
| `fire_pistol`, `fire_pistol_heavy`, `fire_smg`, `fire_ar`, `fire_ar_heavy`, `fire_lmg`, `fire_dmr`, `fire_sniper`, `fire_shotgun` | 0.2–0.9 s | −6 dB | each with 3 variations (pitch ±3%); mapping in `weapons.json` |
| `dry_click` | 0.1 s | −14 dB | |
| `mag_out_light`, `mag_out_heavy`, `pouch_rustle`, `mag_in_light`, `mag_in_heavy`, `bolt_charge`, `shell_in`, `pump`, `bolt_cycle`, `equip` | 0.1–0.5 s | −14 dB | tied to the reload events (8.5) |
| `impact_sand`, `impact_concrete`, `impact_metal`, `impact_flesh` | 0.1–0.3 s | −14 dB | 3 variations each |
| `whiz_by` | 0.3 s | −16 dB | 2 variations; plays when a bullet passes within 2 m of the local player |
| `hit_body`, `hit_head`, `kill_confirm` | 0.05–0.4 s | −10 dB | non-spatial, to the shooter only |
| `hurt` (a low thump), `death_fall`, `respawn_whoosh`, `heartbeat_loop` (loop, plays below 25 health, −12 dB) | 0.2–1.0 s | −10 dB | |
| `jump`, `land_soft`, `land_hard` (fall > 2 m) | 0.1–0.3 s | −18 dB | |
| `footstep_sand_1..4`, `footstep_concrete_1..4`, `footstep_metal_1..4` | 0.1–0.25 s | see 18.3 | real recordings |
| `ammo_refill`, `killfeed_pop` | 0.2 s | −12 dB | |
| `grenade_pin`, `grenade_throw`, `grenade_bounce`, `grenade_explode` (0.8 s) | 0.1–0.8 s | −8 dB | P1 |
| `wind_loop` (loop 30 s) | — | −24 dB (Ambient) | seamless |
| `menu_music_loop` (loop ≥ 60 s) | — | −14 dB (Music) | menu only; none in the match |

### 18.3 Footsteps
- Surface by the physics-material metadata of the collider under the feet: sand (ground, dunes), concrete (barriers, warehouse floor, tower), metal (mezzanine catwalk, container tops).
- Triggered by animation events at the foot-contact frames of each locomotion clip (a method-call track `foot_down(side)`); if a clip has no events, use the distance travelled: stride length walk 0.70 m, jog 1.10 m, sprint 1.55 m, crouch 0.55 m.
- Volume: walk −22 dB, jog −18 dB, sprint −14 dB, crouch −28 dB; prone: a cloth rustle only (−30 dB, every 0.8 s). Pitch random 0.95–1.05; the same sample never plays twice in a row. Silent when idle or in the air; land sounds on landing.
- Footsteps of other players are audible within 35 m (sprint 45 m), and 3D positioned. They never play when the character is dead.

### 18.4 Sources and licences
Prefer real recordings, CC0 only (OpenGameArt, Kenney, Freesound CC0). Candidates: "The Free Firearm Sound Library" (CC0, OpenGameArt) for gunshots, and "Fantozzi's Footsteps (Grass/Sand/Stone)" (CC0, OpenGameArt) for footsteps. The agent records each file in `Docs/ASSETS.md`. Synthesised (script-generated) sounds are allowed **only** for UI sounds and as a last-resort placeholder that must be replaced; footsteps and gunshots must not be synthesised in the final build. Every sound is normalised to −1 dBFS peak, trimmed of silence, with 5 ms fades. Mono, 44.1 kHz, OGG quality 5.

---

## 19. Build and CI

### 19.1 Export preset (`export_presets.cfg`)
Android preset: package `com.strikeline.game` (placeholder, editable in `Data/game.json`), version name from `game.json`, version code = the CI run number, **APK** format, architecture arm64-v8a only, min SDK 24, target SDK 34 (the official Godot 4.5 template without a gradle build reports min 24 / target 35 — see `DECISIONS.md` DEC-024), screen orientation sensor-landscape, immersive mode on, no gradle build unless a plugin needs it, permissions as in 14.2 (and none else), keystore from CI secrets or a generated debug keystore, `exclude_filter` = `Tools/*, Tests/*, Docs/*, Preview/*, *.md, *.import_cache`, texture compression ETC2/ASTC.

### 19.2 GitHub Actions (`.github/workflows/android.yml`)
Triggers: push to `main`, pull requests, manual run. Steps: checkout → set up Java 17 → install the Android SDK and the exact build-tools, platform and NDK versions that **Godot 4.5's official Android export documentation** requires (the agent reads the documentation and writes the versions in `Docs/BUILD.md`; the numbers are **NOT VERIFIED** here) → download the official Godot 4.5 headless binary and export templates from the Godot GitHub releases, verify the SHA-512 → run the asset-licence check → run all headless tests (`Tests/run_all.gd`, non-zero exit code on any failure) → export the APK → upload the APK and `PERF.md` as artifacts named `Strikeline-v<version>-<run>.apk`. The workflow fails if a test fails, if the APK exceeds 90 MB, or if `ASSETS.md` is incomplete. Release signing uses GitHub secrets if present, otherwise a debug keystore generated in the job.
`Docs/BUILD.md` MUST also describe, step by step for a beginner using only a phone browser: how to create the GitHub repository, upload the project, run the workflow and download the APK.

### 19.3 Size plan
APK ≤ 90 MB. Estimated: engine ≈ 25–30 MB, character + weapons ≈ 4 MB, animations ≈ 6 MB, audio ≈ 12 MB, map ≈ 3 MB, UI ≈ 2 MB. The agent reports the real numbers after M0 and after each asset milestone.

---

## 20. Milestones, acceptance, reporting

### 20.1 Order (each ends with a STOP)
| # | Milestone | Deliverables | Acceptance (all must pass) | User's phone test |
|---|---|---|---|---|
| M0 | Repo, CI, skeleton | project, folders (section 5), `Docs/*`, CI producing an APK that shows the title and the FPS | CI green; APK ≤ 20 MB; tests runner works | install; opens landscape fullscreen; shows FPS |
| M1 | Input and HUD shell | joystick, look, all buttons, safe area, fonts, theme, the HUD editor basics, haptics, multi-touch | touch simulation tests for 2 and 3 simultaneous fingers; no button steals the look finger | every button reacts; joystick floats; two thumbs at once |
| M2 | Player controller on a graybox | capsule movement, stances, jump, camera rig with collision, aim point, placeholder visual (7.9 `PLACEHOLDER_do_not_ship`) | speed tests equal section 9.1 within 3%; camera never inside walls; the character projects within 0.28–0.40 of the screen width | movement feel, video |
| M3 | Character import and validation | the user's mesh and clips (compared against `Characters/reference/`), `validate_character.gd`, `Characters/operative_team.gdshader`, `Preview/validate_front.png`, `Preview/team_colors_front.png`, `Preview/team_colors_back.png`, clip gallery PNGs, `anim_speeds.json`, `D-ART-1` | checklist 7.9 items 1–9 pass; no clip has a T-pose, twist or floating-foot failure (8.9) | review the PNGs |
| M4 | Locomotion | animation tree (8.4), 8-direction stand and crouch, sprint, jump, spine pitch, body yaw, foot-sliding < 0.05 m per step | tests of 8.7 and 8.9; the upper body faces the camera yaw within 3° in every direction | video: 8 directions × stand/crouch, sprint, jump |
| M5 | First weapons | Kestrel AR and Sparrow P: attach, IK, fire, ADS, spread, recoil, reload (8.5), FX, hit confirm on dummies, swap | section 8.6 distances; the reload event order test; ammo only changes at `reload_complete`; TTK test | video: fire, ADS, reload standing and crouched |
| M6 | All weapons and loadout | 17 weapons, loadout screen, stat bars | the weapon test of 11.10 for all 17; TTK table in `PERF.md` | try every weapon |
| M7 | Map | Dustline Yard geometry, materials, navmesh, props, spawn data | map test 15.5; budgets 4.4; FPS ≥ 55 on the reference phone | walk through; FPS |
| M8 | Match offline | health, regen, death, respawn, spawn selection, score, killfeed, banners, scoreboard, results | rule tests of 13; spawn test | play vs dummy targets |
| M9 | Bots and training | bot AI (12), training mode, difficulty | calibration test (12.2), match test (12.6) | play a training match |
| M10 | Audio | all sounds, footsteps, mix | every sound exists and is licensed; the footstep test (surface, interval, no repeat) | listen |
| M11 | LAN | discovery, host/join, replication, bots on host, disconnect/rejoin | tests of 14.6; budgets of 14.4 | two-phone test script |
| M12 | Menus and polish | splash, main menu with the 3D showcase, settings, loading, results polish, HUD editor complete | screen tests; no layout overlaps | full flow |
| M13 | Performance and release | profiling, size pass, device info, final APK, release checklist | S1–S7 of section 1.1 | the 10-minute match on two phones |

### 20.2 Test rules
- All tests are headless GDScript scripts in `Tests/`, run by `Tests/run_all.gd`, printing `TEST PASS` or `TEST FAIL <reason>` per test and exiting non-zero on any failure.
- A test that cannot run in the agent's environment is reported as `NOT RUN` with the reason (never `PASS`).
- A visual claim needs an image or a frame sequence. `NOT VERIFIED` is a valid and honest answer; a false "verified" is a defect.

### 20.3 Milestone report format (exact)
```
MILESTONE Mxx REPORT
1. Done: <what was built, in plain sentences>
2. Files changed: <list> and the git commit hash
3. Test output: <exact output of run_all.gd>
4. Evidence: <image paths / frame sequences>
5. NOT VERIFIED / NOT RUN: <list with reasons>
6. Deviations from the PRD: <list with DECISIONS.md IDs>
7. Missing inputs from the user: <assets, files, decisions>
8. What the user must test on the phone: <exact steps>
STOP
```

### 20.4 Definition of done (whole game)
S1–S7 pass; all P0 and P1 items are done; `ASSETS.md` is complete; no `PLACEHOLDER_*` file remains; `Docs/BUILD.md` is accurate; the user has watched a video of every stance and direction without a defect; the two-phone 10-minute test passes three times.

---

## 21. Conventions

### 21.1 Code
- GDScript with static typing everywhere (`var x: float`, typed function signatures). `snake_case` for variables, functions and files, `PascalCase` for classes and scenes, `UPPER_SNAKE` for constants.
- No magic numbers: values from `Data/*.json` through `GameConfig`. No `get_node("...")` with long string paths in gameplay code: use `@onready` references and exported `NodePath`s; no `get_parent().get_parent()`.
- Cross-system communication through signals on the `Events` autoload; no direct calls between Player, HUD, Match and Net except through defined interfaces (section 8.4's `CharacterVisual` methods, `Health.apply_damage`, `Loadout.get_weapon`).
- No allocations in per-frame code (4.4). Use `Pool.gd` for pooled objects.
- Every script begins with a one-line comment stating its purpose. No dead code, no commented-out code, no `print` in committed code except through `Log.info/warn/error` (which is a no-op in release).
- Errors: never swallow; log with context and fail the test in test mode.

### 21.2 Data file examples (the real files MUST contain every field of the sections above)
`weapons.json` (one entry): `{"id":"kestrel_ar","name":"Kestrel AR","class":"ar","mode":"auto","dmg":28,"rpm":600,"mag":30,"reserve":120,"reload":2.3,"reload_empty":2.7,"fall0":35,"fall1":80,"head":2.1,"ads":0.18,"spread_hip":2.6,"spread_ads":0.9,"rv":0.85,"rh":0.34,"mv":0.93,"sight":"reddot","hold_style":"long","grip_offset":[0,0,0],"grip_rot":[0,0,0],"left_finger_curl":55,"right_finger_curl":50,"visual_kick":1.5,"sfx_fire":"fire_ar","sfx_reload":"rifle"}`
`controls.json`: `{"walk_speed":2.4,"jog_speed":4.2,"sprint_speed":6.4,"crouch_speed":2.3,"prone_speed":1.1,"ads_speed_mult":0.6,"reload_speed_mult":0.85,"gravity":20.0,"jump_velocity":6.0,"look_yaw_deg_per_px":0.18,"look_pitch_deg_per_px":0.14,"joystick_deadzone":0.12}`
`game.json`: `{"title":"STRIKELINE","net_version":1,"version_name":"0.1.0","package":"com.strikeline.game","prone_enabled":false,"hit_flinch_enabled":false,"equip_clip_enabled":false}`

### 21.3 Git
One commit per milestone (`Mxx: <title>`), plus small commits for fixes inside the milestone. Never commit `.godot/`, keystores, or APKs. A `CHANGELOG` section is kept in `Docs/TASKS.md`.

---

## 22. Known gaps, assumptions and items that are NOT VERIFIED

These are things this document could not prove. The agent must resolve or report each one; the user must supply the inputs marked **(user)**.
| # | Item | Status |
|---|---|---|
| G1 | The user's real phone model, RAM and GPU | **unknown (user)** — the Device info screen records it; budgets in 1.1 assume a 4 GB mid-range phone |
| G2 | The 3D character mesh (OP01 "Shade") and the Mixamo clips of 8.3 | **(user)** — the mesh must match the reference images in `Characters/reference/`; it is produced by the user, the clips are downloaded at M3 |
| G3 | CC0 sound files for every sound of 18.2 | the agent may download CC0 files if it has network access, otherwise the user supplies them |
| G4 | The 3D weapon meshes | the agent builds placeholders unless the user supplies models (CC0 sources recorded in `ASSETS.md`) |
| G5 | Godot 4.5 IK node availability (`TwoBoneIK3D`) | the agent checks; the custom solver of 8.6 is the fallback |
| G6 | Android NDK / build-tools versions for Godot 4.5 | the agent reads the official docs and records them |
| G7 | Whether the user's phone receives UDP broadcast and whether a `MulticastLock` is needed | tested by the user with two phones; manual IP join is the fallback |
| G8 | The default hotspot gateway address (`192.168.43.1` is common) | not verified for the user's phone |
| G9 | Balance of the 17 weapons | the numbers are starting values; the TTK test reports defects, tuning needs the user's playtests |
| G10 | The Rajdhani font licence text | the agent verifies and records it |
| G11 | Whether the agent's environment can render screenshots (GPU/Xvfb) | if not, visual evidence comes from the user's phone videos |
| G12 | Exact Mixamo animation names and lengths | measured at M3 by the agent, recorded in `Docs/ASSETS.md` |
| G13 | Whether ufbx imports the Mixamo FBX files with correct bone names and scale in Godot 4.5 | checked at M3 |
| G14 | The glow recolor of 7.6 works on the real texture | checked at M3 |
| G15 | Left/right orientation of the real mesh | checked at M3 (7.9 item 7) |
