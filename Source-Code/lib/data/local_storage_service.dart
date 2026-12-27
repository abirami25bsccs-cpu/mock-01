import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/aquarium.dart';

/// Offline-first persistence backed by a single versioned JSON blob in
/// shared_preferences. All future entities (readings, schedules, roster) share
/// this state map so it can later be replaced by an SQL implementation without
/// changing any screen.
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

  List<Aquarium> loadAquariums() {
    final list = readState()['aquariums'] as List<dynamic>? ?? const <dynamic>[];
    return list
        .map((item) => Aquarium.fromJson(item as Map<String, dynamic>))
        .toList(growable: true);
  }

  Future<void> saveAquariums(List<Aquarium> aquariums) async {
    final state = readState();
    state['aquariums'] = aquariums.map((a) => a.toJson()).toList();
    await writeState(state);
  }
}
