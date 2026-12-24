# AquaPet — Implementation Plan

> Step 2 of the Common-Template workflow (`PROMPT.md`). Written for approval before any app code is created in `Source-Code/`.
> Working folder for the Flutter project: `Source-Code/` (`com.example.aquapet`).

## 1. Goal

| Field | Definition |
|---|---|
| **App name** | AquaPet |
| **Statement** | AquaPet is an offline-first aquarium management application for fish keepers. It helps hobbyists record manual water tests, plan feedings and partial water changes, check fish species compatibility, and stay alerted when tank conditions drift out of safe range. |
| **Outcome** | Opening AquaPet shows the selected tank's health at a glance — latest manual pH / ammonia / temperature readings with status, due feedings and partial water changes, active water-quality alerts, and the tank's compatibility verdict — with all data stored locally on the device and every feature usable offline. |

App rules inherited from the template: Material 3 light + dark theme, bottom navigation, offline-first local persistence, **no login** (not required by the Statement), 6 commit-ready milestones (M1–M6), one real Chrome screenshot per milestone.

## 2. Functional requirements

| ID | Requirement | Details |
|---|---|---|
| **F-01** | Aquarium management | Create/edit/delete multiple tanks: name, volume (L / gal), water type (freshwater / saltwater), start date, and editable safe target ranges for pH, ammonia, temperature. Tank selector on `Today`; per-tank data isolated. |
| **F-02** | Manual pH, ammonia & temperature tracking | Log a reading by hand: timestamp, **pH**, **ammonia (NH₃/NH₄⁺, ppm)**, **temperature (°C / °F)**, optional note. Defaults for freshwater tropical: pH `6.5–7.8`, ammonia `0 ppm` (watch `0.01–0.25`, danger `>0.25`), temperature `22–28 °C`; targets editable per tank. Each reading is evaluated to **Good / Watch / Danger**. |
| **F-03** | Reading history | Chronological history per tank with filter by parameter and date; latest-vs-previous delta; simple trend sparkline drawn with `CustomPainter` (no chart package). |
| **F-04** | Water quality alerts | Derived locally from readings and schedules: pH/ammonia/temperature out of range or trending toward a limit, overdue feeding, overdue partial water change, fish compatibility conflict. Severity **Critical / Warning / Info**, in-app `Alerts` screen with count badge, dismiss/snooze, and rule toggles. |
| **F-05** | Feeding schedules | Per-tank schedules: food/type, amount, times per day, days of week, active/paused. Daily due checklist, one-tap **Mark fed** → `FeedingLog` with timestamp and actual amount, next-due calculation, feeding history. |
| **F-06** | Partial water change schedules | Interval (weekly / biweekly / custom N days), default change percentage (e.g. 25%), **volume calculator** (`tank volume × %` in L/gal), dechlorinator and temperature-match reminders. Log actual partial changes: date, % or litres, products, gravel vacuum, notes; history and next-due date computed from last completed change. |
| **F-07** | Fish species compatibility checking | Bundled offline species dataset (`assets/data/fish_catalog.json`) with common/scientific name, min tank volume, temperature range, pH range, schooling minimum, temperament, adult size, swimming level, diet, known incompatibility notes. Tank roster (species + count + nickname). Pure-Dart rules engine checks temperature/pH overlap, min volume, schooling minimums, temperament conflicts, and explicit problem pairs. Returns **Compatible / Caution / Conflict** with itemised reasons and suggested fixes; **pre-add preview** with acknowledged override. |
| **F-08** | Offline local storage | 100% offline-first, no login, no network dependency. `LocalStorageService` over `shared_preferences` (versioned JSON per tank/entity), swappable to `sqflite` later without touching UI. JSON export/import backup + "Load sample tank" in Settings. |

Out of scope for v1 (documented as extensions): nitrite/nitrate/phosphate logging, local push notifications, photo storage, cloud sync, multi-user accounts.

## 3. Screens and bottom navigation

**Bottom navigation (5 items):** `Today` · `Water` · `Feeding` · `Fish` · `Alerts`. Settings is reached from the app-bar icon on `Today`.

