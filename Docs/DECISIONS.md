# DECISIONS

Every decision this project made that the PRD did not already settle, plus the answers to the
"NOT VERIFIED" gaps of PRD §22. Format: `DEC-<id> · <date> · <topic>`, then the decision and the reason.
PRD rule 0.3: when a value is missing, take the most conservative value, record it here, continue.

Owner of the PRD's own decisions D1–D13 stays the PRD; they are not repeated here.

---

## Open decisions (resolved during the build)

### DEC-001 · 2026-12-07 · Over-the-shoulder screen position range
PRD §10.1 prose says the character sits at **22–32 %** of the screen width; §10.1 acceptance says
**0.28–0.40**. These contradict each other.
**Decision:** the acceptance number wins (it is the testable one): the character's centre of mass must
project between **x = 0.28 and 0.40** of the screen width. `Tools/pose_report.gd` and the M2 camera test
assert 0.28–0.40.
**Reason:** an acceptance criterion is the only mechanically checkable statement; 0.22–0.32 would let a
character cover the crosshair region in some poses.

### DEC-002 · 2026-12-07 · HUD size slider bounds
§16.3 gives the editor slider **70–150 %**; §17.4 gives the Settings "HUD size" **70–130 %**.
**Decision:** both are kept literally where they are written — the HUD editor's per-control size slider
uses 70–150 %, the Settings screen's global "HUD size" slider uses 70–130 %. The global value multiplies
the per-control value and the product is clamped to 70–150 %.
**Reason:** no reading makes one of the two numbers wrong, and clamping keeps the HUD inside the screen.

### DEC-003 · 2026-12-07 · Where camera, sights, spread, recoil and aim-assist numbers live
§5 defines exactly nine data files and none of them is named "camera" or "combat".
**Decision:** all of them go to `Data/controls.json` (flat `snake_case` keys, grouped by prefix:
`camera_*`, `sight_*`, `scope_*`, `spread_*`, `recoil_*`, `aim_assist_*`, `health_*`).
**Reason:** §5 is "create exactly this"; adding files would break the layout rule, and these are input/feel
constants, which is what `controls.json` is.

### DEC-004 · 2026-12-07 · The real reference phone (gap G1)
Recorded from the device this project is being built on:
`Redmi 23106RN0DA`, Android **15**, ABI **arm64-v8a**, SoC **MT6768 (Helio G85)**, GPU family
**Mali-G52-class**, `/proc/meminfo` MemTotal **3,743,084 kB (≈ 3.7 GB)**.
**Decision:** treat this as the reference phone for S1–S7. The exact GPU string must be read in-game
(Settings → About → Device info) and pasted into this file at M0/M13.
**Reason:** the PRD assumed a 4 GB Adreno 610 / Mali-G52 class phone; this device is exactly that class,
so the performance budgets stay as written.

### DEC-005 · 2026-12-07 · TTK of pump and bolt weapons
§11.1 says pump/bolt weapons use their "cycle time" (0.85 s pump, 1.3 s bolt), but the stated TTK
targets (Boar 12 = 0.86 s, Harrier SR = 1.33 s) equal `60 / rpm` instead.
**Decision:** cycle interval = **max(cycle_time, 60 / rpm)**. Boar 12 → 0.857 s, Harrier SR → 1.333 s.
Recorded in `Data/weapons.json` as `cycle_time_rule`.
**Reason:** it reproduces both the table's own numbers and the rpm value in the same row; the TTK test
must not fail on a 0.03 s rounding rule.

### DEC-006 · 2026-12-07 · Burst-3 lockout timing
"three shots at 750 rpm, then 0.12 s lockout" can mean "0.12 s **added** to the shot interval" or
"0.12 s **instead of** it". Only the second reproduces the stated Condor B TTK of 0.28 s
(0.08 + 0.08 + 0.12).
**Decision:** the lockout replaces the shot interval after every third shot; recorded in
`Data/weapons.json` as `burst_lockout_rule`.

