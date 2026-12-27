import 'package:material_ui/material_ui.dart';

import '../models/aquarium.dart';
import '../services/schedule_service.dart';
import '../state/aquapet_controller.dart';
import '../state/aquapet_scope.dart';
import '../utils/date_time_helpers.dart';
import '../widgets/empty_state.dart';
import '../widgets/sheets/tank_editor_sheet.dart';
import '../widgets/sheets/water_change_sheet.dart';

const ScheduleService _math = ScheduleService();

class WaterChangeScreen extends StatelessWidget {
  const WaterChangeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AquapetScope.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final tank = controller.selectedAquarium;
        if (tank == null) {
          return EmptyState(
            icon: Icons.water_drop_outlined,
            title: 'No aquariums yet',
            message: 'Add an aquarium before scheduling partial water changes.',
            actionLabel: 'Add aquarium',
            onAction: () => showTankEditorSheet(context),
          );
        }
        return _buildWaterChanges(context, controller, tank);
      },
    );
  }

  Widget _buildWaterChanges(
      BuildContext context, AquapetController controller, Aquarium tank) {
    final scheme = Theme.of(context).colorScheme;
    final schedule = controller.waterChangeScheduleFor(tank.id);
    final logs = controller.waterChangesFor(tank.id);
    final lastChange = logs.isEmpty ? null : logs.first;
    final due = _math.nextWaterChangeDue(
      tank.startedOn,
      schedule?.intervalDays ?? _math.suggestedIntervalDays(tank),
      lastCompletedAt: lastChange?.changedAt,
    );
    final isDue = _math.isWaterChangeDue(
      tank.startedOn,
      schedule?.intervalDays ?? _math.suggestedIntervalDays(tank),
      lastCompletedAt: lastChange?.changedAt,
    );
    final percent = schedule?.percent ?? _math.suggestedPercent(tank);
    final litres = _math.litresForPercent(tank.volumeLitres, percent);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Water changes · ${tank.name}',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            FilledButton.icon(
              onPressed: () => showWaterChangeLogSheet(
                  context, tank, schedule: schedule),
              icon: const Icon(Icons.add),
              label: const Text('Log change'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      isDue
                          ? Icons.warning_amber_rounded
                          : Icons.calendar_month_outlined,
                      color: isDue ? scheme.error : scheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isDue ? 'Water change due' : 'Next water change',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(formatDate(due),
                        style: Theme.of(context).textTheme.titleSmall),
                  ],
                ),
                const Divider(height: 20),
                Text(
                  schedule == null
                      ? 'No schedule yet — using suggested 7-day routine'
                      : 'Every ${schedule.intervalDays} days · '
                          '${schedule.percent.toStringAsFixed(0)}% · '
                          '${schedule.isPaused ? "Paused" : "Active"}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Volume calculator',
                          style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 6),
                      Text(
                        '${percent.toStringAsFixed(0)}% of '
                        '${tank.volumeLitres.toStringAsFixed(0)} L = '
                        '${litres.toStringAsFixed(1)} L '
                        '(${_math.litresToGallons(litres).toStringAsFixed(1)} gal)',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [10.0, 20.0, 25.0, 50.0].map((p) {
                          final l = _math.litresForPercent(
                              tank.volumeLitres, p);
                          return ActionChip(
                            label: Text('${p.toStringAsFixed(0)}% · '
                                '${l.toStringAsFixed(0)} L'),
                            onPressed: () => showWaterChangeLogSheet(
                              context,
                              tank,
                              schedule: schedule?.copyWith(percent: p),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => showWaterChangeScheduleSheet(
                          context,
                          tank,
                          existing: schedule,
                        ),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(schedule == null
                            ? 'Set schedule'
                            : 'Edit schedule'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Reminder: treat tap water with dechlorinator and match '
                  'temperature before refilling.',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('Change history (${logs.length})',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (logs.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('No partial water changes logged yet.',
                  style: Theme.of(context).textTheme.bodyMedium),
            ),
          )
        else
          ...logs.map((log) => Card(
                child: ListTile(
                  leading: Icon(Icons.water_drop, color: scheme.primary),
                  title: Text(
                      '${log.percent.toStringAsFixed(0)}% · '
                      '${log.litresChanged.toStringAsFixed(1)} L '
                      '(${_math.litresToGallons(log.litresChanged).toStringAsFixed(1)} gal)'),
                  subtitle: Text(
                    formatDateTime(log.changedAt) +
                        (log.gravelVacuum ? ' · Gravel vacuum' : '') +
                        (log.products == null ? '' : ' · ${log.products}') +
                        (log.note == null ? '' : ' · ${log.note}'),
                  ),
                  trailing: IconButton(
                    tooltip: 'Delete log',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () =>
                        controller.deleteWaterChangeLog(log.id),
                  ),
                ),
              )),
      ],
    );
  }
}
