import 'package:material_ui/material_ui.dart';

import '../models/aquarium.dart';
import '../services/compatibility_service.dart';
import '../state/aquapet_scope.dart';
import '../widgets/sheets/add_fish_sheet.dart';
import '../widgets/status_chip.dart';

class CompatibilityScreen extends StatelessWidget {
  final Aquarium aquarium;

  const CompatibilityScreen({super.key, required this.aquarium});

  @override
  Widget build(BuildContext context) {
    final controller = AquapetScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('${aquarium.name} compatibility')),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final scheme = Theme.of(context).colorScheme;
          final roster = controller.fishFor(aquarium.id);
          final report = const CompatibilityService().evaluateRoster(
            tank: aquarium,
            roster: roster,
            catalog: controller.fishCatalogMap,
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Overall verdict',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const Spacer(),
                          StatusChip(
                            status: compatibilityStatus(report.verdict),
                            label: report.verdictLabel,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Shared temperature range: '
                        '${report.hasOverlapTemp ? '${report.safeTempMinC!.toStringAsFixed(0)}–${report.safeTempMaxC!.toStringAsFixed(0)} °C' : 'No overlap'}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Shared pH range: '
                        '${report.hasOverlapPh ? '${report.safePhMin!.toStringAsFixed(1)}–${report.safePhMax!.toStringAsFixed(1)}' : 'No overlap'}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Findings (${report.issues.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (report.issues.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_outline,
                            color: Colors.green),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            roster.isEmpty
                                ? 'Add fish to check compatibility.'
                                : 'All species in this tank are compatible.',
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (final issue in report.issues)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  issue.title,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              StatusChip(
                                status: compatibilityStatus(issue.level),
                                label: issue.level ==
                                        CompatibilityLevel.conflict
                                    ? 'Conflict'
                                    : 'Caution',
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(issue.detail),
                          const SizedBox(height: 6),
                          Text(
                            'Suggested fix: ${issue.suggestion}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
