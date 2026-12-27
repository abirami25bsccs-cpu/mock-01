import '../models/app_settings.dart';
import '../models/aquarium.dart';
import '../models/feeding.dart';
import '../models/fish.dart';
import '../models/water_change.dart';
import '../models/water_reading.dart';
import 'compatibility_service.dart';
import 'feeding_service.dart';
import 'schedule_service.dart';
import 'water_quality_service.dart';

enum AlertSeverity { critical, warning, info }

class AquaAlert {
  final String id;
  final String aquariumId;
  final String aquariumName;
  final String ruleKey;
  final AlertSeverity severity;
  final String title;
  final String detail;

  const AquaAlert({
    required this.id,
    required this.aquariumId,
    required this.aquariumName,
    required this.ruleKey,
    required this.severity,
    required this.title,
    required this.detail,
  });

  String get severityLabel {
    switch (severity) {
      case AlertSeverity.critical:
        return 'Critical';
      case AlertSeverity.warning:
        return 'Warning';
      case AlertSeverity.info:
        return 'Info';
    }
  }
}

/// Pure-Dart service that derives active alerts on read from current state.
class AlertService {
  const AlertService();

  List<AquaAlert> evaluateAll({
    required List<Aquarium> aquariums,
    required List<WaterReading> readings,
    required List<FeedingSchedule> feedingSchedules,
    required List<FeedingLog> feedingLogs,
    required List<WaterChangeSchedule> waterChangeSchedules,
    required List<WaterChangeLog> waterChangeLogs,
    required List<TankFish> tankFish,
    required Map<String, FishSpecies> fishCatalog,
    required AppSettings settings,
    DateTime? now,
    bool includeSnoozed = false,
  }) {
    final reference = now ?? DateTime.now();
    const waterQuality = WaterQualityService();
    const feedingService = FeedingService();
    const scheduleService = ScheduleService();
    const compatibilityService = CompatibilityService();

    final alerts = <AquaAlert>[];

    for (final tank in aquariums) {
      // 1. Water quality alerts (latest reading)
      if (settings.isRuleEnabled(AppSettings.ruleWaterQuality)) {
        final tankReadings = readings
            .where((r) => r.aquariumId == tank.id)
            .toList()
          ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
        if (tankReadings.isNotEmpty) {
          final latest = tankReadings.first;
          final phStatus = waterQuality.evaluatePh(tank, latest.ph);
          if (phStatus != ParameterStatus.good) {
            alerts.add(AquaAlert(
              id: 'ph:${tank.id}',
              aquariumId: tank.id,
              aquariumName: tank.name,
              ruleKey: AppSettings.ruleWaterQuality,
              severity: phStatus == ParameterStatus.danger
                  ? AlertSeverity.critical
                  : AlertSeverity.warning,
              title: 'pH ${waterQuality.statusLabel(phStatus)} (${latest.ph.toStringAsFixed(2)})',
              detail:
                  'Target range for ${tank.name} is ${tank.phMin.toStringAsFixed(1)}–${tank.phMax.toStringAsFixed(1)}.',
            ));
          }

          final ammoniaStatus =
              waterQuality.evaluateAmmonia(tank, latest.ammoniaPpm);
          if (ammoniaStatus != ParameterStatus.good) {
            alerts.add(AquaAlert(
              id: 'ammonia:${tank.id}',
              aquariumId: tank.id,
              aquariumName: tank.name,
              ruleKey: AppSettings.ruleWaterQuality,
              severity: ammoniaStatus == ParameterStatus.danger
                  ? AlertSeverity.critical
                  : AlertSeverity.warning,
              title:
                  'Ammonia ${waterQuality.statusLabel(ammoniaStatus)} (${latest.ammoniaPpm.toStringAsFixed(2)} ppm)',
              detail:
                  'Safe limit for ${tank.name} is ≤ ${tank.ammoniaMaxPpm} ppm. Consider a partial water change.',
            ));
          }

          final tempStatus =
              waterQuality.evaluateTemperature(tank, latest.temperatureC);
          if (tempStatus != ParameterStatus.good) {
            alerts.add(AquaAlert(
              id: 'temp:${tank.id}',
              aquariumId: tank.id,
              aquariumName: tank.name,
              ruleKey: AppSettings.ruleWaterQuality,
              severity: tempStatus == ParameterStatus.danger
                  ? AlertSeverity.critical
                  : AlertSeverity.warning,
              title:
                  'Temperature ${waterQuality.statusLabel(tempStatus)} (${latest.temperatureC.toStringAsFixed(1)} °C)',
              detail:
                  'Target range for ${tank.name} is ${tank.tempMinC.toStringAsFixed(0)}–${tank.tempMaxC.toStringAsFixed(0)} °C.',
            ));
          }
        }
      }

      // 2. Overdue feeding
      if (settings.isRuleEnabled(AppSettings.ruleOverdueFeeding)) {
        final schedules =
            feedingSchedules.where((s) => s.aquariumId == tank.id).toList();
        final logs = feedingLogs.where((l) => l.aquariumId == tank.id).toList();
        if (feedingService.hasOverdueFeeding(schedules, logs, now: reference)) {
          alerts.add(AquaAlert(
            id: 'feeding:${tank.id}',
            aquariumId: tank.id,
            aquariumName: tank.name,
            ruleKey: AppSettings.ruleOverdueFeeding,
            severity: AlertSeverity.warning,
            title: 'Overdue feeding',
            detail:
                'One or more scheduled feedings for ${tank.name} are past due today.',
          ));
        }
      }

      // 3. Overdue partial water change
      if (settings.isRuleEnabled(AppSettings.ruleOverdueWaterChange)) {
        WaterChangeSchedule? schedule;
        for (final s in waterChangeSchedules) {
          if (s.aquariumId == tank.id) {
            schedule = s;
            break;
          }
        }
        if (schedule != null && !schedule.isPaused) {
          final logs = waterChangeLogs
              .where((l) => l.aquariumId == tank.id)
              .toList()
            ..sort((a, b) => b.changedAt.compareTo(a.changedAt));
          final lastCompleted = logs.isEmpty ? null : logs.first.changedAt;
          if (scheduleService.isWaterChangeDue(
            tank.startedOn,
            schedule.intervalDays,
            lastCompletedAt: lastCompleted,
            now: reference,
          )) {
            final litres = scheduleService.litresForPercent(
              tank.volumeLitres,
              schedule.percent,
            );
            alerts.add(AquaAlert(
              id: 'water_change:${tank.id}',
              aquariumId: tank.id,
              aquariumName: tank.name,
              ruleKey: AppSettings.ruleOverdueWaterChange,
              severity: AlertSeverity.info,
              title: 'Partial water change due',
              detail:
                  '${schedule.percent.toStringAsFixed(0)}% (~${litres.toStringAsFixed(1)} L) scheduled for ${tank.name}.',
            ));
          }
        }
      }

      // 4. Fish compatibility conflicts & cautions
      if (settings.isRuleEnabled(AppSettings.ruleCompatibility)) {
        final roster = tankFish.where((f) => f.aquariumId == tank.id).toList();
        if (roster.isNotEmpty) {
          final report = compatibilityService.evaluateRoster(
            tank: tank,
            roster: roster,
            catalog: fishCatalog,
          );
          if (report.verdict == CompatibilityLevel.conflict) {
            alerts.add(AquaAlert(
              id: 'compat:${tank.id}',
              aquariumId: tank.id,
              aquariumName: tank.name,
              ruleKey: AppSettings.ruleCompatibility,
              severity: AlertSeverity.critical,
              title: 'Fish compatibility conflict',
              detail:
                  '${report.issues.length} issue(s) found in ${tank.name}. Review the Compatibility screen.',
            ));
          } else if (report.verdict == CompatibilityLevel.caution) {
            alerts.add(AquaAlert(
              id: 'compat:${tank.id}',
              aquariumId: tank.id,
              aquariumName: tank.name,
              ruleKey: AppSettings.ruleCompatibility,
              severity: AlertSeverity.info,
              title: 'Fish compatibility caution',
              detail:
                  '${report.issues.length} note(s) for ${tank.name}. Review schooling or temperament guidance.',
            ));
          }
        }
      }
    }

    final filtered = includeSnoozed
        ? alerts
        : alerts
            .where((a) => !settings.isAlertSnoozed(a.id, reference))
            .toList();

    filtered.sort((a, b) => a.severity.index.compareTo(b.severity.index));
    return filtered;
  }
}
