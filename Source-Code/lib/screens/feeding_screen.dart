import 'package:material_ui/material_ui.dart';

import '../models/aquarium.dart';
import '../models/feeding.dart';
import '../services/feeding_service.dart';
import '../services/water_quality_service.dart';
import '../state/aquapet_controller.dart';
import '../state/aquapet_scope.dart';
import '../utils/date_time_helpers.dart';
import '../widgets/empty_state.dart';
import '../widgets/sheets/feeding_schedule_sheet.dart';
import '../widgets/sheets/tank_editor_sheet.dart';
import '../widgets/status_chip.dart';

const FeedingService _service = FeedingService();

class FeedingScreen extends StatelessWidget {
  const FeedingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AquapetScope.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final tank = controller.selectedAquarium;
        if (tank == null) {
          return EmptyState(
            icon: Icons.restaurant_menu_outlined,
            title: 'No aquariums yet',
            message: 'Add an aquarium before creating feeding schedules.',
            actionLabel: 'Add aquarium',
            onAction: () => showTankEditorSheet(context),
          );
        }
        return _buildFeeding(context, controller, tank);
      },
    );
  }

  Widget _buildFeeding(
      BuildContext context, AquapetController controller, Aquarium tank) {
    final scheme = Theme.of(context).colorScheme;
    final schedules = controller.feedingSchedulesFor(tank.id);
    final logs = controller.feedingLogsFor(tank.id);
    final today = DateTime.now();
    final slots = <FeedingSlot>[];
    for (final schedule in schedules) {
      slots.addAll(_service.checklistForDay(schedule, today, logs));
    }
    slots.sort((a, b) => a.dueAt.compareTo(b.dueAt));
    final doneCount = slots.where((s) => s.isDone).length;
    final next = _service.nextDueSlot(
        controller.feedingSchedules, controller.feedingLogs);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Feeding · ${tank.name}',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            FilledButton.icon(
              onPressed: () => showFeedingScheduleSheet(context, tank),
              icon: const Icon(Icons.add),
              label: const Text('Add schedule'),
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
                    Icon(Icons.checklist_rtl_outlined, color: scheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Today’s feeding checklist',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                    ),
                    Text('$doneCount/${slots.length}',
                        style: Theme.of(context).textTheme.titleSmall),
                  ],
                ),
                const SizedBox(height: 8),
                if (slots.isEmpty)
                  Text(
                    schedules.isEmpty
                        ? 'No feeding schedules yet — add one to see daily due times.'
                        : 'No feeding due today for this tank.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant),
                  )
                else
                  ...slots.map((slot) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Checkbox(
                              value: slot.isDone,
                              onChanged: (checked) async {
                                if (checked == true) {
                                  await controller.addFeedingLog(
                                    FeedingLog.create(
                                      scheduleId: slot.schedule.id,
                                      aquariumId: tank.id,
                                      actualAmount: slot.schedule.amount,
                                      fedAt: DateTime.now(),
                                    ),
                                  );
                                } else if (slot.log != null) {
                                  await controller
                                      .deleteFeedingLog(slot.log!.id);
                                }
                              },
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_formatSlotTime(slot.dueAt)} · '
                                    '${slot.schedule.foodName} '
                                    '(${slot.schedule.amount})',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          decoration: slot.isDone
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                  ),
                                  if (slot.log != null)
                                    Text(
                                      'Marked fed ${_formatSlotTime(slot.log!.fedAt)}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                              color: scheme.onSurfaceVariant),
                                    ),
                                ],
                              ),
                            ),
                            if (!slot.isDone && slot.isOverdue)
                              const StatusChip(
                                  status: ParameterStatus.danger,
                                  label: 'Overdue'),
                          ],
                        ),
                      )),
                const Divider(height: 24),
                Text(
                  next == null
                      ? 'Next feeding: none scheduled'
                      : 'Next feeding: ${_formatSlotTime(next.dueAt)} · '
                          '${next.schedule.foodName}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('Schedules (${schedules.length})',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (schedules.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('No feeding schedules configured.',
                  style: Theme.of(context).textTheme.bodyMedium),
            ),
          )
        else
          ...schedules.map((schedule) => Card(
                child: ListTile(
                  leading: Icon(
                    schedule.isPaused
                        ? Icons.pause_circle_outline
                        : Icons.restaurant_menu_outlined,
                    color: schedule.isPaused
                        ? scheme.onSurfaceVariant
                        : scheme.primary,
                  ),
                  title: Text('${schedule.foodName} · ${schedule.amount}'),
                  subtitle: Text(
                      '${schedule.timesOfDay.join(', ')} · '
                      '${_service.formatDays(schedule)}'
                      '${schedule.isPaused ? ' · Paused' : ''}'),
                  trailing: IconButton(
                    tooltip: 'Edit schedule',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => showFeedingScheduleSheet(
                      context,
                      tank,
                      existing: schedule,
                    ),
                  ),
                ),
              )),
        const SizedBox(height: 20),
        Text('Feeding history (${logs.length})',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (logs.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text('No feedings logged yet.',
                  style: Theme.of(context).textTheme.bodyMedium),
            ),
          )
        else
          ...logs.take(15).map((log) {
            String food = 'Feeding';
            for (final s in schedules) {
              if (s.id == log.scheduleId) food = s.foodName;
            }
            return Card(
              child: ListTile(
                leading: Icon(Icons.check_circle_outline,
                    color: scheme.primary),
                title: Text('$food · ${log.actualAmount}'),
                subtitle: Text(formatDateTime(log.fedAt) +
                    (log.note == null ? '' : ' · ${log.note}')),
                trailing: IconButton(
                  tooltip: 'Delete log',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => controller.deleteFeedingLog(log.id),
                ),
              ),
            );
          }),
      ],
    );
  }

  String _formatSlotTime(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';
}
