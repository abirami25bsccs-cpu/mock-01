import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aquapet/data/local_storage_service.dart';
import 'package:aquapet/models/aquarium.dart';
import 'package:aquapet/models/water_reading.dart';
import 'package:aquapet/services/water_quality_service.dart';
import 'package:aquapet/state/aquapet_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const quality = WaterQualityService();
  final tank = Aquarium.create(
    name: 'Community tank',
    volumeLitres: 60,
    phMin: 6.5,
    phMax: 7.8,
    ammoniaMaxPpm: 0.25,
    tempMinC: 22,
    tempMaxC: 28,
  );

  group('WaterQualityService', () {
    test('pH evaluates Good / Watch / Danger against target range', () {
      expect(quality.evaluatePh(tank, 7.1), ParameterStatus.good);
      expect(quality.evaluatePh(tank, 6.5), ParameterStatus.watch);
      expect(quality.evaluatePh(tank, 7.8), ParameterStatus.watch);
      expect(quality.evaluatePh(tank, 6.2), ParameterStatus.watch);
      expect(quality.evaluatePh(tank, 5.5), ParameterStatus.danger);
      expect(quality.evaluatePh(tank, 8.6), ParameterStatus.danger);
    });

    test('ammonia evaluates Good / Watch / Danger', () {
      expect(quality.evaluateAmmonia(tank, 0), ParameterStatus.good);
      expect(quality.evaluateAmmonia(tank, 0.15), ParameterStatus.watch);
      expect(quality.evaluateAmmonia(tank, 0.26), ParameterStatus.danger);
    });

    test('temperature evaluates Good / Watch / Danger', () {
      expect(quality.evaluateTemperature(tank, 25), ParameterStatus.good);
      expect(quality.evaluateTemperature(tank, 22), ParameterStatus.watch);
      expect(quality.evaluateTemperature(tank, 28), ParameterStatus.watch);
      expect(quality.evaluateTemperature(tank, 19), ParameterStatus.danger);
      expect(quality.evaluateTemperature(tank, 31), ParameterStatus.danger);
    });

    test('overall status reports the worst parameter', () {
      final good = WaterReading.create(
        aquariumId: tank.id,
        ph: 7.0,
        ammoniaPpm: 0,
        temperatureC: 25,
      );
      final watch = WaterReading.create(
        aquariumId: tank.id,
        ph: 6.5,
        ammoniaPpm: 0,
        temperatureC: 25,
      );
      final danger = WaterReading.create(
        aquariumId: tank.id,
        ph: 7.0,
        ammoniaPpm: 1.0,
        temperatureC: 25,
      );
      expect(quality.overallStatus(tank, good), ParameterStatus.good);
      expect(quality.overallStatus(tank, watch), ParameterStatus.watch);
      expect(quality.overallStatus(tank, danger), ParameterStatus.danger);
      expect(quality.statusLabel(ParameterStatus.danger), 'Danger');
    });
  });

  test('readings persist and are ordered newest first per tank', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final controller = AquapetController(
      LocalStorageService.withPreferences(prefs),
    );
    await controller.load();
    final otherTank = Aquarium.create(name: 'Betta tank', volumeLitres: 30);
    await controller.addAquarium(tank);
    await controller.addAquarium(otherTank);

    final first = WaterReading.create(
      aquariumId: tank.id,
      ph: 7.0,
      ammoniaPpm: 0,
      temperatureC: 25,
      recordedAt: DateTime(2026, 12, 20, 9),
    );
    final second = WaterReading.create(
      aquariumId: tank.id,
      ph: 8.9,
      ammoniaPpm: 0.6,
      temperatureC: 24,
      recordedAt: DateTime(2026, 12, 21, 9),
    );
    final unrelated = WaterReading.create(
      aquariumId: otherTank.id,
      ph: 7.0,
      ammoniaPpm: 0,
      temperatureC: 26,
      recordedAt: DateTime(2026, 12, 22, 9),
    );
    await controller.addWaterReading(first);
    await controller.addWaterReading(second);
    await controller.addWaterReading(unrelated);

    final history = controller.readingsFor(tank.id);
    expect(history.map((r) => r.id), [second.id, first.id]);
    expect(history.first.note, isNull);

    final reloaded = AquapetController(
      LocalStorageService.withPreferences(await SharedPreferences.getInstance()),
    );
    await reloaded.load();
    expect(reloaded.readingsFor(tank.id).map((r) => r.id), [second.id, first.id]);
    expect(reloaded.readingsFor(otherTank.id), hasLength(1));

    await reloaded.deleteWaterReading(second.id);
    expect(reloaded.readingsFor(tank.id).map((r) => r.id), [first.id]);
  });
}
