import 'package:flutter/foundation.dart';

import '../data/local_storage_service.dart';
import '../models/aquarium.dart';
import '../models/feeding.dart';
import '../models/water_change.dart';
import '../models/water_reading.dart';

/// Single source of truth for AquaPet state. Every mutation persists locally.
class AquapetController extends ChangeNotifier {
  final LocalStorageService storage;

  List<Aquarium> _aquariums = <Aquarium>[];
  List<WaterReading> _waterReadings = <WaterReading>[];
  List<WaterChangeSchedule> _waterChangeSchedules = <WaterChangeSchedule>[];
  List<WaterChangeLog> _waterChangeLogs = <WaterChangeLog>[];
  List<FeedingSchedule> _feedingSchedules = <FeedingSchedule>[];
  List<FeedingLog> _feedingLogs = <FeedingLog>[];
  String? _selectedAquariumId;
  bool _isLoading = true;

  AquapetController(this.storage);

  List<Aquarium> get aquariums => List.unmodifiable(_aquariums);
  List<WaterReading> get waterReadings => List.unmodifiable(_waterReadings);
  List<WaterChangeSchedule> get waterChangeSchedules =>
      List.unmodifiable(_waterChangeSchedules);
  List<WaterChangeLog> get waterChangeLogs =>
      List.unmodifiable(_waterChangeLogs);
  List<FeedingSchedule> get feedingSchedules =>
      List.unmodifiable(_feedingSchedules);
  List<FeedingLog> get feedingLogs => List.unmodifiable(_feedingLogs);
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

  Future<void> load() async {
    _aquariums = storage.loadAquariums();
    _waterReadings = storage.loadWaterReadings();
    _waterChangeSchedules = storage.loadWaterChangeSchedules();
    _waterChangeLogs = storage.loadWaterChangeLogs();
    _feedingSchedules = storage.loadFeedingSchedules();
    _feedingLogs = storage.loadFeedingLogs();
    _selectedAquariumId = selectedAquarium?.id;
    _isLoading = false;
    notifyListeners();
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
    await storage.saveAquariums(_aquariums);
    await storage.saveWaterReadings(_waterReadings);
    await storage.saveWaterChangeSchedules(_waterChangeSchedules);
    await storage.saveWaterChangeLogs(_waterChangeLogs);
    await storage.saveFeedingSchedules(_feedingSchedules);
    await storage.saveFeedingLogs(_feedingLogs);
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
}
