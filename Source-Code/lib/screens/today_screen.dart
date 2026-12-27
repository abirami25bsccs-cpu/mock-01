import 'package:material_ui/material_ui.dart';

import '../models/aquarium.dart';
import '../services/water_quality_service.dart';
import '../state/aquapet_controller.dart';
import '../state/aquapet_scope.dart';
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
        Text('${aquarium.volumeLitres.toStringAsFixed(0)} L · '
            '${aquarium.waterType} · '
            'pH ${aquarium.phMin.toStringAsFixed(1)}–'
            '${aquarium.phMax.toStringAsFixed(1)} · '
            '${aquarium.tempMinC.toStringAsFixed(0)}–'
            '${aquarium.tempMaxC.toStringAsFixed(0)} °C',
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
            subtitle: const Text('Schedules arrive in M3 and M4'),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: Icon(Icons.notifications_outlined, color: scheme.primary),
            title: const Text('Alerts'),
            subtitle: const Text('Water-quality alerts arrive in M6'),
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
                : '${latest.temperatureC.toStringAsFixed(1)} °C',
            target: '${aquarium.tempMinC.toStringAsFixed(0)}–'
                '${aquarium.tempMaxC.toStringAsFixed(0)} °C',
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