### DEC-007 · 2026-12-07 · Extra weapon fields
`Data/weapons.json` carries fields the tables only imply: `pellets` (9/7/8 for the shotguns),
`shell_reload`, `pump_time` (0.85), `bolt_time` (1.3), `burst_lockout` (0.12), `length`, `ttk_target`,
`mv` (movement multiplier while holding), `visual_kick`.
**Reason:** the required tests (§11.1 TTK, §11.10 dummy test, §8.4 speed scale) must compute these from
data, not from code constants (PRD rule 0.2).

### DEC-008 · 2026-12-07 · Feature flags for the P1 items
`Data/game.json` gains `grenade_enabled`, `practice_range_enabled`, `hud_editor_full`, next to the three
flags the PRD names (`prone_enabled`, `hit_flinch_enabled`, `equip_clip_enabled`). All default **false**.
**Reason:** §8.3/§11.9/§12.8/§16.3 make several P1 features hideable; a single place must decide that.

### DEC-009 · 2026-12-07 · Where the fonts live
§5 does not name a folder for the Rajdhani files.
**Decision:** `UI/Fonts/Rajdhani-Bold.ttf` and `UI/Fonts/Rajdhani-SemiBold.ttf`; the paths are named in
`Data/hud_default.json` (`text.title_font`, `text.label_font`).
SIL OFL text must be stored next to them as `UI/Fonts/OFL.txt` and quoted in `Docs/ASSETS.md` (gap G10).

### DEC-010 · 2026-12-07 · Local build/test environment (gap G11)
This machine is an Android phone; Godot's official Linux binary needs glibc, which Termux (bionic) does
not provide. **Decision:** Godot **4.5.stable.official** runs inside the pre-installed `proot-distro`
**Ubuntu** container (`/root/godot-build/Godot_v4.5-stable_linux.arm64`), verified printing
`4.5.stable.official.876b29033`.
Headless GDScript tests therefore **can** run locally (`--headless --script`). Rendering, screenshots and video
**cannot** be produced here (no GPU / no display server): every visual claim stays `NOT VERIFIED` until
the user supplies phone video, unless an Xvfb software path is proven at M3.

Verified on 2026-12-07: a headless script loads the project (9/9 data files parsed, renderer
`gl_compatibility`, 1280×720, 60 physics ticks, audio buses Master/SFX/UI/Music/Ambient) and exits 0.
`--headless --import` crashes with `double free or corruption (out)` inside proot **after** writing
`.godot/`; the same crash happens on an empty project, so it is a proot/syscall issue, not a project bug.
Import stays a CI step; local verification uses scripts.

### DEC-011 · 2026-12-07 · Audio bus layout resource
§18.1 requires Master → SFX/UI/Music/Ambient, but §5 has no bus-layout file.
**Decision:** `Audio/default_bus_layout.tres` is added and wired in `project.godot`
(`audio/buses/default_bus_layout`).

### DEC-012 · 2026-12-07 · `Preview/` folder
Used for milestone evidence PNGs (`Preview/clips/…`) and excluded from the APK export
(`exclude_filter`), but **committed to git** so every report can point at a stable file.

### DEC-013 · 2026-12-07 · Shape of `hud_default.json`
§16.3 defines the layout storage shape `{"version","active","slots":{…}}` but not the element metadata.
**Decision:** the file holds both — `slots` (layout, editable, per slot A/B/C) and `spec` (per-element
kind, size, icon, anchor, touch zone) — plus `colors` and `text` tokens from §16.1.
Runtime layouts are saved to `user://hud_layout.json` in exactly the §16.3 shape.

### DEC-014 · 2026-12-07 · Weapon ids
snake_case of the display name: `sparrow_p`, `hornet_m`, `magnum_357`, `wasp_9`, `viper_k`, `jackal_45`,
`kestrel_ar`, `falcon_7`, `raven_c`, `condor_b`, `bison_lmg`, `lynx_dmr`, `osprey_slr`, `harrier_sr`,
`boar_12`, `badger_s`, `mole_db`. No abbreviations, so the id is derivable from the name.

