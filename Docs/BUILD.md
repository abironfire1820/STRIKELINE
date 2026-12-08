# BUILD

Two builds exist: **CI** (the one the player installs) and a **local headless** build used for tests.

---

## 1. CI build (the only build that produces the APK)

**State on 2026-12-07:** the repository exists (`github.com/abironfire1820/STRIKELINE`, private), the setup
and PRD v1.1 commits are pushed, and the pipeline is proven end to end: checkout → SDK → Godot + templates
(SHA-512 verified) → asset licence check → import → APK export → APK inspection → 90 MB gate → artifact
`Strikeline-v<n>`. The only red step is **Headless tests**, which fails on purpose until `Tests/run_all.gd`
exists (milestone M0 code).

`.github/workflows/android.yml` runs on every push to `main`, on pull requests, and on manual run.
It checks the asset licences, imports the project, runs the headless tests, exports a debug-signed
arm64 APK, checks the size, and uploads `Strikeline-v<run>.apk` + `Docs/PERF.md` as artifacts.

### Versions

| Item | Value | Verified? |
|---|---|---|
| Godot | `4.5-stable` (SHA-512 pinned in the workflow) | **yes** — both SHA-512 checks printed `OK` in CI run 47843900019 |
| Java | 17 (temurin) | yes |
| Build-tools | `34.0.0` (used for `aapt2`, not for the export) | **yes** — installed on the runner |
| Platform | `android-34` | **yes** — installed on the runner |
| NDK | not needed (`use_gradle_build=false`) | yes |
| min / target SDK in the APK | **24 / 35** | **yes** — `aapt2 dump badging` of the built APK (DEC-024) |
| Architectures | arm64-v8a only | **yes** — `native-code: 'arm64-v8a'` |
| Permissions in the APK | exactly 4 LAN permissions | **yes** — dumped from the APK |
| Export | `--export-debug "Android"` | **yes** — 35,273,728 bytes = 33.6 MB (DEC-025) |

The runner image already contains the Android SDK, so the workflow no longer uses
`android-actions/setup-android` (it fails on that image with `Failed to find package 'tools'`);
`sdkmanager` is called directly. Everything configurable is an `env:` value at the top of the workflow.

### That the repository is SHA-256 (important)

`github.com/abironfire1820/STRIKELINE` was created with the **SHA-256** object format. `actions/checkout@v4`
cannot fetch such a repository (`couldn't find remote ref <64-hex sha>`), so the workflow clones with
`git clone --branch "${GITHUB_REF_NAME}"` and the workflow token instead. Do not "simplify" that step back
to `actions/checkout` unless the repository was re-created as SHA-1.

### Steps in the job

1. checkout → 2. Java 17 → 3. Android SDK + build-tools/platform → 4. cached Godot editor + export
templates (SHA-512 verified) → 5. `Tools/check_assets.py` → 6. `--import` → 7. headless tests
(`Tests/run_all.gd`, non-zero exit fails the job) → 8. keystore (GitHub secret `ANDROID_KEYSTORE_BASE64`
or a generated debug key) → 9. `--export-debug "Android" build/Strikeline.apk` → 10. `aapt2 dump badging`
prints package, SDK levels, ABI and permissions → 11. size gate 90 MB → 12. upload artifacts.

### Signing secrets (optional)

| Secret | Content |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | base64 of the single test keystore, alias `androiddebugkey`, password `android`; a backup lives in `Download/strikeline_keystore/`. CI sets `version/code` to the run number so APKs update in place |

Without the secret the job signs with a throwaway debug key — fine for testing, not for a store upload.

---

## 2. Doing it from a phone browser only (beginner steps)

You need: the GitHub app or a mobile browser, and the project folder on the phone
(`/storage/emulated/0/Download/langame`).

1. **Create the repository.** In the browser open `github.com`, tap **+** → **New repository**, name it
   `strikeline`, choose **Private** (the APK is yours), do **not** add a README, tap **Create repository**.
2. **Upload the project.** On the empty repository page tap **uploading an existing file**. In the phone
   file picker go to `Download/langame`, select everything (folders included) and upload. If the picker
   refuses folders, install the GitHub app and use **Repository → Add file → Upload files**, which accepts
   folders on Android.
3. **Repeat for the hidden folders.** `.github/` starts with a dot and some pickers hide it. If the
   workflow file did not arrive, open **Add file → Create new file**, type
   `.github/workflows/android.yml`, paste the file's contents, **Commit**.
4. **Run the build.** Tap the **Actions** tab → **android** → **Run workflow** → **Run workflow** (green).
   The first run takes 10–20 minutes (downloads Godot + templates).
5. **Get the APK.** When the run turns green, open it, scroll to **Artifacts**, tap
   `Strikeline-v<n>` to download the ZIP, then open it with a file manager and tap `Strikeline.apk`.
   Android asks to allow installing from this app — allow it once.
6. **If the run fails.** Open the red step, read the last 20 lines, and send them to the agent. The two
   usual causes are an SDK version (fix the `env:` values) and a missing `Tests/run_all.gd`.

---

## 3. Local headless build (tests only, no APK)

This machine cannot export an APK (no Android SDK, no export templates) but **can run GDScript headless**,
which is what the tests need.

```sh
# Godot 4.5 arm64 lives inside the proot Ubuntu container (DEC-010)
proot-distro login ubuntu -- /root/godot-build/Godot_v4.5-stable_linux.arm64 --version
# -> 4.5.stable.official.876b29033

# run a headless script (this is how every test is run locally)
proot-distro login ubuntu -- bash -lc 'cd /storage/emulated/0/Download/langame && GODOT_SILENCE_ROOT_WARNING=1 /root/godot-build/Godot_v4.5-stable_linux.arm64 --headless --path . --script res://Tests/run_all.gd'
```

**Known quirk:** inside proot, `--headless --import` (and the editor import path) ends with
`double free or corruption (out)` after writing `.godot/`. A plain `--headless --script` run does **not**
crash (verified: it reads and parses all nine `Data/*.json` and exits 0). So local work uses scripts only;
the real import step belongs to CI.


**No pixels:** there is no GPU and no display server in this environment, so no screenshot, no clip
gallery PNG and no video can be produced locally. Visual claims stay `NOT VERIFIED` until the user films
the phone (PRD §20.2).

**No local APK yet:** the Ubuntu container already carries an Android SDK (`build-tools 36.0.0`,
`platforms android-36 / android-37.0`, `NDK 28.2.13676358`) but **no Godot export templates**
(`~/.local/share/godot/export_templates/` is empty), so the export step needs a one-time template download
before an APK can be produced on the phone. Until then the APK comes from CI.

---

## 4. Export preset facts

| Key | Value |
|---|---|
| package | `com.strikeline.game` (also in `Data/game.json`) |
| format | APK |
| orientation | sensor-landscape, immersive |
| permissions | INTERNET, ACCESS_NETWORK_STATE, ACCESS_WIFI_STATE, CHANGE_WIFI_MULTICAST_STATE — nothing else |
| excluded from the APK | `Tools/*`, `Tests/*`, `Docs/*`, `Preview/*`, `.github/*`, `*.md` |
