import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aquapet/data/local_storage_service.dart';
import 'package:aquapet/models/aquarium.dart';
import 'package:aquapet/models/water_change.dart';
import 'package:aquapet/services/schedule_service.dart';
import 'package:aquapet/state/aquapet_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const math = ScheduleService();

  group('ScheduleService', () {
    test('percentage-to-litres conversion rounds to one decimal', () {
      expect(math.litresForPercent(60, 25), 15.0);
      expect(math.litresForPercent(57, 25), 14.3);
      expect(math.litresForPercent(40, 10), 4.0);
      expect(math.percentForLitres(60, 15), 25.0);
      expect(math.percentForLitres(57, 14.3), 25.1);
    });

    test('litre/gallon conversions round-trip', () {
      expect(math.litresToGallons(3.785411784), closeTo(1, 1e-9));
      expect(math.gallonsToLitres(1), closeTo(3.785411784, 1e-9));
    });

    test('next due date uses last completed change when present', () {
      final start = DateTime(2026, 12, 1);
      final last = DateTime(2026, 12, 10, 18, 30);
      expect(math.nextWaterChangeDue(start, 7, lastCompletedAt: last),
          DateTime(2026, 12, 17));
      expect(math.isWaterChangeDue(start, 7, lastCompletedAt: last,
          now: DateTime(2026, 12, 16)), isFalse);
      expect(math.isWaterChangeDue(start, 7, lastCompletedAt: last,
          now: DateTime(2026, 12, 17)), isTrue);
      expect(math.isWaterChangeDue(start, 7, lastCompletedAt: last,
          now: DateTime(2026, 12, 20)), isTrue);
    });

    test('falls back to anchor when no change was logged', () {
      final start = DateTime(2026, 12, 1);
      expect(math.nextWaterChangeDue(start, 14), DateTime(2026, 12, 15));
      expect(math.isWaterChangeDue(start, 14, now: DateTime(2026, 12, 14)),
          isFalse);
      expect(math.isWaterChangeDue(start, 14, now: DateTime(2026, 12, 15)),
          isTrue);
    });

    test('validation boundaries for percent and litres', () {
      expect(math.isValidPercent(0), isFalse);
      expect(math.isValidPercent(25), isTrue);
      expect(math.isValidPercent(100), isTrue);
      expect(math.isValidPercent(101), isFalse);
      final tank = Aquarium.create(name: 'Nano', volumeLitres: 30);
      expect(math.isValidLitres(tank, 7.5), isTrue);
      expect(math.isValidLitres(tank, 31), isFalse);
    });
  });

  test('schedules and water change logs persist and delete cleanly', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = AquapetController(
      LocalStorageService.withPreferences(await SharedPreferences.getInstance()),
    );
    await controller.load();
    final tank = Aquarium.create(name: 'Community', volumeLitres: 60);
    await controller.addAquarium(tank);

    final schedule = WaterChangeSchedule.create(
      aquariumId: tank.id,
      intervalDays: 7,
      percent: 25,
    );
    await controller.saveWaterChangeSchedule(schedule);
    final log = WaterChangeLog.create(
      aquariumId: tank.id,
      percent: 25,
      litresChanged: 15,
      products: 'Dechlorinator',
      gravelVacuum: true,
    );
    await controller.addWaterChangeLog(log);

    final reloaded = AquapetController(
      LocalStorageService.withPreferences(await SharedPreferences.getInstance()),
    );
    await reloaded.load();
    expect(reloaded.waterChangeScheduleFor(tank.id)?.intervalDays, 7);
    expect(reloaded.waterChangeScheduleFor(tank.id)?.percent, 25);
    expect(reloaded.waterChangesFor(tank.id), hasLength(1));
    expect(reloaded.waterChangesFor(tank.id).first.products, 'Dechlorinator');

    await reloaded.deleteWaterChangeLog(log.id);
    expect(reloaded.waterChangesFor(tank.id), isEmpty);
    await reloaded.deleteAquarium(tank.id);
    expect(reloaded.waterChangeScheduleFor(tank.id), isNull);
  });
}