### DEC-015 · 2026-12-07 · Map scene and data
Map objects, colors and spawn points of PRD §15 stay in the scene/data of
`World/Maps/DustlineYard.tscn`; `Tools/bake_cover.gd` writes `World/navmesh/cover_points.json`.
Player-facing values (ammo crate radius/hold/cooldown) live in `Data/match.json`.

### DEC-016 · 2026-12-07 · Two-bone IK (gap G5) — RESOLVED: not available
A string scan of the official 4.5 arm64 binary finds `SkeletonModifier3D` and `LookAtModifier3D` but
**no `TwoBoneIK3D`**.
**Decision:** implement the custom `SkeletonModifier3D` two-bone solver described in §8.6 (root: left
upper arm, mid: forearm, tip: left hand, target: `Foregrip`, pole below-left). The M4 milestone
re-confirms via `ClassDB.class_exists("TwoBoneIK3D")` before writing the solver.

### DEC-017 · 2026-12-07 · Android build versions (gap G6)
Not verified in this setup pass: the Android SDK build-tools, platform and NDK versions Godot 4.5
requires are read from the official export documentation at M0 and written to `Docs/BUILD.md` before the
first CI run. Until then the workflow reads them from `env:` at the top of the file so a single edit
fixes all steps.

### DEC-018 · 2026-12-07 · Milestone zero naming
The PRD's first milestone is `M0`. The repository-skeleton commit before any game code is titled
`M0-setup: repository skeleton` so the `Mxx:` commit rule stays unambiguous.

---

## Answers to PRD §22 gaps (status at setup)

| # | Gap | Status now |
|---|---|---|
| G1 | Real phone | **Partly resolved** — see DEC-004; exact GPU string pending the in-game Device info line |
| G2 | Character mesh + Mixamo clips | **Open (user)** — the user states the phone's browser is logged into Mixamo; downloads happen at M3 through that session only |
| G3 | CC0 sounds | **Open** — network access exists; licence text per file at M10 |
| G4 | Weapon meshes | **Placeholders** (`PLACEHOLDER_*`) until supplied |
| G5 | `TwoBoneIK3D` | **Resolved: absent** — custom solver (DEC-016) |
| G6 | NDK/build-tools versions | **Open** — read from official docs at M0 (DEC-017) |
| G7 | UDP broadcast reception | **Open (user, two phones)** — manual IP join is the fallback |
| G8 | Hotspot gateway IP | **Open (user)** — the field defaults to `<local /24>.1` |
| G9 | Weapon balance | **Open** — TTK table matches the design targets to 0.02 s |
| G10 | Rajdhani OFL text | **Open** — verify and store at M0/M12 |
| G11 | Rendering evidence | **Partly resolved** — headless yes, pixels no (DEC-010) |
| G12 | Mixamo clip names/lengths | **Open** — measured at M3 |
| G13 | ufbx import of Mixamo FBX | **Open** — measured at M3 |
| G14 | Glow recolor of 7.6 on the real texture | **Open** — measured at M3; hue range may need D-ART-2 |
| G15 | Left/right orientation of the real mesh | **Open** — checked at M3 (7.9 item 7) |

---

## PRD v1.1 additions (2026-12-07)

### D14 · Teams are CYAN vs AMBER
`team_a` `#2FD0FF` and `team_b` `#FFB020`; red/blue are never team colours. Red stays only as a
warning/damage colour (`hp_low`, damage arc, kill X, ping dot, red-dot sight, flesh puff).

### D15 · One v1 operative
OP01 **"Shade"**: black stealth suit, full-face helmet, no skin/face/hair. OP02–OP08 removed from
`Data/operatives.json` (P2).

### D16 · PRD v1.1 applied
Black stealth operative + Cyan/Amber teams. Patch applied in this order: header → section 7 replaced →
Part C edits → section 0.1 inserted → data/docs updates. No milestone work started in that commit.

