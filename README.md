# AquaPet — Aquarium Management App

**Name:** Abirami

## App Name

**AquaPet** (package id: `com.example.aquapet`, version `1.0.0+1`)

## Description

AquaPet is an offline-first aquarium management mobile application built with Flutter for fish keepers. It helps hobbyists track their aquariums, monitor water quality, stay on top of maintenance schedules, and check whether new fish are compatible with their tank — all without an account or an internet connection.

Key features:

- **Aquarium management:** Create, edit, switch, and delete multiple aquariums (name, water volume in litres, species/target settings) with no data bleed between tanks.
- **Water quality tracking:** Log manual pH, ammonia (ppm), and temperature (°C) readings with automatic **Good / Watch / Danger** status, status chips, trend sparklines, and per-tank reading history.
- **Partial water changes:** Schedule partial water changes, compute next-due dates, use the percentage-to-litres volume calculator, and record water-change logs.
- **Feeding schedules:** Configure feeding recurrence and times, view a daily checklist, and mark feedings complete with one tap and feeding history.
- **Fish compatibility checker:** Bundled catalogue (`fish_catalog.json`) with pre-add preview and specific verdicts based on temperature/pH overlap, temperament, schooling needs, minimum tank volume, and problem species pairs (with an acknowledged override option).
- **Alerts and settings:** Automatic alerts for out-of-range water parameters, overdue feeding/water changes, and compatibility conflicts (with snooze and rule toggles), plus settings for units, Material 3 light/dark theme, JSON export/import backup, and sample tank data.
- **Navigation & UX:** Five-tab bottom navigation (**Today**, **Water**, **Feeding**, **Fish**, **Alerts** with a badge count, plus **Settings** from the app bar) with form validation, friendly empty states, and local persistence across app restarts.

## Outcome

When opened, AquaPet launches straight into a clean, offline-capable aquarium dashboard with no login screen, five bottom navigation tabs, and Material 3 light/dark theming. Users can add a tank, log water readings and see immediate Good/Watch/Danger feedback, manage feeding and water-change schedules, check fish compatibility, and review alerts; all data persists locally after closing and reopening the app.

Verified deliverables:

- **Release APK:** [`apk/aquapet-1.0.0.apk`](apk/aquapet-1.0.0.apk) — 49.05 MiB (51,437,438 bytes), signed and verified (`apksigner` v2), also [downloadable from GitHub](https://github.com/abirami25bsccs-cpu/mock-01/raw/main/apk/aquapet-1.0.0.apk).
- **Release App Bundle:** `apk/aquapet-1.0.0.aab` — 48.62 MiB (50,986,571 bytes), kept locally for Play Console upload.
- **Code quality & tests:** `flutter analyze` reports *No issues found!* and `flutter test` passes all **35** unit and widget tests (including modal-sheet save/persistence regression tests).
- **On-device verification:** Tested on an Android 12 (API 31, x86_64) emulator — install, launch, add aquarium, log reading, and persistence after force-stop/relaunch verified with zero uncaught exceptions.
- **Screenshots & docs:** Six real Chrome screenshots in `assets/screenshots/`, milestone plan in `IMPLEMENTATION_PLAN.md`, build/verification details in `BUILD_VERIFICATION.md`, and commit progression history in `CHANGELOG.md`.

## Technologies Used

- **Framework & language:** Flutter `3.50.4` and Dart `3.14.4` (SDK constraint `^3.14.4`), targeting Android and web (Chrome preview).
- **UI & design:** Material 3 (`material_ui` `^1.1.0`, Material icons), custom widgets (status chips, trend sparklines, modal sheets), light and dark themes.
- **Local storage & data:** `shared_preferences` `2.5.6` with JSON serialization for offline-first persistence; bundled JSON asset `Source-Code/assets/data/fish_catalog.json` for the fish catalogue; pure-Dart domain services for water quality, schedules, compatibility, and alerts.
- **Other packages:** `cupertino_icons` `^1.0.8`; `flutter_lints` `^6.0.0` for static analysis.
- **Testing & verification:** `flutter_test` (unit and widget tests), `flutter analyze`, Android Debug Bridge (`adb`), `aapt` and `apksigner` for APK inspection and signature verification, and Android Emulator for on-device testing.
- **Build, CI & tooling:** Android Gradle build (JDK 21 Temurin, Android SDK platform 36 / build-tools 36, minSdk 24, targetSdk 36), Git and GitHub, GitHub Actions (`.github/workflows/android-release.yml` on `ubuntu-latest` to build signed release APK and AAB where local Windows Smart App Control blocks `gen_snapshot.exe`), and Python/PowerShell helper scripts including the `commit-progression-changelog-builder` skill.

## Future Enhancements

- **Local push notifications:** Integrate `flutter_local_notifications` (with runtime permission handling) for scheduled feeding, water-change, and water-quality reminders in addition to in-app alerts.
- **Scalable storage & richer analytics:** Offer an optional `sqflite` storage backend for very large reading histories, multi-parameter trend charts, and CSV/PDF export of logs.
- **Broader water chemistry & species catalogue:** Support additional parameters (nitrite, nitrate, general/carbonate hardness) and expand the bundled fish compatibility catalogue with custom species entries.
- **Optional cloud backup/sync:** Keep offline-first operation by default while adding opt-in encrypted cloud backup and multi-device sync.
- **Play Store & iOS distribution:** Generate a dedicated upload keystore with Play App Signing and upload `aquapet-1.0.0.aab` to Google Play Console, and extend platform support to iOS.

## Name

**Abirami**
