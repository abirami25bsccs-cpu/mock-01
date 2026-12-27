import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_settings.dart';
import '../models/aquarium.dart';
import '../models/feeding.dart';
import '../models/fish.dart';
import '../models/water_change.dart';
import '../models/water_reading.dart';

/// Offline-first persistence backed by a single versioned JSON blob in
/// shared_preferences. All entities share this state map so it can later be
/// replaced by an SQL implementation without changing any screen.
class LocalStorageService {
  static const String stateKey = 'aquapet.v1.state';

  SharedPreferences? _prefs;

  LocalStorageService();

  /// Injects an initialised SharedPreferences instance (used in tests).
  LocalStorageService.withPreferences(this._prefs);

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get _requirePrefs {
    final prefs = _prefs;
    if (prefs == null) {
      throw StateError('LocalStorageService.init() must be called first.');
    }
    return prefs;
  }

  Map<String, dynamic> readState() {
    final raw = _requirePrefs.getString(stateKey);
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
    return <String, dynamic>{};
  }

  Future<void> writeState(Map<String, dynamic> state) async {
    await _requirePrefs.setString(stateKey, jsonEncode(state));
  }

  List<Map<String, dynamic>> _loadRawList(String key) {
    final list = readState()[key] as List<dynamic>? ?? const <dynamic>[];
    return list
        .map((item) => Map<String, dynamic>.from(item as Map<String, dynamic>))
        .toList(growable: true);
  }

  Future<void> _saveRawList(
      String key, List<Map<String, dynamic>> items) async {
    final state = readState();
    state[key] = items;
    await writeState(state);
  }

  List<T> loadList<T>(
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) =>
      _loadRawList(key).map(fromJson).toList(growable: true);

  Future<void> saveList<T>(
    String key,
    List<T> items,
    Map<String, dynamic> Function(T) toJson,
  ) =>
      _saveRawList(key, items.map(toJson).toList());

  List<Aquarium> loadAquariums() => loadList('aquariums', Aquarium.fromJson);

  Future<void> saveAquariums(List<Aquarium> aquariums) =>
      saveList('aquariums', aquariums, (a) => a.toJson());

  List<WaterReading> loadWaterReadings() =>
      loadList('waterReadings', WaterReading.fromJson);

  Future<void> saveWaterReadings(List<WaterReading> readings) =>
      saveList('waterReadings', readings, (r) => r.toJson());

  List<WaterChangeSchedule> loadWaterChangeSchedules() =>
      loadList('waterChangeSchedules', WaterChangeSchedule.fromJson);

  Future<void> saveWaterChangeSchedules(List<WaterChangeSchedule> schedules) =>
      saveList('waterChangeSchedules', schedules, (s) => s.toJson());

  List<WaterChangeLog> loadWaterChangeLogs() =>
      loadList('waterChangeLogs', WaterChangeLog.fromJson);

  Future<void> saveWaterChangeLogs(List<WaterChangeLog> logs) =>
      saveList('waterChangeLogs', logs, (l) => l.toJson());

  List<FeedingSchedule> loadFeedingSchedules() =>
      loadList('feedingSchedules', FeedingSchedule.fromJson);

  Future<void> saveFeedingSchedules(List<FeedingSchedule> schedules) =>
      saveList('feedingSchedules', schedules, (s) => s.toJson());

  List<FeedingLog> loadFeedingLogs() =>
      loadList('feedingLogs', FeedingLog.fromJson);

  Future<void> saveFeedingLogs(List<FeedingLog> logs) =>
      saveList('feedingLogs', logs, (l) => l.toJson());

  List<TankFish> loadTankFish() => loadList('tankFish', TankFish.fromJson);

  Future<void> saveTankFish(List<TankFish> fish) =>
      saveList('tankFish', fish, (f) => f.toJson());

  AppSettings loadSettings() {
    final raw = readState()['settings'];
    if (raw is Map<String, dynamic>) return AppSettings.fromJson(raw);
    if (raw is Map) {
      return AppSettings.fromJson(Map<String, dynamic>.from(raw));
    }
    return const AppSettings();
  }

  Future<void> saveSettings(AppSettings settings) async {
    final state = readState();
    state['settings'] = settings.toJson();
    await writeState(state);
  }

  String exportJsonString() => jsonEncode(readState());

  Future<void> importJsonString(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup must be a JSON object.');
    }
    await writeState(decoded);
  }

  Future<void> clearAll() async {
    await _requirePrefs.remove(stateKey);
  }
}
