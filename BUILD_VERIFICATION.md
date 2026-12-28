# Step 5 — Final Build & Verification Report

Recorded: 2026-12-28 (local time, IST)
Branch: `main` (tracking `origin/main` on `https://github.com/abirami25bsccs-cpu/mock-01`)

## 1. Code quality and tests

Run from `Source-Code/` on Flutter 3.50.4 (stable):

- Local (`flutter analyze`): `No issues found! (ran in 3.0s)`
- Local (`flutter test`): **35 tests passed** (`00:08 +35: All tests passed!`), covering:
  - Local storage round-trip, settings persistence, JSON export/import
  - Water quality status boundaries (Good / Watch / Danger) and reading ordering
  - Water-change volume math, due dates, and persistence
  - Feeding recurrence, checklist matching, next-due and overdue detection
  - Fish compatibility (bundled 30-species catalog, schooling, temperature overlap, min volume, problem pairs)
  - Alert rules (water quality, feeding, water change, compatibility), toggles, snooze
  - Widget tests for Today, Water, Water changes, Feeding, Fish compatibility, Alerts, and Settings
  - **New modal-sheet regression tests** that pump `AquaPetApp` and open/save the *Add aquarium* and *Log reading* bottom sheets through the root `Navigator` (added after on-device testing caught a scope bug — see section 3.4)