### DEC-019 · 2026-12-07 · Shape of `Data/operatives.json` v2
The patch names the single operative entry as `{id, name, glow_energy_by_state, glow_hue_min, glow_hue_max}`
but §7.1/7.2/7.3/7.5/7.8 still need numbers (height, triangle budget per part, suit QA hexes, finger
lengths, nameplate scale, self-fade).
**Decision:** keep one JSON object with `shared`, `triangle_budget_by_part`, `suit`, `boots`, `hands`,
`glow` and a one-element `operatives` array that carries exactly the patch fields (the glow values are not
duplicated). `suit` holds the §7.3 hexes **as QA targets**, not as paint instructions.
**Reason:** rule 0.2 forbids hard-coded numbers; the patch only forbids skin/hair/scarf fields.

### DEC-020 · 2026-12-07 · HUD palette token rename
`Data/hud_default.json` colour tokens `blue`/`red` became `team_a`/`team_b` with the new hexes, matching
§16.1 and the PRD text; `hp_low` keeps `#FF3B30` for damage.
**Reason:** the draft HUD theme would otherwise expose the old team colours to `Theme` code at M1.

### DEC-021 · 2026-12-07 · Main-menu showcase control
§17.3 item 2 still described "3 colour swatches" from v1.0, which cannot exist with one operative.
**Decision:** the showcase shows the operative name plus a CYAN / AMBER team-colour switch (also required by
Part E, M12 row).
**Reason:** a colour swatch list of one operative has no meaning; the team switch is the v1.1 requirement.

### DEC-022 · 2026-12-07 · v1.0 text that the patch referenced but did not carryPatch §7.1 said "Table 7.1 of v1.0 stays" and §7.9 item 2 / §7.10 said "as in v1.0", but the replacement
of section 7 deleted the table, the normalized-bone-name rule and the asset-pipeline paragraph.
**Decision:** all three were copied from v1.0 into the v1.1 document (table with the three v1.1 row changes,
pipeline paragraph plus the new comparison sentence). Nothing else from v1.0's section 7 was restored.
**Reason:** without the table the M3 acceptance has no numbers, and rule 0.1 forbids guessing them.