| Screen | One-line purpose |
|---|---|
| `TodayScreen` | Tank selector, latest pH / ammonia / temperature status, due feedings and water change, active alerts, quick-log buttons |
| `TankEditorSheet` | Create/edit aquarium name, volume, water type, and safe target ranges |
| `WaterScreen` | Manual reading history, parameter status cards, trend sparklines, "Log reading" action |
| `WaterReadingSheet` | Manual entry of pH, ammonia, temperature (+ note) |
| `WaterChangeScreen` | Partial water change schedule, volume calculator, "Log water change", history |
| `FeedingScreen` | Feeding schedules by time, due checklist, mark-fed, feeding history |
| `FeedingScheduleSheet` | Add/edit food, amount, times, days of week, pause |
| `FishScreen` | Tank fish roster, add fish with live compatibility preview |
| `CompatibilityScreen` | Itemised compatibility verdict, reasons, and suggested actions |
| `AlertsScreen` | Active water-quality / schedule / compatibility alerts, actions, snooze, rule toggles |
| `SettingsScreen` | Units (°C/°F, L/gal), light/dark/system theme, JSON export/import, sample tank, reset |

## 4. Data model and offline persistence

All models are immutable Dart classes with `toJson()` / `fromJson()` and `copyWith()`.

| Entity | Key fields |
|---|---|
| `Aquarium` | `id`, `name`, `volumeLitres`, `waterType`, `startedOn`, `targetPhMin/Max`, `targetAmmoniaMax`, `targetTempMinC/MaxC` |
| `WaterReading` | `id`, `aquariumId`, `recordedAt`, `ph`, `ammoniaPpm`, `temperatureC`, `note` |
| `FeedingSchedule` | `id`, `aquariumId`, `foodName`, `amount`, `timesOfDay`, `daysOfWeek`, `isPaused` |
| `FeedingLog` | `id`, `scheduleId`, `aquariumId`, `fedAt`, `actualAmount`, `note` |
| `WaterChangeSchedule` | `id`, `aquariumId`, `intervalDays`, `percent`, `lastCompletedAt`, `isPaused` |
| `WaterChangeLog` | `id`, `aquariumId`, `changedAt`, `percent`, `litresChanged`, `products`, `gravelVacuum`, `note` |
| `FishSpecies` (catalogue) | `id`, `commonName`, `scientificName`, `minVolumeLitres`, `tempMinC/MaxC`, `phMin/Max`, `schoolingMin`, `temperament`, `adultSizeCm`, `swimLevel`, `diet`, `incompatibleWith`, `notes` |
| `TankFish` | `id`, `aquariumId`, `speciesId`, `count`, `nickname`, `addedOn`, `overrideAcknowledged` |
| `AppSettings` | `temperatureUnit`, `volumeUnit`, `themeMode`, `enabledAlertRules` |

**Persistence approach (offline-first):**
- `LocalStorageService` wraps `shared_preferences` (v2.5.6, already in the local pub cache) with a versioned root key `aquapet.v1.state` holding JSON maps for tanks, readings, schedules, logs, roster, and settings.
- All writes go through `AquapetController` (single source of truth) → `LocalStorageService.save()`; UI reads from ` AquapetController` via `ChangeNotifier` / `ListenableBuilder`.
- Alerts are **derived on read** by `AlertService` from current readings, schedules, and compatibility results — never stale persisted records.
- Settings offers JSON export (share/save file via `path_provider` + `dart:io` or text copy) and import with validation, so a user can back up and restore without any cloud service.

## 5. Application architecture

Layered, testable, dependency-light architecture:

```
Presentation  screens/ + widgets/     Material 3 UI, forms, sheets, NavigationBar
     │
State         state/aquapet_controller.dart   ChangeNotifier, orchestrates load/save/mutations
     │
Domain        services/               Pure Dart: range evaluation, due-date math,
     │                                compatibility rules, alert rules (100% unit-testable)
Data          data/                   LocalStorageService (shared_preferences JSON) +
     │                                FishCatalogRepository (bundled asset JSON)
Models        models/                 Immutable value objects + JSON serialization
```

**Dependencies:** Flutter template defaults (`flutter` SDK, `material_ui`, `cupertino_icons`, `flutter_test`, `flutter_lints`) + `shared_preferences`. No chart, state-management, or networking packages required for M1–M6.

**Folder-by-folder `Source-Code/` structure:**

