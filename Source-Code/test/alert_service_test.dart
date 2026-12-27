import 'package:aquapet/data/local_storage_service.dart';
import 'package:aquapet/models/app_settings.dart';
import 'package:aquapet/models/aquarium.dart';
import 'package:aquapet/models/feeding.dart';
import 'package:aquapet/models/fish.dart';
import 'package:aquapet/models/water_change.dart';
import 'package:aquapet/models/water_reading.dart';
import 'package:aquapet/services/alert_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const alertService = AlertService();

  final tank = Aquarium(
    id: 't1',
    name: 'Main Tank',
    volumeLitres: 80,
    waterType: 'freshwater',
    startedOn: DateTime(2026, 1, 1),
    phMin: 6.5,
    phMax: 7.5,
    ammoniaMaxPpm: 0.25,
    tempMinC: 22,
    tempMaxC: 28,
  );

  final now = DateTime(2026, 12, 27, 12, 0);

  test('detects water quality, feeding, water change and compatibility alerts',
      () {
    final alerts = alertService.evaluateAll(
      aquariums: [tank],
      readings: [
        WaterReading(
          id: 'r1',
          aquariumId: 't1',
          recordedAt: now.subtract(const Duration(hours: 1)),
          ph: 8.5, // Danger (>0.5 above 7.5)
          ammoniaPpm: 0.5, // Danger (>0.25)
          temperatureC: 25,
        ),
      ],
      feedingSchedules: [
        FeedingSchedule(
          id: 'f1',
          aquariumId: 't1',
          foodName: 'Flakes',
          amount: '1 pinch',
          timesOfDay: const ['08:00'],
          daysOfWeek: const [1, 2, 3, 4, 5, 6, 7],
        ),
      ],
      feedingLogs: const [],
      waterChangeSchedules: const [
        WaterChangeSchedule(
          id: 'wc1',
          aquariumId: 't1',
          intervalDays: 7,
          percent: 25,
        ),
      ],
      waterChangeLogs: const [],
      tankFish: [
        TankFish(
          id: 'tf1',
          aquariumId: 't1',
          speciesId: 'oscar',
          count: 1,
          addedOn: now,
        ),
      ],
      fishCatalog: const {
        'oscar': FishSpecies(
          id: 'oscar',
          commonName: 'Oscar',
          scientificName: 'Astronotus ocellatus',
          minVolumeLitres: 280,
          tempMinC: 23,
          tempMaxC: 27,
          phMin: 6.5,
          phMax: 7.5,
          adultSizeCm: 35,
          temperament: 'aggressive',
        ),
      },
      settings: const AppSettings(),
      now: now,
    );

    expect(alerts.any((a) => a.id == 'ph:t1'), isTrue);
    expect(alerts.any((a) => a.id == 'ammonia:t1'), isTrue);
    expect(alerts.any((a) => a.id == 'feeding:t1'), isTrue);
    expect(alerts.any((a) => a.id == 'water_change:t1'), isTrue);
    expect(alerts.any((a) => a.id == 'compat:t1'), isTrue);
    // Critical alerts sorted first
    expect(alerts.first.severity, AlertSeverity.critical);
  });

  test('respects disabled alert rules and snooze timestamps', () {
    final settings = AppSettings(
      enabledAlertRules: const {
        AppSettings.ruleWaterQuality: false,
        AppSettings.ruleOverdueFeeding: true,
        AppSettings.ruleOverdueWaterChange: true,
        AppSettings.ruleCompatibility: true,
      },
      snoozedUntil: {
        'feeding:t1': now.add(const Duration(hours: 12)),
      },
    );

    final alerts = alertService.evaluateAll(
      aquariums: [tank],
      readings: [
        WaterReading(
          id: 'r1',
          aquariumId: 't1',
          recordedAt: now,
          ph: 8.5,
          ammoniaPpm: 0.5,
          temperatureC: 25,
        ),
      ],
      feedingSchedules: [
        FeedingSchedule(
          id: 'f1',
          aquariumId: 't1',
          foodName: 'Flakes',
          amount: '1 pinch',
          timesOfDay: const ['08:00'],
          daysOfWeek: const [1, 2, 3, 4, 5, 6, 7],
        ),
      ],
      feedingLogs: const [],
      waterChangeSchedules: const [],
      waterChangeLogs: const [],
      tankFish: const [],
      fishCatalog: const {},
      settings: settings,
      now: now,
    );

    expect(alerts, isEmpty);
  });

  test('settings persist and JSON export/import round-trips', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService.withPreferences(prefs);

    await storage.saveSettings(const AppSettings(
      temperatureUnit: 'F',
      volumeUnit: 'gal',
      themeMode: 'dark',
    ));
    await storage.saveAquariums([tank]);

    final exported = storage.exportJsonString();
    await storage.clearAll();
    expect(storage.loadAquariums(), isEmpty);

    await storage.importJsonString(exported);
    expect(storage.loadAquariums().length, 1);
    final restored = storage.loadSettings();
    expect(restored.temperatureUnit, 'F');
    expect(restored.volumeUnit, 'gal');
    expect(restored.themeMode, 'dark');
  });
}
