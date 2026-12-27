import '../models/aquarium.dart';

/// Pure-Dart date and volume math for water-change schedules.
class ScheduleService {
  const ScheduleService();

  /// Volume in litres for a percentage of the tank, rounded to 1 decimal.
  double litresForPercent(double volumeLitres, double percent) {
    final raw = volumeLitres * percent / 100.0;
    return (raw * 10).roundToDouble() / 10.0;
  }

  /// Percentage corresponding to a volume of litres, rounded to 1 decimal.
  double percentForLitres(double volumeLitres, double litres) {
    if (volumeLitres <= 0) return 0;
    final raw = litres / volumeLitres * 100.0;
    return (raw * 10).roundToDouble() / 10.0;
  }

  double litresToGallons(double litres) => litres / 3.785411784;
  double gallonsToLitres(double gallons) => gallons * 3.785411784;

  /// Next due date based on the last completed change (or the anchor date
  /// when no change has been logged yet).
  DateTime nextWaterChangeDue(
    DateTime anchor,
    int intervalDays, {
    DateTime? lastCompletedAt,
  }) {
    final base = lastCompletedAt ?? anchor;
    final days = intervalDays < 1 ? 7 : intervalDays;
    return DateTime(base.year, base.month, base.day)
        .add(Duration(days: days));
  }

  bool isWaterChangeDue(
    DateTime anchor,
    int intervalDays, {
    DateTime? lastCompletedAt,
    DateTime? now,
  }) {
    final due = nextWaterChangeDue(
      anchor,
      intervalDays,
      lastCompletedAt: lastCompletedAt,
    );
    final today = now ?? DateTime.now();
    return !DateTime(today.year, today.month, today.day)
        .isBefore(DateTime(due.year, due.month, due.day));
  }

  /// Default interval (days) for a tank's volume.
  int suggestedIntervalDays(Aquarium tank) => tank.volumeLitres >= 100 ? 14 : 7;

  /// Suggested change percentage for a routine partial water change.
  double suggestedPercent(Aquarium tank) => tank.volumeLitres >= 100 ? 25 : 20;

  /// True when the log's percentage is plausible (1–100%).
  bool isValidPercent(double percent) => percent > 0 && percent <= 100;

  bool isValidLitres(Aquarium tank, double litres) =>
      litres > 0 && litres <= tank.volumeLitres;
}
