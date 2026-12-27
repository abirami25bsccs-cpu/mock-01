import 'package:material_ui/material_ui.dart';

import '../models/app_settings.dart';
import '../services/alert_service.dart';
import '../state/aquapet_scope.dart';
import '../widgets/empty_state.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AquapetScope.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        final alerts = controller.activeAlerts();
        final allAlerts = controller.activeAlerts(includeSnoozed: true);
        final snoozedCount = allAlerts.length - alerts.length;
        final settings = controller.settings;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Active alerts (${alerts.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (snoozedCount > 0)
                  TextButton(
                    onPressed: controller.clearSnoozedAlerts,
                    child: Text('Restore $snoozedCount snoozed'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (alerts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: EmptyState(
                  icon: Icons.verified_outlined,
                  title: 'All clear',
                  message:
                      'No active water-quality, schedule, or compatibility alerts right now.',
                ),
              )
            else
              for (final alert in alerts)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
                      _iconForSeverity(alert.severity),
                      color: _colorForSeverity(alert.severity, scheme),
                    ),
                    title: Text('${alert.title} · ${alert.aquariumName}'),
                    subtitle: Text(alert.detail),
                    trailing: TextButton(
                      onPressed: () => controller.snoozeAlert(alert.id),
                      child: const Text('Snooze'),
                    ),
                  ),
                ),
            const SizedBox(height: 20),
            Text(
              'Alert rules',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Water quality'),
                    subtitle:
                        const Text('pH, ammonia & temperature out of target'),
                    value: settings.isRuleEnabled(AppSettings.ruleWaterQuality),
                    onChanged: (v) => controller.toggleAlertRule(
                      AppSettings.ruleWaterQuality,
                      v,
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Overdue feeding'),
                    subtitle: const Text('Unlogged feeding slots past due'),
                    value:
                        settings.isRuleEnabled(AppSettings.ruleOverdueFeeding),
                    onChanged: (v) => controller.toggleAlertRule(
                      AppSettings.ruleOverdueFeeding,
                      v,
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Water change due'),
                    subtitle: const Text('Scheduled partial water changes'),
                    value: settings
                        .isRuleEnabled(AppSettings.ruleOverdueWaterChange),
                    onChanged: (v) => controller.toggleAlertRule(
                      AppSettings.ruleOverdueWaterChange,
                      v,
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Fish compatibility'),
                    subtitle:
                        const Text('Species conflicts, range & schooling notes'),
                    value:
                        settings.isRuleEnabled(AppSettings.ruleCompatibility),
                    onChanged: (v) => controller.toggleAlertRule(
                      AppSettings.ruleCompatibility,
                      v,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  IconData _iconForSeverity(AlertSeverity severity) {
    switch (severity) {
      case AlertSeverity.critical:
        return Icons.error_outline;
      case AlertSeverity.warning:
        return Icons.warning_amber_rounded;
      case AlertSeverity.info:
        return Icons.info_outline;
    }
  }

  Color _colorForSeverity(AlertSeverity severity, ColorScheme scheme) {
    switch (severity) {
      case AlertSeverity.critical:
        return scheme.error;
      case AlertSeverity.warning:
        return Colors.amber.shade800;
      case AlertSeverity.info:
        return scheme.primary;
    }
  }
}
