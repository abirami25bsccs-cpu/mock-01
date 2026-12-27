import 'package:flutter/foundation.dart';

import '../data/fish_catalog_repository.dart';
import '../data/local_storage_service.dart';
import '../models/app_settings.dart';
import '../models/aquarium.dart';
import '../models/feeding.dart';
import '../models/fish.dart';
import '../models/water_change.dart';
import '../models/water_reading.dart';
import '../services/alert_service.dart';

/// Single source of truth for AquaPet state. Every mutation persists locally.
class AquapetController extends ChangeNotifier {
  final LocalStorageService storage;

  List<Aquarium> _aquariums = <Aquarium>[];
  List<WaterReading> _waterReadings = <WaterReading>[];
  List<WaterChangeSchedule> _waterChangeSchedules = <WaterChangeSchedule>[];
  List<WaterChangeLog> _waterChangeLogs = <WaterChangeLog>[];
  List<FeedingSchedule> _feedingSchedules = <FeedingSchedule>[];
  List<FeedingLog> _feedingLogs = <FeedingLog>[];
  List<TankFish> _tankFish = <TankFish>[];
  AppSettings _settings = const AppSettings();
  FishCatalogRepository _fishCatalog = FishCatalogRepository(const []);
  String? _selectedAquariumId;
  bool _isLoading = true;

  AquapetController(this.storage, {FishCatalogRepository? fishCatalog})
      : _fishCatalog = fishCatalog ?? FishCatalogRepository(const []);

  List<Aquarium> get aquariums => List.unmodifiable(_aquariums);
  List<WaterReading> get waterReadings => List.unmodifiable(_waterReadings);
  List<WaterChangeSchedule> get waterChangeSchedules =>
      List.unmodifiable(_waterChangeSchedules);
  List<WaterChangeLog> get waterChangeLogs =>
      List.unmodifiable(_waterChangeLogs);
  List<FeedingSchedule> get feedingSchedules =>
      List.unmodifiable(_feedingSchedules);
  List<FeedingLog> get feedingLogs => List.unmodifiable(_feedingLogs);
  List<TankFish> get tankFish => List.unmodifiable(_tankFish);
  AppSettings get settings => _settings;
  FishCatalogRepository get fishCatalog => _fishCatalog;
  Map<String, FishSpecies> get fishCatalogMap =>
      {for (final s in _fishCatalog.all) s.id: s};
  bool get isLoading => _isLoading;

  Aquarium? get selectedAquarium {
    if (_aquariums.isEmpty) return null;
    for (final tank in _aquariums) {
      if (tank.id == _selectedAquariumId) return tank;
    }
    return _aquariums.first;
  }

  List<WaterReading> readingsFor(String aquariumId) {
    final list = _waterReadings
        .where((r) => r.aquariumId == aquariumId)
        .toList()
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
    return list;
  }

  WaterChangeSchedule? waterChangeScheduleFor(String aquariumId) {
    for (final schedule in _waterChangeSchedules) {
      if (schedule.aquariumId == aquariumId) return schedule;
    }
    return null;
  }

  List<WaterChangeLog> waterChangesFor(String aquariumId) {
    final list = _waterChangeLogs
        .where((l) => l.aquariumId == aquariumId)
        .toList()
      ..sort((a, b) => b.changedAt.compareTo(a.changedAt));
    return list;
  }

  List<FeedingSchedule> feedingSchedulesFor(String aquariumId) =>
      _feedingSchedules.where((s) => s.aquariumId == aquariumId).toList();

  List<FeedingLog> feedingLogsFor(String aquariumId) {
    final list = _feedingLogs
        .where((l) => l.aquariumId == aquariumId)
        .toList()
      ..sort((a, b) => b.fedAt.compareTo(a.fedAt));
    return list;
  }

  List<TankFish> fishFor(String aquariumId) =>
      _tankFish.where((f) => f.aquariumId == aquariumId).toList();

