import 'package:material_ui/material_ui.dart';

import '../models/aquarium.dart';
import '../services/water_quality_service.dart';
import '../state/aquapet_controller.dart';
import '../state/aquapet_scope.dart';
import '../utils/date_time_helpers.dart';
import '../widgets/empty_state.dart';
import '../widgets/sheets/tank_editor_sheet.dart';
import '../widgets/sheets/water_reading_sheet.dart';
import '../widgets/status_chip.dart';
import '../widgets/trend_sparkline.dart';
import 'water_change_screen.dart';

class WaterScreen extends StatefulWidget {
  const WaterScreen({super.key});

  @override
  State<WaterScreen> createState() => _WaterScreenState();
}

class _WaterScreenState extends State<WaterScreen> {
  bool _showChanges = false;

  @override
  Widget build(BuildContext context) {
    final controller = AquapetScope.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Readings')),
              ButtonSegment(value: true, label: Text('Water changes')),
            ],
            selected: {_showChanges},
            onSelectionChanged: (v) => setState(() => _showChanges = v.first),
          ),
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final tank = controller.selectedAquarium;
              if (tank == null) {
                return EmptyState(
                  icon: Icons.water_drop_outlined,
                  title: 'No aquariums yet',
                  message: 'Add an aquarium before tracking water.',
                  actionLabel: 'Add aquarium',
                  onAction: () => showTankEditorSheet(context),
                );
              }
              return _showChanges
                  ? WaterChangeScreen()
                  : _buildReadings(context, controller, tank);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildReadings(
      BuildContext context, AquapetController controller, Aquarium tank) {
    final scheme = Theme.of(context).colorScheme;
    final readings = controller.readingsFor(tank.id);
    if (readings.isEmpty) {
      return EmptyState(
        icon: Icons.science_outlined,
        title: 'No water readings yet',
        message: 'Log a manual pH, ammonia and temperature reading for '
            '${tank.name}.',
        actionLabel: 'Log reading',
        onAction: () => showWaterReadingSheet(context, tank),
      );
    }

    const quality = WaterQualityService();
    final latest = readings.first;
    final chronological = readings.reversed.toList();
    final phStatus = quality.evaluatePh(tank, latest.ph);
    final ammoniaStatus = quality.evaluateAmmonia(tank, latest.ammoniaPpm);
    final tempStatus = quality.evaluateTemperature(tank, latest.temperatureC);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Water quality · ${tank.name}',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            FilledButton.icon(
              onPressed: () => showWaterReadingSheet(context, tank),
              icon: const Icon(Icons.add),
              label: const Text('Log reading'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ParameterCard(
                label: 'pH',
                value: latest.ph.toStringAsFixed(2),
                target: '${tank.phMin.toStringAsFixed(1)}–'
                    '${tank.phMax.toStringAsFixed(1)}',
                status: phStatus,
                history: chronological.map((r) => r.ph).toList(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ParameterCard(
                label: 'Ammonia',
                value: '${latest.ammoniaPpm.toStringAsFixed(2)} ppm',
                target: '≤ ${tank.ammoniaMaxPpm} ppm',
                status: ammoniaStatus,
                history: chronological.map((r) => r.ammoniaPpm).toList(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ParameterCard(
                label: 'Temp',
                value: '${latest.temperatureC.toStringAsFixed(1)} °C',
                target: '${tank.tempMinC.toStringAsFixed(0)}–'
                    '${tank.tempMaxC.toStringAsFixed(0)} °C',
                status: tempStatus,
                history: chronological.map((r) => r.temperatureC).toList(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text('Reading history (${readings.length})',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...readings.map((reading) {
          final overall = quality.overallStatus(tank, reading);
          return Card(
            child: ListTile(
              leading: StatusChip(status: overall),
              title: Text(
                  'pH ${reading.ph.toStringAsFixed(2)} · '
                  'NH₃ ${reading.ammoniaPpm.toStringAsFixed(2)} ppm · '
                  '${reading.temperatureC.toStringAsFixed(1)} °C'),
              subtitle: Text(
                formatDateTime(reading.recordedAt) +
                    (reading.note == null ? '' : ' · ${reading.note}'),
              ),
              trailing: IconButton(
                tooltip: 'Delete reading',
                icon: const Icon(Icons.delete_outline),
                onPressed: () =>
                    controller.deleteWaterReading(reading.id),
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        Text('Readings are stored locally on this device.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant)),
      ],
    );
  }
}

class _ParameterCard extends StatelessWidget {
  final String label;
  final String value;
  final String target;
  final ParameterStatus status;
  final List<double> history;

  const _ParameterCard({
    required this.label,
    required this.value,
    required this.target,
    required this.status,
    required this.history,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 6),
            Text(value,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700)),
            StatusChip(status: status),
            const SizedBox(height: 4),
            Text(target, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            TrendSparkline(
              values: history,
              color: statusColor(status, scheme),
              height: 32,
            ),
          ],
        ),
      ),
    );
  }
}
