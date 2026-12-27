import 'package:material_ui/material_ui.dart';

import '../models/aquarium.dart';
import '../services/compatibility_service.dart';
import '../services/feeding_service.dart';
import '../services/schedule_service.dart';
import '../services/water_quality_service.dart';
import '../state/aquapet_controller.dart';
import '../state/aquapet_scope.dart';
import '../utils/units.dart';
import '../widgets/empty_state.dart';
import '../widgets/sheets/tank_editor_sheet.dart';
import '../widgets/sheets/water_reading_sheet.dart';
import '../widgets/status_chip.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AquapetScope.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final tanks = controller.aquariums;
        if (tanks.isEmpty) {
          return EmptyState(
            icon: Icons.water_drop_outlined,
            title: 'No aquariums yet',
            message:
                'Add your first aquarium to start tracking water quality, feeding and water changes.',
            actionLabel: 'Add aquarium',
            onAction: () => showTankEditorSheet(context),
          );
        }
        return _buildDashboard(context, controller);
      },
    );
  }

  Widget _buildDashboard(BuildContext context, AquapetController controller) {
    final scheme = Theme.of(context).colorScheme;
    final aquarium = controller.selectedAquarium!;
    final tanks = controller.aquariums;

    final settings = controller.settings;
    final volumeDisplay = settings.useGallons
        ? '${const ScheduleService().litresToGallons(aquarium.volumeLitres).toStringAsFixed(0)} gal'
        : '${aquarium.volumeLitres.toStringAsFixed(0)} L';
    final tempUnit = tempUnitLabel(fahrenheit: settings.useFahrenheit);
    final tempMin =
        formatTemp(aquarium.tempMinC, fahrenheit: settings.useFahrenheit);
    final tempMax =
        formatTemp(aquarium.tempMaxC, fahrenheit: settings.useFahrenheit);

    final schedules = controller.feedingSchedulesFor(aquarium.id);
    final feedingLogs = controller.feedingLogsFor(aquarium.id);
    final overdueFeeding = const FeedingService()
        .hasOverdueFeeding(schedules, feedingLogs);
    final wcSchedule = controller.waterChangeScheduleFor(aquarium.id);
    final wcLogs = controller.waterChangesFor(aquarium.id);
    final wcDue = wcSchedule != null &&
        !wcSchedule.isPaused &&
        const ScheduleService().isWaterChangeDue(
          aquarium.startedOn,
          wcSchedule.intervalDays,
          lastCompletedAt: wcLogs.isEmpty ? null : wcLogs.first.changedAt,
        );
    final roster = controller.fishFor(aquarium.id);
    final compat = const CompatibilityService().evaluateRoster(
      tank: aquarium,
      roster: roster,
      catalog: controller.fishCatalogMap,
    );
    final alertCount = controller.activeAlerts().length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: aquarium.id,
                    decoration: const InputDecoration(
                      labelText: 'Aquarium',
                      border: InputBorder.none,
                    ),
                    items: tanks
                        .map((tank) => DropdownMenuItem<String>(
                              value: tank.id,
                              child: Text(tank.name),
                            ))
                        .toList(),
                    onChanged: (id) {
                      if (id != null) controller.selectAquarium(id);
                    },
                  ),
                ),
                IconButton(
                  tooltip: 'Edit aquarium',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () =>
                      showTankEditorSheet(context, tank: aquarium),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
            '$volumeDisplay · '
            '${aquarium.waterType} · '
            'pH ${aquarium.phMin.toStringAsFixed(1)}–'
            '${aquarium.phMax.toStringAsFixed(1)} · '
            '${tempMin.toStringAsFixed(0)}–'
            '${tempMax.toStringAsFixed(0)} $tempUnit',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                )),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text('Latest water readings',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            TextButton(
              onPressed: () => showWaterReadingSheet(context, aquarium),
              child: const Text('Log reading'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildReadingCards(context, controller, aquarium),
        const SizedBox(height: 20),
        Card(
          child: ListTile(
            leading: Icon(Icons.calendar_today_outlined, color: scheme.primary),
            title: const Text('Feeding & water changes'),
            subtitle: Text([
              if (overdueFeeding) 'Feeding overdue' else 'Feeding on track',
              if (wcDue) 'Water change due' else if (wcSchedule == null) 'No water-change schedule' else 'Water change on track',
            ].join(' · ')),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: Icon(Icons.pets_outlined, color: scheme.primary),
            title: Text('Fish compatibility: ${compat.verdictLabel}'),
            subtitle: Text(roster.isEmpty
                ? 'No fish added yet'
                : '${roster.fold<int>(0, (s, f) => s + f.count)} fish · ${compat.issues.length} finding(s)'),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: Icon(
              alertCount > 0
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_outlined,
              color: alertCount > 0 ? scheme.error : scheme.primary,
            ),
            title: const Text('Alerts'),
            subtitle: Text(alertCount == 0
                ? 'All clear — no active alerts'
                : '$alertCount active alert(s)'),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
      ],
    );
  }

  Widget _buildReadingCards(
      BuildContext context, AquapetController controller, Aquarium aquarium) {
    const quality = WaterQualityService();
    final readings = controller.readingsFor(aquarium.id);
    final latest = readings.isEmpty ? null : readings.first;
    final useF = controller.settings.useFahrenheit;
    final unit = tempUnitLabel(fahrenheit: useF);
    return Row(
      children: [
        Expanded(
          child: _ReadingCard(
            label: 'pH',
            value: latest == null ? '—' : latest.ph.toStringAsFixed(2),
            target: '${aquarium.phMin.toStringAsFixed(1)}–'
                '${aquarium.phMax.toStringAsFixed(1)}',
            status: latest == null
                ? null
                : quality.evaluatePh(aquarium, latest.ph),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ReadingCard(
            label: 'Ammonia',
            value: latest == null
                ? '—'
                : '${latest.ammoniaPpm.toStringAsFixed(2)} ppm',
            target: '≤ ${aquarium.ammoniaMaxPpm} ppm',
            status: latest == null
                ? null
                : quality.evaluateAmmonia(aquarium, latest.ammoniaPpm),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ReadingCard(
            label: 'Temp',
            value: latest == null
                ? '—'
                : '${formatTemp(latest.temperatureC, fahrenheit: useF).toStringAsFixed(1)} $unit',
            target:
                '${formatTemp(aquarium.tempMinC, fahrenheit: useF).toStringAsFixed(0)}–'
                '${formatTemp(aquarium.tempMaxC, fahrenheit: useF).toStringAsFixed(0)} $unit',
            status: latest == null
                ? null
                : quality.evaluateTemperature(aquarium, latest.temperatureC),
          ),
        ),
      ],
    );
  }
}

class _ReadingCard extends StatelessWidget {
  final String label;
  final String value;
  final String target;
  final ParameterStatus? status;

  const _ReadingCard({
    required this.label,
    required this.value,
    required this.target,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 6),
            Text(value, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            if (status != null) ...[
              StatusChip(status: status!),
              const SizedBox(height: 4),
            ],
            Text(target,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}