### DEC-023 · 2026-12-07 · The four reference images (gap G2/G15)
The user's four character sheets were written into `Characters/reference/` by the app with generated file
names (`file_00000000…png`, 1084 × 1451, T-pose, cyan and amber variants). Byte-identical copies named as
§7 requires (`front_team_a.png`, `back_team_a.png`, `front_team_b.png`, `back_team_b.png`) were made next
to them; the original files were not renamed, moved or edited.
**Open point:** in both front views the 3-fin shoulder pad and the two magazine pouches sit on the
**viewer's left**, i.e. the character's **right**, while §7.3 puts them on the character's **left**.
**Decision:** do not mirror or repaint either source. At M3 `validate_character.gd` prints the x-sign of
`LeftShoulder` and the user confirms on the M3 video (G15). If the mesh follows the drawing, the fix is a
one-line update of §7.3 (fins and pouches on the character's right) plus a DEC entry — never a mesh edit.
**Reason:** the drawing is the approved look and the patch forbids redesigning the model; a silent mirror
would produce a mesh that contradicts the sheet the user approved.

### DEC-024 · 2026-12-07 · Android target SDK of the shipped APK
§19.1 asks minSdk 24 / targetSdk 34 without a gradle build. Godot 4.5's official prebuilt export template
is compiled against **compileSdk 35 / targetSdk 35**; with `use_gradle_build=false` the preset's
`gradle_build/min_sdk` and `gradle_build/target_sdk` values are rejected
("can only be overridden when Use Gradle Build is enabled"). Measured from the built APK
(`aapt2 dump badging`, CI run 47843900019):
`package com.strikeline.game`, `sdkVersion:'24'`, `targetSdkVersion:'35'`, `native-code: 'arm64-v8a'`,
4 permissions (INTERNET, ACCESS_NETWORK_STATE, ACCESS_WIFI_STATE, CHANGE_WIFI_MULTICAST_STATE).
**Decision:** keep `use_gradle_build=false` and ship the official template's **min 24 / target 35**.
**Reason:** a gradle build would add the Android source template, the NDK and gradle downloads to every CI
run only to move one integer; target 35 is newer than 34, never older, and no PRD behaviour depends on it.

### DEC-025 · 2026-12-07 · M0's "APK ≤ 20 MB" is not achievable
§20.1 M0 asks for an APK ≤ 20 MB while §19.3 estimates the engine alone at 25–30 MB and S3 allows 90 MB.
The first real export (run 47843900019) produced **35,273,728 bytes = 33.6 MB** with no assets in it.
**Decision:** the APK gate stays **90 MB (S3)**; the M0 report records the measured 33.6 MB and M0 does not
claim ≤ 20 MB.
**Reason:** 20 MB is arithmetically impossible with the stripped arm64 template; the number that matters is
S3, and an APK-size test that can never pass is worse than none.

### DEC-026 · 2026-12-08 · FPS counter 12 px vs the 14 px minimum
§16.2 lists the FPS counter at 12 px, §16.1 says minimum text size is 14 px in base space.
**Decision:** the FPS counter draws at **14 px** (= `text.min_size_px`) because §16.1 is a hard readability
rule and the row is marked "optional, off by default". No other label goes below 14 px.

### DEC-027 · 2026-12-08 · No separate SWAP button in the HUD
§9.3 lists a SWAP button, but §16.2's element table has no SWAP element; it says "tapping a weapon-bar
slot swaps". **Decision:** follow §16.2 — the weapon bar is the swap control, no extra button is drawn.

### DEC-028 · 2026-12-08 · Temporary M1 entries in the placeholder Main Menu
M1's acceptance asks the user to press every HUD button on the phone, but the real menu flow (PLAY LAN,
TRAINING…) only exists at M12 and the HUD editor must open from Settings → HUD. **Decision:** the placeholder
Main Menu shows two temporary buttons, **HUD TEST** (opens `UI/HudShell.tscn`) and **EDIT HUD** (opens the
shell with the editor overlay). They follow the §17.3 left column at x 80. Both are removed at M12 when the
real menu and Settings screens exist.

