# TASKS

Live checklist + changelog. Updated at every milestone.

## Inputs missing from the user (blocking only the milestone in brackets)

| # | Input | Needed by | Notes |
|---|---|---|---|
| 1 | OP01 reference drawing (the "approved" one of PRD §6.3) | M3 | needed before any character art is accepted |
| 2 | Character mesh + ~30 Mixamo clips on **one** skeleton | M3 | the phone's browser is logged into Mixamo (user statement); download happens through that session, in place, never by password |
| 3 | 17 weapon models (or approval to ship primitives) | M5/M6 | `PLACEHOLDER_*` until then |
| 4 | CC0 gunshot / footstep / impact packs | M10 | licence text per file |
| 5 | GitHub repo URL + push access | M0 (CI green) | user says a repo exists; URL still needed |
| 6 | Two phones for the LAN test | M11/M13 | manual script below |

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
| M0 repo/CI/skeleton | **in progress** — repo, data files, docs, CI, export preset, audio buses written; no game code yet | add `Core/*`, `UI/Splash.tscn` + FPS label, `Tests/run_all.gd`; push to the user's repo; CI green |
| M1 input/HUD shell | not started | needs M0 done |
| M2 player controller | not started | — |
| M3 character import | blocked on user assets | download Mixamo clips, `validate_character.gd` |
| M4 locomotion | not started | — |
| M5 first weapons | not started | — |
| M6 all weapons | not started | — |
| M7 map | not started | — |
| M8 match offline | not started | — |
| M9 bots/training | not started | — |
| M10 audio | blocked on CC0 packs | — |
| M11 LAN | not started | — |
| M12 menus/polish | not started | — |
| M13 perf/release | not started | — |

---

## Changelog

### 2026-12-07 · M0-setup (repository skeleton, no game code)
- Created the exact folder layout of PRD §5 (`Core`, `Data`, `Characters/{rig,anims,tex,mesh}`,
  `Weapons/{mesh,tex}`, `Player`, `Bots`, `Match`, `Net`, `World/{Maps,Props,navmesh}`, `UI`,
  `Audio/{sfx,ui,music,ambient}`, `FX`, `Tests`, `Tools`, `Docs`, `Preview`, `.github/workflows`).
- `project.godot`: Godot 4.5 features, `gl_compatibility`, 1280×720 base with `canvas_items`/`expand`,
  sensor-landscape, 60 physics ticks/s, gravity 20, physics layer names (world/hitboxes/player bodies).
- `export_presets.cfg`: Android, APK, arm64-v8a only, min 24 / target 34, immersive, the four LAN
  permissions and nothing else, export exclusions.
- `Audio/default_bus_layout.tres`: Master → SFX/UI/Music/Ambient.
- All nine `Data/*.json` files written from the PRD numbers: 17 weapons (with TTK targets), 8 operatives,
  controls/camera/sights/spread/recoil, bots (3 difficulties), match rules, 26 HUD elements, audio (57
  sound ids), network.
- Docs: `PRD.md` (verbatim copy), `DECISIONS.md` (18 decisions + the §22 gap table), `ASSETS.md`
  (slots + licence rules), `BUILD.md` (CI + phone-browser steps + local headless), `PERF.md`,
  `TASKS.md`.
- CI: `.github/workflows/android.yml` (SHA-512 pinned Godot and templates, asset check, tests, APK, 90 MB
  gate, artifacts) and `Tools/check_assets.py`.
- Verified: all nine data files parse; all 17 TTK values reproduce the PRD table within 0.02 s
  (after the two rounding rules DEC-005 and DEC-006); Godot 4.5 runs headless in the proot Ubuntu
  container; `TwoBoneIK3D` is absent (DEC-016).
- Not started on purpose: any GDScript, any scene, any asset.