  Future<void> load() async {
    _aquariums = storage.loadAquariums();
    _waterReadings = storage.loadWaterReadings();
    _waterChangeSchedules = storage.loadWaterChangeSchedules();
    _waterChangeLogs = storage.loadWaterChangeLogs();
    _feedingSchedules = storage.loadFeedingSchedules();
    _feedingLogs = storage.loadFeedingLogs();
    _tankFish = storage.loadTankFish();
    _settings = storage.loadSettings();
    _selectedAquariumId = selectedAquarium?.id;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadFishCatalog() async {
    if (_fishCatalog.all.isNotEmpty) return;
    try {
      _fishCatalog = await FishCatalogRepository.loadFromAssets();
      notifyListeners();
    } catch (_) {
      // Keep empty catalog if running without an asset bundle.
    }
  }

  void selectAquarium(String id) {
    if (_selectedAquariumId == id) return;
    _selectedAquariumId = id;
    notifyListeners();
  }

  Future<void> addAquarium(Aquarium tank) async {
    _aquariums.add(tank);
    _selectedAquariumId = tank.id;
    await storage.saveAquariums(_aquariums);
    notifyListeners();
  }

  Future<void> updateAquarium(Aquarium tank) async {
    final index = _aquariums.indexWhere((a) => a.id == tank.id);
    if (index == -1) return;
    _aquariums[index] = tank;
    await storage.saveAquariums(_aquariums);
    notifyListeners();
  }

  Future<void> deleteAquarium(String id) async {
    _aquariums.removeWhere((a) => a.id == id);
    _waterReadings.removeWhere((r) => r.aquariumId == id);
    _waterChangeSchedules.removeWhere((s) => s.aquariumId == id);
    _waterChangeLogs.removeWhere((l) => l.aquariumId == id);
    _feedingSchedules.removeWhere((s) => s.aquariumId == id);
    _feedingLogs.removeWhere((l) => l.aquariumId == id);
    _tankFish.removeWhere((f) => f.aquariumId == id);
    await storage.saveAquariums(_aquariums);
    await storage.saveWaterReadings(_waterReadings);
    await storage.saveWaterChangeSchedules(_waterChangeSchedules);
    await storage.saveWaterChangeLogs(_waterChangeLogs);
    await storage.saveFeedingSchedules(_feedingSchedules);
    await storage.saveFeedingLogs(_feedingLogs);
    await storage.saveTankFish(_tankFish);
    if (_selectedAquariumId == id) {
      _selectedAquariumId = _aquariums.isEmpty ? null : _aquariums.first.id;
    }
    notifyListeners();
  }

  Future<void> addWaterReading(WaterReading reading) async {
    _waterReadings.add(reading);
    await storage.saveWaterReadings(_waterReadings);
    notifyListeners();
  }

  Future<void> deleteWaterReading(String id) async {
    _waterReadings.removeWhere((r) => r.id == id);
    await storage.saveWaterReadings(_waterReadings);
    notifyListeners();
  }

  Future<void> saveWaterChangeSchedule(WaterChangeSchedule schedule) async {
    final index = _waterChangeSchedules
        .indexWhere((s) => s.aquariumId == schedule.aquariumId);
    if (index == -1) {
      _waterChangeSchedules.add(schedule);
    } else {
      _waterChangeSchedules[index] = schedule.copyWith(id: _waterChangeSchedules[index].id);
    }
    await storage.saveWaterChangeSchedules(_waterChangeSchedules);
    notifyListeners();
  }

  Future<void> deleteWaterChangeSchedule(String id) async {
    _waterChangeSchedules.removeWhere((s) => s.id == id);
    await storage.saveWaterChangeSchedules(_waterChangeSchedules);
    notifyListeners();
  }

  Future<void> addWaterChangeLog(WaterChangeLog log) async {
    _waterChangeLogs.add(log);
    await storage.saveWaterChangeLogs(_waterChangeLogs);
    notifyListeners();
  }

  Future<void> deleteWaterChangeLog(String id) async {
    _waterChangeLogs.removeWhere((l) => l.id == id);
    await storage.saveWaterChangeLogs(_waterChangeLogs);
    notifyListeners();
  }

  Future<void> saveFeedingSchedule(FeedingSchedule schedule) async {
    final index = _feedingSchedules.indexWhere((s) => s.id == schedule.id);
    if (index == -1) {
      _feedingSchedules.add(schedule);
    } else {
      _feedingSchedules[index] = schedule;
    }
    await storage.saveFeedingSchedules(_feedingSchedules);
    notifyListeners();
  }

  Future<void> deleteFeedingSchedule(String id) async {
    _feedingSchedules.removeWhere((s) => s.id == id);
    _feedingLogs.removeWhere((l) => l.scheduleId == id);
    await storage.saveFeedingSchedules(_feedingSchedules);
    await storage.saveFeedingLogs(_feedingLogs);
    notifyListeners();
  }

  Future<void> addFeedingLog(FeedingLog log) async {
    _feedingLogs.add(log);
    await storage.saveFeedingLogs(_feedingLogs);
    notifyListeners();
  }

  Future<void> deleteFeedingLog(String id) async {
    _feedingLogs.removeWhere((l) => l.id == id);
    await storage.saveFeedingLogs(_feedingLogs);
    notifyListeners();
  }

  Future<void> saveTankFish(TankFish fish) async {
    final index = _tankFish.indexWhere((f) => f.id == fish.id);
    if (index == -1) {
      _tankFish.add(fish);
    } else {
      _tankFish[index] = fish;
    }
    await storage.saveTankFish(_tankFish);
    notifyListeners();
  }

  Future<void> deleteTankFish(String id) async {
    _tankFish.removeWhere((f) => f.id == id);
    await storage.saveTankFish(_tankFish);
    notifyListeners();
  }

  List<AquaAlert> activeAlerts({DateTime? now, bool includeSnoozed = false}) =>
      const AlertService().evaluateAll(
        aquariums: _aquariums,
        readings: _waterReadings,
        feedingSchedules: _feedingSchedules,
        feedingLogs: _feedingLogs,
        waterChangeSchedules: _waterChangeSchedules,
        waterChangeLogs: _waterChangeLogs,
        tankFish: _tankFish,
        fishCatalog: fishCatalogMap,
        settings: _settings,
        now: now,
        includeSnoozed: includeSnoozed,
      );

  Future<void> updateSettings(AppSettings next) async {
    _settings = next;
    await storage.saveSettings(_settings);
    notifyListeners();
  }

  Future<void> toggleAlertRule(String ruleKey, bool enabled) async {
    final nextRules = Map<String, bool>.from(_settings.enabledAlertRules);
    nextRules[ruleKey] = enabled;
    await updateSettings(_settings.copyWith(enabledAlertRules: nextRules));
  }

  Future<void> snoozeAlert(
    String alertId, {
    Duration duration = const Duration(hours: 24),
  }) async {
    final nextSnoozed = Map<String, DateTime>.from(_settings.snoozedUntil);
    nextSnoozed[alertId] = DateTime.now().add(duration);
    await updateSettings(_settings.copyWith(snoozedUntil: nextSnoozed));
  }

  Future<void> clearSnoozedAlerts() async {
    await updateSettings(
      _settings.copyWith(snoozedUntil: const <String, DateTime>{}),
    );
  }

  String exportStateJson() => storage.exportJsonString();

  Future<void> importStateJson(String raw) async {
    await storage.importJsonString(raw);
    await load();
  }

  Future<void> resetAllData() async {
    await storage.clearAll();
    _selectedAquariumId = null;
    await load();
  }

  Future<void> loadSampleTank() async {
    final now = DateTime.now();
    final id = 'sample-${now.microsecondsSinceEpoch}';
    final tank = Aquarium(
      id: id,
      name: 'Planted Community 100L',
      volumeLitres: 100,
      waterType: 'freshwater',
      startedOn: now.subtract(const Duration(days: 60)),
      phMin: 6.5,
      phMax: 7.5,
      ammoniaMaxPpm: 0.25,
      tempMinC: 22,
      tempMaxC: 26,
    );
    await addAquarium(tank);
    await addWaterReading(WaterReading(
      id: 'sr-1-${now.microsecondsSinceEpoch}',
      aquariumId: id,
      recordedAt: now.subtract(const Duration(days: 3)),
      ph: 7.0,
      ammoniaPpm: 0.0,
      temperatureC: 24.5,
      note: 'Weekly test',
    ));
    await addWaterReading(WaterReading(
      id: 'sr-2-${now.microsecondsSinceEpoch}',
      aquariumId: id,
      recordedAt: now.subtract(const Duration(hours: 2)),
      ph: 7.1,
      ammoniaPpm: 0.15,
      temperatureC: 24.8,
      note: 'After feeding',
    ));
    await saveWaterChangeSchedule(WaterChangeSchedule(
      id: 'swc-${now.microsecondsSinceEpoch}',
      aquariumId: id,
      intervalDays: 7,
      percent: 25,
      isPaused: false,
    ));
    await addWaterChangeLog(WaterChangeLog(
      id: 'swcl-${now.microsecondsSinceEpoch}',
      aquariumId: id,
      changedAt: now.subtract(const Duration(days: 8)),
      percent: 25,
      litresChanged: 25,
      products: 'Dechlorinator',
      gravelVacuum: true,
      note: 'Trimmed stem plants',
    ));
    await saveFeedingSchedule(FeedingSchedule(
      id: 'sfs-${now.microsecondsSinceEpoch}',
      aquariumId: id,
      foodName: 'Micro pellets',
      amount: '1 small pinch',
      timesOfDay: const ['08:00', '18:00'],
      daysOfWeek: const [1, 2, 3, 4, 5, 6, 7],
    ));
    await saveTankFish(TankFish(
      id: 'sf-1-${now.microsecondsSinceEpoch}',
      aquariumId: id,
      speciesId: 'neon-tetra',
      count: 8,
      addedOn: now.subtract(const Duration(days: 40)),
    ));
    await saveTankFish(TankFish(
      id: 'sf-2-${now.microsecondsSinceEpoch}',
      aquariumId: id,
      speciesId: 'bronze-corydoras',
      count: 6,
      addedOn: now.subtract(const Duration(days: 30)),
    ));
  }
}