### DEC-029 · 2026-12-08 · Android back and editor touch delivery
Phone test after M1 showed Android killing the app on back and the HUD editor not reacting to drags.
**Decisions:** (1) `config/quit_on_go_back=false` so `NOTIFICATION_WM_GO_BACK_REQUEST` reaches the game;
the placeholder Main Menu quits, the HUD shell steps back (editor → shell → menu). (2) The editor now takes
input through `_gui_input` (Godot's mouse emulation of touch for Controls) in addition to `_input`; the
overlay is `MOUSE_FILTER_STOP` while editing and `MOUSE_FILTER_IGNORE` in the editor's Test mode so controls
can be pressed. (3) The Main Menu swaps scenes by instantiating `HudShell.tscn` directly instead of
`change_scene_to_file`, removing the one-frame race when opening the editor.

### DEC-030 · 2026-12-08 · One stable test-signing key, growing versionCode
Phone updates failed ("app not installed" / package conflict) because the workflow generated a **new random
debug keystore on every run**, so each APK had a different signature; Android only replaces an installed app
whose signature matches. **Decision:** keep one test keystore (alias `androiddebugkey`, passwords `android`)
in the repo secret `ANDROID_KEYSTORE_BASE64` (backup: `Download/strikeline_keystore/`), and set
`version/code` from `github.run_number` so every build is installable over the previous one. The user must
uninstall the currently installed APK **once** because it was signed by an old per-run key.

### DEC-031 · 2026-12-08 · HUD editor no longer shows slots A/B/C
The user asked for the slot switcher to be removed ("slot a,b,c এর দরকার নাই") after the phone test found
it confusing. **Decision:** the editor offers one layout and always edits slot **A** (forced on open); the
stored `user://hud_layout.json` keeps the §16.3 `slots` structure so the format stays compatible and slots
can return later without a data migration. All other §16.3 behaviour (snap, size, opacity, Reset, Undo,
Save, Cancel, Test, overlap warning) stays.

### DEC-032 · 2026-12-08 · One FPS meter, bottom-left beside the version
The phone test showed duplicate FPS labels (a top-left one plus one beside the version on the menu/splash).
The user asked for a single FPS meter at the bottom-left corner next to the version. **Decision:** both the
Splash and the Main Menu draw `vX.Y.Z` at x 20 (bottom-left) and `FPS: n` at x 150 beside it, and no other
FPS label exists. The match HUD keeps its `FPS_COUNTER` element (PRD §16.2, optional) but hides it, matching
§17's default "Show FPS off"; it is still positioned by the HUD editor data.

### DEC-033 · 2026-12-08 · Prone collider height and the missing stand↔prone timings
PRD §9.1 gives `capsule_height_prone` 0.50 m with `capsule_radius` 0.35 m, but Godot's `CapsuleShape3D`
cannot be shorter than `2 × radius` (0.70 m). **Decision:** the logical `capsule_height` follows the PRD
(0.50 m, used by camera/spread/animations later) while the collider is clamped to 0.70 m and stays centred
on the feet. Prone is P1 and `game.json.prone_enabled` is false, so the stance is implemented but
`set_stance(PRONE)`/`toggle_prone()` refuse while the flag is off. PRD lists no stand↔prone transition time;
a direct toggle uses `stance_crouch_to_prone` (0.35 s) going down and `stance_prone_to_crouch` (0.40 s) going up.

### DEC-034 · 2026-12-08 · Camera ADS tween before weapons exist
PRD §10.1 says the ADS camera offset follows `ads_time`, but that value lives on each weapon
(`Data/weapons.json` → `ads`, 0.12 s for Sparrow P). M2 has no weapons yet. **Decision:** `CameraRig` uses
0.12 s as the ADS tween until M5 sets `ads_tween` from the equipped weapon. Every other rig number comes
from `Data/controls.json`.

### DEC-035 · 2026-12-08 · Shoulder offset derived from the screen fraction, not x +0.55 m
PRD §10.1 gives the camera offset as "x +0.55, distance 2.40 m" and, in the same paragraph, an acceptance
test that the character's centre of mass projects between **0.28 and 0.40** of the screen width. With
FOV 70°, x +0.55 m and 2.40 m the measured projection is **0.408** on 16:9 and **0.426** on 20:9 — both
fail, and the second one is barely off the crosshair. The offset also has to hold while the sprint FOV
(+6°) and the ADS distance (1.20 m) change.
**Decision:** keep `camera_shoulder_offset_x 0.55` in `Data/controls.json` as the documented PRD value and
the fallback, add `camera_character_screen_fraction 0.34`, and compute the lateral offset each frame from
`offset = 2 × (0.5 − fraction) × distance × tan(fov/2) × aspect`. 0.34 sits in the middle of the acceptance
band, so ±6 % of aspect or FOV error still lands inside 0.28–0.40.
**Reason:** the acceptance test is the checkable one (DEC-001 already rules that way for the same paragraph),
and deriving the offset is the only way it can hold on both a 16:9 tablet and a 20:9 phone.
**Verified:** headless projection test on 1280×720, 1600×720 and 2340×1080 → inside the band; camera stays in
front of a wall in every stance. On-device visual check is still `NOT VERIFIED` until the user confirms.

### DEC-036 · 2026-12-09 · Compact PUBG-style HUD editor panel
User request (marked area on the phone screenshot): the editor toolbar must fit the top-centre band with a
PUBG-like look. **Decision:** the panel is 570 x 190 at y 12 (18 px / 10 px smaller than before), laid out as
four rows — SIZE, OPACITY, SNAP + selected name, and the five actions sharing the width evenly. Everything
else in §16.3 (snap 8 px, size 70–150 %, opacity 20–100 %, Reset/Undo 20/Save/Cancel/Test) is unchanged.

### DEC-037 · 2026-12-09 · Operative mesh is authored in Blender, not image-to-3D
PRD §7.10 assumes the user supplies a mesh from an image-to-3D tool. The user instead asked the agent to
build it. **Decision:** `Tools/build_operative.py` (Blender 4.0.2, headless) generates the operative from
parametric hard-surface parts — 1.75 m, feet at z 0, T-pose, ≤ 7,000 tris, ONE material driven by two
vertex-colour masks (R = team-colour glow, G = quilted under-suit), so §7.6 recolouring needs no second
material. The 3 swept fins and the magazine pouches are on the character's LEFT (-X in Blender, which is
Godot's left after the glTF export). Mixamo auto-rigging and the §8.3 clips are still required and need the
user's logged-in browser; the agent never works around that login (PRD §7.10).

### DEC-038 · 2026-12-09 · How item 6 / item 7 are measured before the rig exists
`Tools/validate_character.gd` loads the GLB through `GLTFDocument` (the editor importer crashes on this
ARM64 headless build with "double free or corruption"). While there is no skeleton, PRD §7.9 items 2, 4 and
8 are reported **PENDING** — never as a pass. Item 6 measures the exposed arm chain (|x| ≥ 0.56 m) because
the 3 pauldron fins occlude the upper arm in the left-side vertex region; upper arm and forearm are built
colinear at z 1.432 m, so the fitted axis is the upper-arm axis, and once Mixamo adds the rig the validator
switches to the bone rest positions automatically. Item 7 is tested geometrically instead of by eye: the fins
must exist only at (y > 1.55 m, x < −0.35 m) and the magazine pouches only at (z < −0.08 m, 1.09 < y < 1.19 m,
x < −0.10 m) — i.e. on the character's LEFT, which is −X in Godot. The human check of
`Preview/validate_front.png` is still required and stays NOT VERIFIED until the user looks at it.
`Characters/operative_team.gdshader` was also repaired: its `team_color` uniform default was written as
`vec2(...) vec4(...)`, which is not valid GLSL, and it now reads the vertex masks (R = glow, G = under-suit)
so the §7.6 single-material team recolour actually works.

### DEC-039 · 2026-12-09 · Source asset folders are excluded from Godot's import scan
Adding `Characters/mesh/operative_source.blend` (and the .glb/.fbx beside it) made the CI step
`godot --headless --import` hang: it used to take 15 s and ran 45+ min without finishing, because Godot tries
to run the Blender/FBX importers over these files. **Decision:** `Characters/mesh/`, `Characters/reference/`
and `Preview/` each carry a `.gdignore`, so Godot never imports them. Nothing in the game loads them:
`Tools/validate_character.gd` and `Tools/check_assets.py` read them as raw files, which `.gdignore` does not
block. From M03-T04 the **game-ready** rigged mesh will live at `Characters/Operative.glb` (outside
`mesh/`), which is imported normally — the checklist still runs against the source file in `mesh/`.

### DEC-040 · 2026-12-09 · Mixamo auto-rig is blocked by the service, not by our mesh
Uploading `Characters/mesh/operative_source.fbx` to Mixamo creates a character, gets through the Orient and
Marker steps, and then every rig job ends with `job_result: "ERROR occured on rig: Unknown error while
generating motion"` (HTTP 200, `status: failed`). Two versions of the operative mesh were tried, plus a
deliberately simple control model (one watertight shell, 5,248 tris, plain T-pose, no separate parts, no
second material). **The control model failed identically**, so the cause is on Mixamo's side, not the
geometry, the winding, the shell count or the materials. **Consequence:** the rig cannot be produced by the
automatic rigger today. Retrying the same upload is pointless. The two ways forward are (a) wait for Mixamo's
rigger to recover, or (b) rig in Blender with a hand-built 65-bone armature (Rigify/`armature_automatic` +
Mixamo-compatible names) and then retarget the Mixamo clips, which need no rigging at all — only a character.