```
Source-Code/
├── assets/data/fish_catalog.json       # bundled offline species dataset (registered in pubspec.yaml)
├── test/
│   ├── storage_test.dart
│   ├── water_quality_service_test.dart
│   ├── schedule_service_test.dart
│   ├── compatibility_service_test.dart
│   └── alert_service_test.dart
└── lib/
    ├── main.dart
    ├── app/
    │   ├── aquapet_app.dart            # MaterialApp, theme, bottom-nav shell
    │   └── theme.dart                  # M3 ColorSchemes + light/dark
    ├── models/
    │   ├── aquarium.dart
    │   ├── water_reading.dart
    │   ├── feeding_schedule.dart
    │   ├── feeding_log.dart
    │   ├── water_change.dart
    │   ├── fish.dart                   # FishSpecies + TankFish
    │   └── app_settings.dart
    ├── data/
    │   ├── local_storage_service.dart
    │   └── fish_catalog_repository.dart
    ├── services/
    │   ├── water_quality_service.dart  # pH / ammonia / temp evaluation + trends
    │   ├── schedule_service.dart       # feeding & partial water-change due dates + volume
    │   ├── compatibility_service.dart  # pure Dart species rules engine
    │   └── alert_service.dart          # derives List<Alert>
    ├── state/
    │   └── aquapet_controller.dart
    ├── screens/
    │   ├── today_screen.dart
    │   ├── water_screen.dart
    │   ├── feeding_screen.dart
    │   ├── fish_screen.dart
    │   ├── alerts_screen.dart
    │   └── settings_screen.dart
    ├── widgets/
    │   ├── app_shell.dart              # NavigationBar (5 destinations)
    │   ├── parameter_card.dart
    │   ├── trend_sparkline.dart        # CustomPainter
    │   ├── alert_badge.dart
    │   ├── empty_state.dart
    │   └── sheets/
    │       ├── tank_editor_sheet.dart
    │       ├── water_reading_sheet.dart
    │       ├── feeding_schedule_sheet.dart
    │       └── water_change_sheet.dart
    └── utils/
        ├── date_time_helpers.dart
        └── units.dart
```

## 6. Theme and UX

- Material 3, light + dark + system (default system, manual override in Settings), aquatic teal/blue seed colour via `ColorScheme.fromSeed`.
- `NavigationBar` with 5 destinations and an alert count badge; mobile-first layout that also renders cleanly in Chrome at `--web-port=8080` for template screenshots.
- Clear status semantics: Good (green), Watch (amber), Danger (red) + icon/text, never colour alone.
- All forms validate numeric input (pH 0–14, ammonia ≥ 0, temperature plausible range) and show friendly empty states.

## 7. Implementation stages (milestones M1–M6)

Each milestone is a working, commit-ready increment verified with `flutter analyze` and `flutter test`, one real Chrome screenshot, and **2 commits through the commit agent** (change + `docs(changelog)`).

| Milestone | Delivers | Screenshot | Verification |
|---|---|---|---|
| **M1 — Foundation & tanks** | Scaffold Flutter project (`aquapet`, `com.example.aquapet`, `android,web`), M3 light/dark theme, 5-tab `AppShell`, `TodayScreen` empty state, `Aquarium` model + `LocalStorageService`, add/edit first tank | `assets/screenshots/01-today.png` | `flutter analyze` (0 errors), `flutter test` (storage round-trip) |
| **M2 — Water readings & history** | `WaterReading` model, manual pH / ammonia / temperature entry sheet, `WaterQualityService` status evaluation against tank targets, reading history + `TrendSparkline` | `assets/screenshots/02-water.png` | tests for Good/Watch/Danger boundaries and history ordering |
| **M3 — Partial water changes** | `WaterChangeSchedule` + `WaterChangeLog`, interval/next-due math, volume calculator, log form and history on `WaterChangeScreen` | `assets/screenshots/03-water-change.png` | tests for due date, percentage-to-litres, rounding |
| **M4 — Feeding schedules** | `FeedingSchedule` + `FeedingLog`, recurrence/due checklist on `FeedingScreen`, one-tap Mark fed, feeding history | `assets/screenshots/04-feeding.png` | tests for times/days recurrence and next-due calculation |
| **M5 — Fish compatibility** | Bundled `fish_catalog.json`, `FishCatalogRepository`, tank roster on `FishScreen`, pure-Dart `CompatibilityService`, pre-add preview + `CompatibilityScreen` report | `assets/screenshots/05-fish-compatibility.png` | tests for temp/pH overlap, schooling, temperament, problem pairs, min volume |
| **M6 — Alerts, settings & polish** | `AlertService` (out-of-range pH/ammonia/temp, overdue feeding/water change, compatibility conflicts), `AlertsScreen` + badge + snooze, `SettingsScreen` (units, theme, JSON export/import, sample data), final UX polish | `assets/screenshots/06-alerts-settings.png` | tests for all alert rules; full `flutter analyze` + `flutter test` |

