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
