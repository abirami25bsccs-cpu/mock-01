import 'package:material_ui/material_ui.dart';

import '../services/compatibility_service.dart';
import '../state/aquapet_scope.dart';
import '../widgets/empty_state.dart';
import '../widgets/sheets/add_fish_sheet.dart';
import '../widgets/status_chip.dart';
import 'compatibility_screen.dart';

class FishScreen extends StatelessWidget {
  const FishScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AquapetScope.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final aquarium = controller.selectedAquarium;
        if (aquarium == null) {
          return const EmptyState(
            icon: Icons.pets_outlined,
            title: 'No aquarium selected',
            message: 'Add an aquarium on Today to build a fish roster.',
          );
        }

        final roster = controller.fishFor(aquarium.id);
        final catalogMap = controller.fishCatalogMap;
        final report = const CompatibilityService().evaluateRoster(
          tank: aquarium,
          roster: roster,
          catalog: catalogMap,
        );
        final totalFish = roster.fold<int>(0, (sum, f) => sum + f.count);
        final scheme = Theme.of(context).colorScheme;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: Icon(
                  report.verdict == CompatibilityLevel.compatible
                      ? Icons.check_circle_outline
                      : report.verdict == CompatibilityLevel.caution
                          ? Icons.warning_amber_rounded
                          : Icons.error_outline,
                  color: statusColor(
                    compatibilityStatus(report.verdict),
                    scheme,
                  ),
                ),
                title: Text('Compatibility: ${report.verdictLabel}'),
                subtitle: Text(
                  roster.isEmpty
                      ? 'Add fish to run compatibility checks'
                      : '${report.issues.length} finding(s) · $totalFish fish in ${aquarium.name}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AquapetScope(
                        controller: controller,
                        child: CompatibilityScreen(aquarium: aquarium),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Fish roster (${controller.fishCatalog.all.length} species catalog)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => showAddFishSheet(context, aquarium),
                  icon: const Icon(Icons.add),
                  label: const Text('Add fish'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (roster.isEmpty)
              EmptyState(
                icon: Icons.pets_outlined,
                title: 'No fish yet',
                message:
                    'Add fish from the offline catalog to check temperature, pH, volume, schooling and temperament compatibility.',
                actionLabel: 'Add first fish',
                onAction: () => showAddFishSheet(context, aquarium),
              )
            else
              for (final entry in roster)
                Builder(builder: (context) {
                  final species = catalogMap[entry.speciesId];
                  final name = species?.commonName ?? entry.speciesId;
                  final subtitleParts = <String>[
                    '${entry.count}×',
                    if (entry.nickname.isNotEmpty) entry.nickname,
                    if (species != null)
                      '${species.tempMinC.toStringAsFixed(0)}–${species.tempMaxC.toStringAsFixed(0)} °C',
                    if (species != null)
                      'pH ${species.phMin.toStringAsFixed(1)}–${species.phMax.toStringAsFixed(1)}',
                    if (entry.overrideAcknowledged) 'override acknowledged',
                  ];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.set_meal_outlined),
                      title: Text(name),
                      subtitle: Text(subtitleParts.join(' · ')),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit fish entry',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => showAddFishSheet(
                              context,
                              aquarium,
                              existing: entry,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove fish entry',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () =>
                                controller.deleteTankFish(entry.id),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
          ],
        );
      },
    );
  }
}
