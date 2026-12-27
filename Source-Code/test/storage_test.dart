import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aquapet/data/local_storage_service.dart';
import 'package:aquapet/models/aquarium.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  test('empty storage returns no aquariums', () async {
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService.withPreferences(prefs);
    expect(storage.loadAquariums(), isEmpty);
  });

  test('aquarium JSON round-trip through local storage', () async {
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorageService.withPreferences(prefs);
    final tank = Aquarium.create(
      name: 'Community tank',
      volumeLitres: 60,
      phMin: 6.6,
      phMax: 7.4,
      ammoniaMaxPpm: 0.2,
      tempMinC: 23,
      tempMaxC: 27,
    );

    await storage.saveAquariums([tank]);
    final loaded = storage.loadAquariums();

    expect(loaded, hasLength(1));
    expect(loaded.first.id, tank.id);
    expect(loaded.first.name, 'Community tank');
    expect(loaded.first.volumeLitres, 60);
    expect(loaded.first.waterType, 'freshwater');
    expect(loaded.first.phMin, 6.6);
    expect(loaded.first.phMax, 7.4);
    expect(loaded.first.ammoniaMaxPpm, 0.2);
    expect(loaded.first.tempMinC, 23);
    expect(loaded.first.tempMaxC, 27);
  });
}
