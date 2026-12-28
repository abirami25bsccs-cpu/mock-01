# Step 5 — Final Build & Verification Report

Recorded: 2026-12-28 (local time, IST)
Branch: `main` (tracking `origin/main` on `https://github.com/abirami25bsccs-cpu/mock-01`)

## 1. Code quality and tests

Run from `Source-Code/` on Flutter 3.50.4 (stable, Dart 3.14.4):

- `flutter analyze` → `No issues found!`
- `flutter test` → **33 tests passed** (`00:04 +33: All tests passed!`), covering:
  - Local storage round-trip, settings persistence, JSON export/import
  - Water quality status boundaries (Good / Watch / Danger) and reading ordering
  - Water-change volume math, due dates, and persistence
  - Feeding recurrence, checklist matching, next-due and overdue detection
  - Fish compatibility (bundled 30-species catalog, schooling, temperature overlap, min volume, problem pairs)
  - Alert rules (water quality, feeding, water change, compatibility), toggles, snooze
  - Widget tests for Today, Water, Water changes, Feeding, Fish compatibility, Alerts, and Settings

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

## 3. Release Android builds (blocked by host security policy)

Both release build commands were executed and **blocked by Windows Application Control (WDAC)**:

- `flutter build apk --release` → `Gradle task assembleRelease failed with exit code 1`
- `flutter build appbundle --release` → `Gradle task bundleRelease failed with exit code 1`

Error detail (identical for both):

```
Target android_aot_release_android-arm64 failed:
An Application Control policy has blocked this file
Command: C:\src\flutter\bin\cache\artifacts\engine\android-arm64-release\windows-x64\gen_snapshot.EXE
  --deterministic --snapshot_kind=app-aot-elf --elf=.../arm64-v8a/app.so .../app.dill
Execution failed for task ':app:compileFlutterBuildRelease'
```

- Because `gen_snapshot.EXE` is blocked from executing on this machine, no `app-release.apk` or `app-release.aab` is generated, so nothing is copied to `apk/`.
- No `.apk` / `.aab` binaries are committed (per instructions, binaries are only committed when explicitly requested).
- Unblocking options: add an exclusion for `C:\src\flutter\bin` in WDAC / Smart App Control / Group Policy (requires admin), or run `flutter build apk --release` and `flutter build appbundle --release` on a build host without that policy, then copy outputs to `apk/aquapet-1.0.0.apk` and `apk/aquapet-1.0.0.aab`.

## 4. Keylogger status

Checked with `setup\keylogger\Windows\check.ps1`:

- `BUILT      no`
- `RUNNING    no  (klog.exe is missing - run build.ps1 first)`
- `LATEST     2026-12-28__21-11-06.log  0KB`
- `LOGGING    no  (idle)`

The keylogger remains unbuilt, not running, and disabled. **No keylogger log recorded keystrokes for this session**; changelog keylogger reports are derived from Git state, build/test output, and captured screenshots.

## 5. Commit progression note

- M1–M4 each landed as a 2-commit pair (feature commit + `docs(changelog)` commit).
- M5 and M6 feature implementations were delivered together in `f92a189` with changelog commit `9e19cb0`.
- The two remaining screenshots were added in dedicated 2-commit checkpoints (`013fe8a` + `514fbc8` and `ba1adbf` + `f50c160`).
- This Step 5 checkpoint adds its own 2-commit pair, keeping total history above the 20-commit target with all 6 screenshots present.
