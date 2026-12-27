import 'package:material_ui/material_ui.dart';

import '../../models/aquarium.dart';
import '../../models/feeding.dart';
import '../../services/feeding_service.dart';
import '../../state/aquapet_scope.dart';

const FeedingService _service = FeedingService();

Future<void> showFeedingScheduleSheet(
  BuildContext context,
  Aquarium tank, {
  FeedingSchedule? existing,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) =>
        FeedingScheduleSheet(tank: tank, existing: existing),
  );
}

class FeedingScheduleSheet extends StatefulWidget {
  final Aquarium tank;
  final FeedingSchedule? existing;

  const FeedingScheduleSheet({
    super.key,
    required this.tank,
    this.existing,
  });

  @override
  State<FeedingScheduleSheet> createState() => _FeedingScheduleSheetState();
}

class _FeedingScheduleSheetState extends State<FeedingScheduleSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _food;
  late final TextEditingController _amount;
  late final TextEditingController _times;
  late Set<int> _days;
  late bool _paused;

  @override
  void initState() {
    super.initState();
    _food = TextEditingController(text: widget.existing?.foodName ?? '');
    _amount =
        TextEditingController(text: widget.existing?.amount ?? '1 pinch');
    _times = TextEditingController(
      text: (widget.existing?.timesOfDay ?? const ['08:00', '18:00'])
          .join(', '),
    );
    _days = (widget.existing?.daysOfWeek ?? [1, 2, 3, 4, 5, 6, 7]).toSet();
    _paused = widget.existing?.isPaused ?? false;
  }

  @override
  void dispose() {
    _food.dispose();
    _amount.dispose();
    _times.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final times = _times.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    final schedule = widget.existing == null
        ? FeedingSchedule.create(
            aquariumId: widget.tank.id,
            foodName: _food.text,
            amount: _amount.text,
            timesOfDay: times,
            daysOfWeek: _days.toList(),
            isPaused: _paused,
          )
        : widget.existing!.copyWith(
            foodName: _food.text.trim(),
            amount: _amount.text.trim(),
            timesOfDay: times,
            daysOfWeek: _days.toList(),
            isPaused: _paused,
          );
    await AquapetScope.of(context).saveFeedingSchedule(schedule);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.existing == null
                    ? 'Add feeding schedule'
                    : 'Edit feeding schedule',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _food,
                decoration: const InputDecoration(
                  labelText: 'Food / type',
                  hintText: 'Flakes, pellets, frozen bloodworms…',
                ),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Enter a food name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amount,
                decoration: const InputDecoration(labelText: 'Amount per feed'),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Enter an amount' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _times,
                decoration: const InputDecoration(
                  labelText: 'Times per day (HH:mm)',
                  helperText: 'Comma-separated, e.g. 08:00, 18:00',
                ),
                validator: (v) {
                  final parts = (v ?? '')
                      .split(',')
                      .map((t) => t.trim())
                      .where((t) => t.isNotEmpty)
                      .toList();
                  if (parts.isEmpty ||
                      parts.any((t) => !_service.isValidTime(t))) {
                    return 'Use HH:mm (00:00–23:59), comma-separated';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Text('Days of week',
                  style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: List.generate(7, (index) {
                  final day = index + 1;
                  final selected = _days.contains(day);
                  return FilterChip(
                    label: Text(FeedingService.weekdayLabels[index]),
                    selected: selected,
                    onSelected: (value) => setState(() {
                      if (value) {
                        _days.add(day);
                      } else {
                        _days.remove(day);
                      }
                    }),
                  );
                }),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Paused'),
                value: _paused,
                onChanged: (v) => setState(() => _paused = v),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save schedule'),
              ),
              if (widget.existing != null) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () async {
                    final scope = AquapetScope.of(context);
                    final navigator = Navigator.of(context);
                    await scope.deleteFeedingSchedule(widget.existing!.id);
                    if (mounted) navigator.pop();
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete schedule'),
                  style: TextButton.styleFrom(foregroundColor: scheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
