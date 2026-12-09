# ASSETS

Every shipped file under `Audio/`, `Characters/`, `Weapons/` and `World/` **must** have a row here.
`Tools/check_assets.py` runs in CI and fails the build if a file in those folders has no row, or if a row
points at a file that does not exist. No asset without a recorded licence may be shipped (PRD §5, §6).

Columns: file · source URL · author · licence · licence text path · downloaded (date) · used for.

## Current state

No third-party asset is in the repository yet. Everything listed under "Planned slots" is a **slot**, not
a file: nothing of it may be reported as done until the row is filled and the file exists.

## Reference images supplied by the user (PRD §7)

The four images arrived in `Characters/reference/` with generated names; byte-identical copies with the
names the PRD uses were made next to them, so both sets are kept and the originals are untouched.

| File | Source | Author | Licence | Licence text | Downloaded | Used for |
|---|---|---|---|---|---|---|
| `Characters/reference/front_team_a.png` | copy of `file_00000000999882119b1b4b440b81b864.png` | user | USER-OWNED | — | 2026-12-07 | cyan front view, OP01 "Shade" |
| `Characters/reference/back_team_a.png` | copy of `file_00000000242082118acedd5a1e2aaa64.png` | user | USER-OWNED | — | 2026-12-07 | cyan back view |
| `Characters/reference/front_team_b.png` | copy of `file_00000000c1fc8211adc206f007e3a979.png` | user | USER-OWNED | — | 2026-12-07 | amber front view |
| `Characters/reference/back_team_b.png` | copy of `file_0000000083d082118be1c84f704d5c48.png` | user | USER-OWNED | — | 2026-12-07 | amber back view |
| `Characters/reference/file_00000000999882119b1b4b440b81b864.png` | user upload (chat) | user | USER-OWNED | — | 2026-12-07 | original cyan front sheet |
| `Characters/reference/file_00000000242082118acedd5a1e2aaa64.png` | user upload (chat) | user | USER-OWNED | — | 2026-12-07 | original cyan back sheet |
| `Characters/reference/file_00000000c1fc8211adc206f007e3a979.png` | user upload (chat) | user | USER-OWNED | — | 2026-12-07 | original amber front sheet |
| `Characters/reference/file_0000000083d082118be1c84f704d5c48.png` | user upload (chat) | user | USER-OWNED | — | 2026-12-07 | original amber back sheet |

All four are 1084 × 1451 px, T-pose, plain light-grey background, 3/4-lit, team colour as glow only.
**Visible difference from §7.3, to be settled at M3 (G15):** in the front views the 3-fin pad and the two
magazine pouches are on the **viewer's left**, which is the character's **right** — §7.3 puts both on the
character's left. The drawing is the approved look; the agent must not mirror it silently.

## Own files (created by this project)

| File | Source | Author | Licence | Licence text | Downloaded | Used for |
|---|---|---|---|---|---|---|
| `Audio/default_bus_layout.tres` | own work | Strikeline | OWN | — | 2026-12-07 | Master → SFX / UI / Music / Ambient buses |
| `World/Maps/Graybox.gd` | own work | Strikeline | OWN | — | 2026-12-08 | M2 test arena script (boxes generated in code) |
| `World/Maps/Graybox.tscn` | own work | Strikeline | OWN | — | 2026-12-08 | M2 test arena scene, temporary until M7 |

## Planned slots (must be filled before the milestone that needs them)

| Slot | Needed by | Source | Licence target | Status |
|---|---|---|---|---|
| OP01 "Shade" character mesh (one shared mesh + one 1024² atlas) | M3 | user's image-to-3D tool, matching `Characters/reference/` | user-owned / CC0 | **open (user)** |
| ~30 animation clips of PRD §8.3 | M3 | Mixamo, same skeleton (D12) | Mixamo terms, user's own session | **open (user)** |
| 17 weapon meshes | M5/M6 | `PLACEHOLDER_*` primitives or supplied models | own / CC0 | placeholders |
| gunshot set `fire_*` | M10 | The Free Firearm Sound Library (OpenGameArt) | CC0 | **open** |
| `footstep_{sand,concrete,metal}_1..4` | M10 | Fantozzi's Footsteps (OpenGameArt) | CC0 | **open** |
| UI clicks/short stingers | M10 | own synthesis (allowed by §18.4) | own work | allowed |
| `impact_*`, `whiz_by`, `mag_*`, `bolt_*`, `shell_in`, `pump`, `equip` | M10 | CC0 packs (OpenGameArt / Freesound CC0) | CC0 | **open** |
| `wind_loop`, `menu_music_loop` | M10/M12 | CC0 | CC0 | **open** |
| Rajdhani Bold / SemiBold | M1 | Google Fonts (SIL OFL 1.1) | OFL-1.1 | **done** — `UI/Fonts/` (TTF + OFL.txt) |
| Map textures (1024×1024 atlas, 256×256 detail) | M7 | own work, generated flat colours + 6 % noise | own work | not started |

## Required licence texts

| Licence | File in repo | Applies to |
|---|---|---|
| CC0 1.0 | `Docs/licenses/CC0-1.0.txt` | CC0 sounds, CC0 models |
| CC-BY 4.0 | `Docs/licenses/CC-BY-4.0.txt` | any CC-BY asset (must also appear on the Credits screen) |
| SIL OFL 1.1 | `UI/Fonts/OFL.txt` | Rajdhani |
| Mixamo terms | `Docs/licenses/Mixamo-terms.txt` (saved when the clips are downloaded) | character + animations |

## Rules the CI enforces

1. A file inside `Audio/`, `Characters/`, `Weapons/`, `World/` with no row in this file → build fails.
2. A row whose `file` does not exist → build fails.
3. `licence` must be one of `CC0`, `CC-BY-4.0`, `OFL-1.1`, `OWN`, `MIXAMO`, `PLACEHOLDER`.
4. Every `CC-BY` asset must be repeated on the Credits screen (`UI/`), checked by hand at M12.

## Attribution (Credits screen)

The user-visible credits are generated from this table at M12: every CC-BY row, the font, and any
`OWN` asset whose author is not the project itself. CC0 assets are listed for honesty but are not required
by their licence.

| `Characters/Operative.tscn` | own work | Strikeline | OWN | — | 2026-12-09 | M3 stub scene, replaced by the imported mesh |
| `Characters/CharacterVisual.gd` | own work | Strikeline | OWN | — | 2026-12-09 | M3/M4 visual + animation stub |
| `Characters/operative_team.gdshader` | own work | Strikeline | OWN | — | 2026-12-09 | team-colour shader for the operative mesh |
| `Weapons/WeaponView.gd` | own work | Strikeline | OWN | — | 2026-12-09 | M5 weapon view stub |

## Generated character sources (M3)

| File | Source | Author | Licence | Credits text | Date | Notes |
|---|---|---|---|---|---|---|
| `Characters/mesh/operative_source.blend` | own work, `Tools/build_operative.py` | Strikeline | OWN | — | 2026-12-09 | editable Blender scene of the operative mesh |
| `Characters/mesh/operative_source.glb` | own work, `Tools/build_operative.py` | Strikeline | OWN | — | 2026-12-09 | mesh only (no rig yet), 3,780 tris, one material |
| `Characters/mesh/operative_source.fbx` | own work, `Tools/build_operative.py` | Strikeline | OWN | — | 2026-12-09 | upload file for the Mixamo auto-rigger |