**Step 1 / Step 2 / Step 3 / Step 5 checkpoints follow `PROMPT.md`:**
- Step 1 baseline audit commit (2 commits) — includes the pending `opencode.json` key decision (`"command"` vs `"commands"`).
- Step 2 this plan (2 commits) — current checkpoint.
- Step 3 `flutter create` + compiling skeleton + first push (2 commits).
- Step 5 final analyze/test, `flutter build apk --release` → copy to `apk/aquapet-1.0.0.apk`, `flutter build appbundle --release` → copy to `apk/aquapet-1.0.0.aab` (report sizes, do **not** commit binaries unless asked), Windows keylogger check (recommended: leave disabled), final commit + push (2 commits).
- **Total: 10 checkpoints × 2 commits = 20 commits, 6 screenshots.** Every commit waits for the user's `"Commit these files?"` reply; no staging, committing, or pushing without it.

## 8. Definition of done

1. Launches completely offline with no login and no network calls.
2. Multiple aquariums can be created, edited, switched, and deleted without data bleed.
3. Manual pH, ammonia, and temperature readings can be logged, reviewed in history, and shown with Good/Watch/Danger status and trends.
4. Feeding and partial water-change schedules show what is due, support one-tap completion logging, and compute the next due date (with water-change volume calculator).
5. Adding a fish species produces a specific compatibility verdict with reasons and an override option.
6. Water-quality, overdue-schedule, and compatibility alerts appear automatically in `Alerts`.
7. Data persists across app restarts; JSON export → reset → import restores state.
8. `flutter analyze` = 0 errors; `flutter test` passes; APK + AAB built and reported; CI/workflow docs and `CHANGELOG.md` updated through the commit agent.

## 9. Environment notes (from Step 1 audit)

- Flutter `3.50.4` / Dart `3.14.4` at `C:\src\flutter\bin` (not on PATH); Android SDK `37.0.0` with licences accepted; Android Studio JBR JDK 25; Chrome 159; Gradle and `shared_preferences` cached; network OK.
- **No Android device or AVD is currently available** (`adb devices` empty, `flutter emulators` empty). System image `android-37.0/google_apis_playstore/x86_64` is installed and WHPX acceleration works, so an AVD can be created without downloads; Chrome preview works immediately.
- Python `3.14.7` exists at `C:\Users\ABIRAMI\AppData\Local\Python\bin\python.exe` (call by full path; WindowsApps stub shadows `python`).
- Visual Studio C++ workload is absent (only affects Windows desktop builds and the template's optional keylogger, not Android/Chrome).
- Keylogger: `BUILT no / RUNNING no / LOGGING no`; recommended to keep disabled so no keystrokes are captured into `CHANGELOG.md`.

## 10. Risks / open questions

- **Target ranges vary by species**: default freshwater tropical targets are editable per tank; compatibility checks also evaluate each species' own pH/temperature range, so a tank with bettas + tetras reports the narrower intersection.
- **Compatibility is guidance, not certainty**: individual fish temperament, tank layout, and stocking density vary; the engine explains each reason and allows an acknowledged override. Confirm desired v1 catalogue size (suggested 30–40 common freshwater species).
- **Manual data entry accuracy**: the app validates ranges and shows deltas, but cannot verify test-kit accuracy; include a short disclaimer in Settings.
- **Local notifications**: optional Android push notifications require `flutter_local_notifications` + runtime permission; v1 uses in-app alerts only, decide whether to add in a post-M6 increment.
- **Storage scaling**: `shared_preferences` JSON is ideal for a hobbyist's tanks/history; if history grows very large, swap the `LocalStorageService` implementation to `sqflite` without changing screens.
- **Units & time zones**: store canonical °C / litres and local ISO `DateTime`; convert only at the UI boundary to avoid rounding drift.
- **Template workflow decisions**: confirm the `opencode.json` fix to keep, and confirm the keylogger remains disabled, at the Step 1 baseline checkpoint.
