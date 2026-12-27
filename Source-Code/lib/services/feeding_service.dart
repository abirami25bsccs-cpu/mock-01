import '../models/feeding.dart';

class FeedingSlot {
  final FeedingSchedule schedule;
  final DateTime dueAt;
  final FeedingLog? log;

  const FeedingSlot({
    required this.schedule,
    required this.dueAt,
    this.log,
  });

  bool get isDone => log != null;
  bool get isOverdue => !isDone && dueAt.isBefore(DateTime.now());
}

/// Pure-Dart feeding recurrence, checklist and next-due math.
class FeedingService {
  const FeedingService();

  static const List<String> weekdayLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  /// ISO weekday: 1 = Monday ... 7 = Sunday.
  int dayOfWeek(DateTime day) => day.weekday;

  bool isScheduledOn(FeedingSchedule schedule, DateTime day) =>
      !schedule.isPaused && schedule.daysOfWeek.contains(day.weekday);

  /// Parses "HH:mm"; returns null for malformed input.
  int? minutesOfDay(String value) {
    final parts = value.split(':');
    if (parts.length != 2 ||
        parts[0].length != 2 ||
        parts[1].length != 2) {
      return null;
    }
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return h * 60 + m;
  }

  bool isValidTime(String value) => minutesOfDay(value) != null;

  List<DateTime> scheduledSlotsForDay(FeedingSchedule schedule, DateTime day) {
    if (!isScheduledOn(schedule, day)) return const <DateTime>[];
    final slots = <DateTime>[];
    for (final time in schedule.timesOfDay) {
      final minutes = minutesOfDay(time);
      if (minutes == null) continue;
      slots.add(DateTime(
        day.year,
        day.month,
        day.day,
        minutes ~/ 60,
        minutes % 60,
      ));
    }
    slots.sort();
    return slots;
  }

  /// Matches feeding logs to scheduled slots on [day]. A log counts for a slot
  /// when it was recorded up to 2 hours early (or any time later that day),
  /// consuming each log at most once in chronological order.
  List<FeedingSlot> checklistForDay(
    FeedingSchedule schedule,
    DateTime day,
    List<FeedingLog> logs, {
    DateTime? now,
  }) {
    final slots = scheduledSlotsForDay(schedule, day);
    if (slots.isEmpty) return const <FeedingSlot>[];
    final dayLogs = logs
        .where((l) =>
            l.scheduleId == schedule.id &&
            l.fedAt.year == day.year &&
            l.fedAt.month == day.month &&
            l.fedAt.day == day.day)
        .toList()
      ..sort((a, b) => a.fedAt.compareTo(b.fedAt));
    final used = <String>{};
    return slots.map((slot) {
      final minutes = slot.hour * 60 + slot.minute;
      FeedingLog? match;
      for (final log in dayLogs) {
        if (used.contains(log.id)) continue;
        final logMinutes = log.fedAt.hour * 60 + log.fedAt.minute;
        if (logMinutes >= minutes - 120) {
          match = log;
          used.add(log.id);
          break;
        }
      }
      return FeedingSlot(
        schedule: schedule,
        dueAt: slot,
        log: match,
      );
    }).toList();
  }

  /// Returns the next incomplete feeding slot from today onwards (up to 14 days).
  FeedingSlot? nextDueSlot(
    List<FeedingSchedule> schedules,
    List<FeedingLog> logs, {
    DateTime? now,
    int horizonDays = 14,
  }) {
    final reference = now ?? DateTime.now();
    for (var offset = 0; offset < horizonDays; offset++) {
      final day = DateTime(reference.year, reference.month, reference.day)
          .add(Duration(days: offset));
      final candidates = <FeedingSlot>[];
      for (final schedule in schedules) {
        candidates.addAll(checklistForDay(schedule, day, logs, now: reference));
      }
      candidates.sort((a, b) => a.dueAt.compareTo(b.dueAt));
      for (final slot in candidates) {
        if (!slot.isDone && !slot.dueAt.isBefore(reference)) return slot;
      }
    }
    return null;
  }

  /// True when any scheduled feeding for today is still unlogged and past due.
  bool hasOverdueFeeding(
    List<FeedingSchedule> schedules,
    List<FeedingLog> logs, {
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    for (final schedule in schedules) {
      final slots =
          checklistForDay(schedule, reference, logs, now: reference);
      for (final slot in slots) {
        if (!slot.isDone && slot.dueAt.isBefore(reference)) return true;
      }
    }
    return false;
  }

  String formatDays(FeedingSchedule schedule) {
    if (schedule.daysOfWeek.length == 7) return 'Every day';
    const order = [1, 2, 3, 4, 5, 6, 7];
    final days = order.where(schedule.daysOfWeek.contains).toList();
    if (days.isEmpty) return 'No days';
    if (days.length == 5 &&
        days.contains(1) &&
        days.contains(2) &&
        days.contains(3) &&
        days.contains(4) &&
        days.contains(5)) {
      return 'Weekdays';
    }
    if (days.length == 2 &&
        days.contains(6) &&
        days.contains(7)) {
      return 'Weekends';
    }
    return days.map((d) => weekdayLabels[d - 1]).join(', ');
  }
}
