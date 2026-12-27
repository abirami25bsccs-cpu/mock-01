import 'package:flutter/foundation.dart';

import '../data/local_storage_service.dart';
import '../models/aquarium.dart';

/// Single source of truth for AquaPet state. Every mutation persists locally.
class AquapetController extends ChangeNotifier {
  final LocalStorageService storage;

  List<Aquarium> _aquariums = <Aquarium>[];
  String? _selectedAquariumId;
  bool _isLoading = true;

  AquapetController(this.storage);

  List<Aquarium> get aquariums => List.unmodifiable(_aquariums);
  bool get isLoading => _isLoading;

  Aquarium? get selectedAquarium {
    if (_aquariums.isEmpty) return null;
    for (final tank in _aquariums) {
      if (tank.id == _selectedAquariumId) return tank;
    }
    return _aquariums.first;
  }

  Future<void> load() async {
    _aquariums = storage.loadAquariums();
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
    if (_selectedAquariumId == id) {
      _selectedAquariumId = _aquariums.isEmpty ? null : _aquariums.first.id;
    }
    await storage.saveAquariums(_aquariums);
    notifyListeners();
  }
}
