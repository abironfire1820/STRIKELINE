# ASSETS

Every shipped file under `Audio/`, `Characters/`, `Weapons/` and `World/` **must** have a row here.
`Tools/check_assets.py` runs in CI and fails the build if a file in those folders has no row, or if a row
points at a file that does not exist. No asset without a recorded licence may be shipped (PRD §5, §6).

Columns: file · source URL · author · licence · licence text path · downloaded (date) · used for.

## Current state

No third-party asset is in the repository yet. Everything listed under "Planned slots" is a **slot**, not
a file: nothing of it may be reported as done until the row is filled and the file exists.

## Own files (created by this project)

| File | Source | Author | Licence | Licence text | Downloaded | Used for |
|---|---|---|---|---|---|---|
| `Audio/default_bus_layout.tres` | own work | Strikeline | OWN | — | 2026-12-07 | Master → SFX / UI / Music / Ambient buses |

## Planned slots (must be filled before the milestone that needs them)

| Slot | Needed by | Source | Licence target | Status |
|---|---|---|---|---|
| OP01–OP08 character mesh (one shared mesh + atlas per operative) | M3 | user's image-to-3D + Mixamo auto-rig | user-owned / CC0 | **open (user)** |
| ~30 animation clips of PRD §8.3 | M3 | Mixamo, same skeleton (D12) | Mixamo terms, user's own session | **open (user)** |
| 17 weapon meshes | M5/M6 | `PLACEHOLDER_*` primitives or supplied models | own / CC0 | placeholders |
| gunshot set `fire_*` | M10 | The Free Firearm Sound Library (OpenGameArt) | CC0 | **open** |
| `footstep_{sand,concrete,metal}_1..4` | M10 | Fantozzi's Footsteps (OpenGameArt) | CC0 | **open** |
| UI clicks/short stingers | M10 | own synthesis (allowed by §18.4) | own work | allowed |
| `impact_*`, `whiz_by`, `mag_*`, `bolt_*`, `shell_in`, `pump`, `equip` | M10 | CC0 packs (OpenGameArt / Freesound CC0) | CC0 | **open** |
| `wind_loop`, `menu_music_loop` | M10/M12 | CC0 | CC0 | **open** |
| Rajdhani Bold / SemiBold | M1 | Google Fonts (SIL OFL 1.1) | OFL-1.1 | **open (verify + store OFL.txt)** |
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
