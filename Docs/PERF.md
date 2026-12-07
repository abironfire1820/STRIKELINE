# PERF

Hard budgets of PRD §4.4 and the release gates of PRD §1.1. Nothing here is measured yet: a value is only
written when a tool produced it. `NOT MEASURED` is the honest default.

## Release gates (PRD §1.1)

| ID | Limit | Measured | State |
|---|---|---|---|
| S1 | cold start → main menu ≤ 6 s | — | NOT MEASURED |
| S2 | 4v4 median ≥ 55 FPS, 1 % low ≥ 30 FPS (Medium) | — | NOT MEASURED |
| S3 | APK ≤ 90 MB | 33.6 MB (35,273,728 B, run 47843900019, **no assets yet**) | PASS at M0-setup, re-check after M7/M10 |
| S4 | RAM in match ≤ 700 MB | — | NOT MEASURED |
| S5 | two phones, 10 min, no disconnect (3 runs) | — | NOT RUN (user) |
| S6 | no T-pose / twisted limb / floating foot / detached gun | — | NOT VERIFIED (needs video) |
| S7 | FPS drop minute 1 → 10 ≤ 15 % | — | NOT MEASURED |

Reference phone for all of the above: see `DECISIONS.md` DEC-004 (Redmi 23106RN0DA, Android 15,
MT6768, ≈ 3.7 GB RAM).

## Frame budgets (4v4, Dustline Yard, Medium)

| Budget | Limit | Measured |
|---|---|---|
| Visible triangles | ≤ 130,000 | NOT MEASURED |
| Draw calls | ≤ 150 | NOT MEASURED |
| Materials in scene | ≤ 25 | NOT MEASURED |
| Character mesh | ≤ 7,000 tri, ≤ 65 bones, ≤ 4 influences | NOT MEASURED |
| Weapon mesh | ≤ 1,800 tri each | NOT MEASURED |
| Map | ≤ 60,000 tri, ≤ 120 MeshInstance3D, one atlas | NOT MEASURED |
| Per-frame GDScript allocations | 0 | NOT MEASURED |
| Match scene load | ≤ 4 s | NOT MEASURED |

## APK size plan (PRD §19.3)

| Part | Estimate | Real |
|---|---|---|
| Engine | 25–30 MB | **33.6 MB** (whole APK, arm64-v8a template + project data, run 47843900019) |
| Characters + weapons | ≈ 4 MB | — |
| Animations | ≈ 6 MB | — |
| Audio | ≈ 12 MB | — |
| Map | ≈ 3 MB | — |
| UI | ≈ 2 MB | — |
| **Total** | **≤ 90 MB** | **33.6 MB at setup, no assets yet** |

## Weapon TTK table (computed from `Data/weapons.json`)

Computation rules: hits = ceil(100 ÷ (dmg × pellets)); interval = 60/rpm; pump/bolt use
`max(cycle_time, 60/rpm)` (DEC-005); burst-3 uses a 0.12 s lockout instead of the interval after every
third shot (DEC-006). The automated test of §11.1 is added with the weapons milestone (M5/M6).

| Weapon | Class | Hits | TTK (s) | Target (s) | Δ |
|---|---|---|---|---|---|
| Sparrow P | pistol | 5 | 0.600 | 0.60 | 0.000 |
| Hornet M | pistol | 8 | 0.600 | 0.60 | 0.000 |
| Magnum 357 | pistol | 2 | 0.500 | 0.50 | 0.000 |
| Wasp 9 | smg | 6 | 0.333 | 0.33 | +0.003 |
| Viper K | smg | 6 | 0.400 | 0.40 | 0.000 |
| Jackal 45 | smg | 5 | 0.369 | 0.37 | −0.001 |
| Kestrel AR | ar | 4 | 0.300 | 0.30 | 0.000 |
| Falcon 7 | ar | 3 | 0.267 | 0.27 | −0.003 |
| Raven C | ar | 4 | 0.273 | 0.27 | +0.003 |
| Condor B | ar (burst3) | 4 | 0.280 | 0.28 | 0.000 |
| Bison LMG | lmg | 4 | 0.277 | 0.28 | −0.003 |
| Lynx DMR | dmr | 2 | 0.250 | 0.25 | 0.000 |
| Osprey SLR | dmr | 2 | 0.286 | 0.29 | −0.004 |
| Harrier SR | sniper | 2 | 1.333 | 1.33 | +0.003 |
| Boar 12 | shotgun | 2 | 0.857 | 0.86 | −0.003 |
| Badger S | shotgun | 2 | 0.300 | 0.30 | 0.000 |
| Mole DB | shotgun | 2 | 0.500 | 0.50 | 0.000 |

Balance defects (TTK < 0.25 s or > 1.2 s, sniper exempt): **none** at the design numbers.
