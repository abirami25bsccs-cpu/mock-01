import 'package:material_ui/material_ui.dart';

import '../../models/aquarium.dart';
import '../../models/fish.dart';
import '../../services/compatibility_service.dart';
import '../../services/water_quality_service.dart';
import '../../state/aquapet_scope.dart';
import '../status_chip.dart';

ParameterStatus compatibilityStatus(CompatibilityLevel level) {
  switch (level) {
    case CompatibilityLevel.compatible:
      return ParameterStatus.good;
    case CompatibilityLevel.caution:
      return ParameterStatus.watch;
    case CompatibilityLevel.conflict:
      return ParameterStatus.danger;
  }
}

Future<void> showAddFishSheet(
  BuildContext context,
  Aquarium aquarium, {
  TankFish? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => AquapetScope(
      controller: AquapetScope.of(context),
      child: _AddFishSheet(aquarium: aquarium, existing: existing),
    ),
  );
}

class _AddFishSheet extends StatefulWidget {
  final Aquarium aquarium;
  final TankFish? existing;

  const _AddFishSheet({required this.aquarium, this.existing});

  @override
  State<_AddFishSheet> createState() => _AddFishSheetState();
}

class _AddFishSheetState extends State<_AddFishSheet> {
  final _searchController = TextEditingController();
  final _countController = TextEditingController();
  final _nicknameController = TextEditingController();
  String? _selectedSpeciesId;
  bool _overrideAcknowledged = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _selectedSpeciesId = existing?.speciesId;
    _countController.text = (existing?.count ?? 1).toString();
    _nicknameController.text = existing?.nickname ?? '';
    _overrideAcknowledged = existing?.overrideAcknowledged ?? false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final catalog = AquapetScope.of(context).fishCatalog.all;
    if (_selectedSpeciesId == null && catalog.isNotEmpty) {
      _selectedSpeciesId = catalog.first.id;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _countController.dispose();
    _nicknameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AquapetScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final filtered = controller.fishCatalog.search(_searchController.text);
    final species = _selectedSpeciesId == null
        ? null
        : controller.fishCatalog.byId(_selectedSpeciesId!);
    final parsedCount = int.tryParse(_countController.text.trim()) ?? 0;
    final validCount = parsedCount >= 1 && parsedCount <= 200;

    final existingRoster = controller
        .fishFor(widget.aquarium.id)
        .where((f) => f.id != widget.existing?.id)
        .toList();

    CompatibilityReport? preview;
    if (species != null && validCount) {
      preview = const CompatibilityService().previewAddition(
        tank: widget.aquarium,
        existingRoster: existingRoster,
        candidate: species,
        count: parsedCount,
        catalog: controller.fishCatalogMap,
      );
    }

    final needsOverride =
        preview != null && preview.verdict != CompatibilityLevel.compatible;
    final canSave = species != null &&
        validCount &&
        (!needsOverride || _overrideAcknowledged);

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.existing == null ? 'Add fish' : 'Edit fish entry',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            if (widget.existing == null) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  labelText: 'Search species',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 170,
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No matching species',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      )
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final selected = item.id == _selectedSpeciesId;
                          return ListTile(
                            dense: true,
                            selected: selected,
                            leading: Icon(
                              selected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                            ),
                            title: Text(item.commonName),
                            subtitle: Text(
                              '${item.minVolumeLitres.toStringAsFixed(0)} L · '
                              '${item.tempMinC.toStringAsFixed(0)}–${item.tempMaxC.toStringAsFixed(0)} °C · '
                              'pH ${item.phMin.toStringAsFixed(1)}–${item.phMax.toStringAsFixed(1)} · '
                              '${item.temperament}',
                            ),
                            onTap: () => setState(() {
                              _selectedSpeciesId = item.id;
                              _overrideAcknowledged = false;
                            }),
                          );
                        },
                      ),
              ),
            ] else if (species != null) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(species.commonName),
                subtitle: Text(species.scientificName),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _countController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Count',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _nicknameController,
                    decoration: const InputDecoration(
                      labelText: 'Nickname (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            if (species != null && species.notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                species.notes,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
            if (preview != null) ...[
              const SizedBox(height: 14),
              Card(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Compatibility preview',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const Spacer(),
                          StatusChip(
                            status: compatibilityStatus(preview.verdict),
                            label: preview.verdictLabel,
                          ),
                        ],
                      ),
                      if (preview.issues.isEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'No conflicts detected with ${widget.aquarium.name}.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ] else ...[
                        const SizedBox(height: 8),
                        for (final issue in preview.issues.take(4))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  issue.level == CompatibilityLevel.conflict
                                      ? Icons.error_outline
                                      : Icons.warning_amber_rounded,
                                  size: 16,
                                  color: issue.level ==
                                          CompatibilityLevel.conflict
                                      ? scheme.error
                                      : Colors.amber.shade800,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${issue.title}: ${issue.detail}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            if (needsOverride)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _overrideAcknowledged,
                onChanged: (v) =>
                    setState(() => _overrideAcknowledged = v ?? false),
                title: const Text('I understand the warning and want to add anyway'),
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: canSave ? () => _save(species) : null,
              child: Text(widget.existing == null ? 'Add to tank' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save(FishSpecies species) async {
    final controller = AquapetScope.of(context);
    final count = int.parse(_countController.text.trim());
    final existing = widget.existing;
    final id = existing?.id ??
        'fish-${DateTime.now().microsecondsSinceEpoch}-${controller.tankFish.length}';
    final entry = TankFish(
      id: id,
      aquariumId: widget.aquarium.id,
      speciesId: species.id,
      count: count,
      nickname: _nicknameController.text.trim(),
      addedOn: existing?.addedOn ?? DateTime.now(),
      overrideAcknowledged: _overrideAcknowledged,
    );
    await controller.saveTankFish(entry);
    if (mounted) Navigator.of(context).pop();
  }
}