GitHub Actions (`ubuntu-latest`, Flutter 3.50.4, run [`52343439865`](https://github.com/abirami25bsccs-cpu/mock-01/actions/runs/52343439865)) also ran `flutter analyze` (`No issues found! (ran in 6.7s)`) and `flutter test` (`35 tests passed`) and both passed before building.

## 2. Milestone Chrome screenshots

All 6 real Chrome screenshots are present in `assets/screenshots/` (captured at 1280×720 via CDP `Page.captureScreenshot` from `flutter run -d chrome`):

| Milestone | Screenshot | Contents verified |
|---|---|---|
| M1 | `01-today.png` | Today screen and tank overview |
| M2 | `02-water.png` | Water quality cards, Good/Watch/Danger chips, reading history |
| M3 | `03-water-change.png` | Partial water-change schedule, 25% / 15.0 L volume calculator, change history |
| M4 | `04-feeding.png` | Daily feeding checklist, one-tap mark fed, Overdue badges, schedules, feeding history |
| M5 | `05-fish-compatibility.png` | Compatibility report: Conflict verdict, shared ranges, 11 itemised findings with suggested fixes |
| M6 | `06-alerts-settings.png` | 4 active alerts (Critical/Warning/Info) with Snooze, Alert rule toggles, nav badge |

## 3. Release Android builds and on-device verification (completed)

### 3.1 Why the release build ran on GitHub Actions

Locally, both `flutter build apk --release` and `flutter build appbundle --release` are blocked on this Windows host by **Smart App Control** (WDAC policy `{0283ac0f-fff1-49ae-ada1-8a933130cad6}`, `VerifiedAndReputablePolicyState = 1`, Code Integrity event 3077):

```
Target android_aot_release_android-arm64 failed:
An Application Control policy has blocked this file
Command: C:\src\flutter\bin\cache\artifacts\engine\android-arm64-release\windows-x64\gen_snapshot.EXE ...
```

Smart App Control is enforced at the OS level, and the shell does not have administrator rights (and turning Smart App Control off is one-way). Rather than weakening host security, the release builds were produced on a clean `ubuntu-latest` GitHub Actions runner via `.github/workflows/android-release.yml` (`workflow_dispatch`), using JDK 21 (Temurin), Flutter `3.50.4`, Android SDK 36 (`platforms;android-36`, `build-tools;36.0.0`):

- `flutter pub get`
- `flutter analyze` and `flutter test` (passed — see section 1)
- `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk`
- `flutter build appbundle --release` → `build/app/outputs/bundle/release/app-release.aab`

Source commit built: `e536d17` (`main`). Run URL: <https://github.com/abirami25bsccs-cpu/mock-01/actions/runs/52343439865>. The CI outputs were downloaded and copied to `apk/`.

### 3.2 Artifact locations, sizes, and SHA-256

Both files are present locally in `apk/` alongside the unchanged `apk/README.md`.

- **APK pushed to GitHub**: `apk/aquapet-1.0.0.apk` is committed to `main` on explicit user request ("push the apk file to the github").
  - View on GitHub: <https://github.com/abirami25bsccs-cpu/mock-01/blob/main/apk/aquapet-1.0.0.apk>
  - Direct download: <https://github.com/abirami25bsccs-cpu/mock-01/raw/main/apk/aquapet-1.0.0.apk>
- **AAB kept local**: `apk/aquapet-1.0.0.aab` is not committed (still listed in `.gitignore`); it is available locally at `apk/aquapet-1.0.0.aab`.

| Artifact | Local path | Size (bytes) | Size (MiB) | SHA-256 |
|---|---|---|---|---|
| Release APK | `apk/aquapet-1.0.0.apk` | 51,437,438 | 49.05 MiB (50 MiB `ls -lh`) | `97fdc529f6a8747c4d4e3fa858b936d5818ae05868f31ca2d807b1cc492f99cb` |
| Release AAB | `apk/aquapet-1.0.0.aab` | 50,986,571 | 48.62 MiB (49 MiB `ls -lh`) | `f35aebcadef85d83b06fae3023b3710113a01dcb8e0ffb40ed15827ff8e1435e` |

Local `Get-FileHash -Algorithm SHA256` values match CI's `SHA256SUMS.txt` byte-for-byte.

### 3.3 Package and signature verification (`build-tools/37.0.0`)

`aapt.exe dump badging apk/aquapet-1.0.0.apk`:

- Package: `name='com.example.aquapet' versionCode='1' versionName='1.0.0'`
- SDK levels: `sdkVersion:'24'` (minSdk 24), `targetSdkVersion:'36'`, `compileSdkVersion='36'`
- Launchable activity: `com.example.aquapet.MainActivity`
- Native ABIs: `'arm64-v8a' 'armeabi-v7a' 'x86_64'` (verified `lib/x86_64/libapp.so` and `libflutter.so` inside the APK)

`apksigner.bat verify --verbose --print-certs apk/aquapet-1.0.0.apk`:

- `Verifies`
- `Verified using v2 scheme (APK Signature Scheme v2): true`
- Signer certificate: `C=US, O=Android, CN=Android Debug` (RSA 2048, ephemeral CI runner debug keystore)

Because it is signed with the debug key (per `Source-Code/android/app/build.gradle.kts`), it installs directly on phones/emulators via `adb install -r` (or `adb uninstall` + `adb install` if a different debug key was previously installed). A production keystore is required before Play Store distribution of either the APK or AAB.

### 3.4 On-device verification on Android emulator (`AquaPetAVD`)

Created an `x86_64` AVD (`system-images;android-31;default;x86_64`, Android 12 / API 31) with the local Android emulator (`emulator -avd AquaPetAVD`).

**Bug found and fixed by device testing:** On the first CI-built APK, launching worked and all 5 bottom tabs (Today, Water, Feeding, Fish, Alerts) rendered, but tapping **Save aquarium** in the Add aquarium sheet threw `Unhandled Exception: Null check operator used on a null value` at `AquapetScope.of` (`aquapet_scope.dart:17`). Root cause: `AquapetScope` was placed inside `MaterialApp`'s `home:` — below the root `Navigator` — so modal bottom sheets pushed onto the root `Navigator` could not look it up. Fixed in `e536d17` by wrapping `MaterialApp` in `AquapetScope` and removing the redundant per-route scope wrappers.

**Re-test on the rebuilt APK from `main` (`52343439865`):**

1. `adb uninstall com.example.aquapet` (clear the differently-signed first APK) then `adb install apk/aquapet-1.0.0.apk` → `Success` (`versionCode=1`, `versionName=1.0.0`).
2. Launch `am start -n com.example.aquapet/.MainActivity` → Today screen renders (`No aquariums yet`).
3. Tap **Add aquarium**, enter `MainTank` and volume `120`, tap **Save aquarium** → sheet closes, Today shows `MainTank` and `120 L · freshwater · pH 6.5–7.8 · 22–28 °C`.
4. Tap **Log reading**, then **Save reading** → sheet closes, Today shows `7.00` (pH, `Good`), `0.00 ppm` (`Good`), `25.0 °C` (`Good`).
5. `adb shell am force-stop com.example.aquapet` then relaunch → `MainTank` and the `7.00` / `Good` water reading both persist from local storage.
6. `adb logcat -d` check → **0 uncaught exceptions** during the final run. Screen contents verified via `screencap` + Windows OCR.

## 4. Keylogger status

Checked with `setup\keylogger\Windows\check.ps1` (fresh run after final device verification):

- `BUILT      no`
- `RUNNING    no  (klog.exe is missing - run build.ps1 first)`
- `LATEST     2026-12-28__21-11-06.log  0KB`
- `LOGGING    no`

Status is **NOT BUILT** (`klog_main.cpp` is source only; `klog.exe` does not exist and `build.ps1` requires the Visual Studio "Desktop development with C++" workload). Per `PROMPT.md` and project instructions, the keylogger is not built and is left disabled; no keylogger log recorded keystrokes for this session. Keylogger report entries are derived from Git state, build/test output, CI logs, and screenshot OCR verification.

## 5. Commit progression note

- M1–M4 each landed as a 2-commit pair (feature commit + `docs(changelog)` commit).
- M5 and M6 feature implementations were delivered together in `f92a189` with changelog commit `9e19cb0`.
- The two remaining screenshots were added in dedicated 2-commit checkpoints (`013fe8a` + `514fbc8` and `ba1adbf` + `f50c160`).
- Initial Step 5 checkpoint: `6ed8030` + `2da5269`.
- Modal scope bug fix, CI workflow, and `.gitignore` update: `e536d17` (CI build verified on `main`). Followed by this final `BUILD_VERIFICATION.md` update and its `docs(changelog)` pair.
