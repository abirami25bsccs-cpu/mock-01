import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aquapet/data/local_storage_service.dart';
import 'package:aquapet/models/aquarium.dart';
import 'package:aquapet/models/feeding.dart';
import 'package:aquapet/services/feeding_service.dart';
import 'package:aquapet/state/aquapet_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const service = FeedingService();

  FeedingSchedule twiceDaily([int day = 2]) => FeedingSchedule.create(
        aquariumId: 'tank-1',
        foodName: 'Tropical flakes',
        amount: '1 pinch',
        timesOfDay: ['08:00', '18:00'],
        daysOfWeek: [day],
      );

  group('FeedingService', () {
    test('validates HH:mm times and parses minutes', () {
      expect(service.isValidTime('08:00'), isTrue);
      expect(service.isValidTime('23:59'), isTrue);
      expect(service.isValidTime('24:00'), isFalse);
      expect(service.isValidTime('8:00'), isFalse);
      expect(service.minutesOfDay('18:30'), 1110);
      expect(service.minutesOfDay('bad'), isNull);
    });

    test('respects days of week and pause state', () {
      final schedule = twiceDaily(2); // Tuesday
      expect(service.isScheduledOn(schedule, DateTime(2026, 12, 22)), isTrue);
      expect(service.isScheduledOn(schedule, DateTime(2026, 12, 23)), isFalse);
      expect(service.isScheduledOn(schedule.copyWith(isPaused: true),
          DateTime(2026, 12, 22)), isFalse);
      expect(service.formatDays(schedule), 'Tue');
    });

    test('checklist marks slots done from matching logs without double-using', () {
      final schedule = twiceDaily(2);
      final day = DateTime(2026, 12, 22);
      final log = FeedingLog.create(
        scheduleId: schedule.id,
        aquariumId: 'tank-1',
        actualAmount: '1 pinch',
        fedAt: DateTime(2026, 12, 22, 8, 10),
      );
      final slots =
          service.checklistForDay(schedule, day, [log], now: day);
      expect(slots, hasLength(2));
      expect(slots[0].dueAt, DateTime(2026, 12, 22, 8, 0));
      expect(slots[0].isDone, isTrue);
      expect(slots[0].log?.id, log.id);
      expect(slots[1].dueAt, DateTime(2026, 12, 22, 18, 0));
      expect(slots[1].isDone, isFalse);
      expect(service.hasOverdueFeeding([schedule], [log],
          now: DateTime(2026, 12, 22, 19, 0)), isTrue);
    });

    test('next due slot skips completed feedings and paused schedules', () {
      final schedule = twiceDaily(2);
      final morning = FeedingLog.create(
        scheduleId: schedule.id,
        aquariumId: 'tank-1',
        actualAmount: '1 pinch',
        fedAt: DateTime(2026, 12, 22, 8, 0),
      );
      final next = service.nextDueSlot(
        [schedule],
        [morning],
        now: DateTime(2026, 12, 22, 9, 0),
      );
      expect(next?.dueAt, DateTime(2026, 12, 22, 18, 0));
      expect(next?.schedule.foodName, 'Tropical flakes');

      final paused = schedule.copyWith(isPaused: true);
      expect(service.nextDueSlot([paused], [morning],
          now: DateTime(2026, 12, 22, 9, 0)), isNull);
    });
  });

  test('feeding schedules and logs persist and delete with tank', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = AquapetController(
      LocalStorageService.withPreferences(await SharedPreferences.getInstance()),
    );
    await controller.load();
    final tank = Aquarium.create(name: 'Community', volumeLitres: 60);
    await controller.addAquarium(tank);
    final schedule = FeedingSchedule.create(
      aquariumId: tank.id,
      foodName: 'Pellets',
      amount: '2 pellets',
      timesOfDay: ['09:00'],
      daysOfWeek: [1, 3, 5],
    );
    await controller.saveFeedingSchedule(schedule);
    final log = FeedingLog.create(
      scheduleId: schedule.id,
      aquariumId: tank.id,
      actualAmount: '2 pellets',
    );
    await controller.addFeedingLog(log);

    final reloaded = AquapetController(
      LocalStorageService.withPreferences(await SharedPreferences.getInstance()),
    );
    await reloaded.load();
    expect(reloaded.feedingSchedulesFor(tank.id), hasLength(1));
    expect(reloaded.feedingLogsFor(tank.id), hasLength(1));
    expect(reloaded.feedingLogsFor(tank.id).first.actualAmount, '2 pellets');

    await reloaded.deleteAquarium(tank.id);
    expect(reloaded.feedingSchedules, isEmpty);
    expect(reloaded.feedingLogs, isEmpty);
  });
}
