import 'package:material_ui/material_ui.dart';

import '../../models/aquarium.dart';
import '../../models/water_change.dart';
import '../../services/schedule_service.dart';
import '../../state/aquapet_scope.dart';

const ScheduleService _math = ScheduleService();

Future<void> showWaterChangeScheduleSheet(
  BuildContext context,
  Aquarium tank, {
  WaterChangeSchedule? existing,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) =>
        WaterChangeScheduleSheet(tank: tank, existing: existing),
  );
}

class WaterChangeScheduleSheet extends StatefulWidget {
  final Aquarium tank;
  final WaterChangeSchedule? existing;

  const WaterChangeScheduleSheet({
    super.key,
    required this.tank,
    this.existing,
  });

  @override
  State<WaterChangeScheduleSheet> createState() =>
      _WaterChangeScheduleSheetState();
}

class _WaterChangeScheduleSheetState extends State<WaterChangeScheduleSheet> {
  late final TextEditingController _interval;
  late final TextEditingController _percent;
  late bool _paused;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _interval = TextEditingController(
      text: '${widget.existing?.intervalDays ?? _math.suggestedIntervalDays(widget.tank)}',
    );
    _percent = TextEditingController(
      text: '${widget.existing?.percent ?? _math.suggestedPercent(widget.tank)}',
    );
    _paused = widget.existing?.isPaused ?? false;
  }

  @override
  void dispose() {
    _interval.dispose();
    _percent.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final schedule = WaterChangeSchedule.create(
      aquariumId: widget.tank.id,
      intervalDays: int.parse(_interval.text.trim()),
      percent: double.parse(_percent.text.trim()),
      isPaused: _paused,
    );
    await AquapetScope.of(context).saveWaterChangeSchedule(schedule);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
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
                    ? 'Water change schedule'
                    : 'Edit water change schedule',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _interval,
                decoration: const InputDecoration(
                  labelText: 'Interval (days)',
                  helperText: 'e.g. 7 weekly, 14 biweekly, 30 monthly',
                ),
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  if (n == null || n < 1 || n > 365) {
                    return 'Enter 1–365 days';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _percent,
                decoration: InputDecoration(
                  labelText: 'Default change (%)',
                  helperText:
                      '≈ ${_math.litresForPercent(widget.tank.volumeLitres, double.tryParse(_percent.text) ?? 0).toStringAsFixed(1)} L for ${widget.tank.volumeLitres.toStringAsFixed(0)} L tank',
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final n = double.tryParse(v?.trim() ?? '');
                  if (n == null || !_math.isValidPercent(n)) {
                    return 'Enter 1–100%';
                  }
                  return null;
                },
                onChanged: (_) => setState(() {}),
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
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showWaterChangeLogSheet(
  BuildContext context,
  Aquarium tank, {
  WaterChangeSchedule? schedule,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) =>
        WaterChangeLogSheet(tank: tank, schedule: schedule),
  );
}

class WaterChangeLogSheet extends StatefulWidget {
  final Aquarium tank;
  final WaterChangeSchedule? schedule;

  const WaterChangeLogSheet({
    super.key,
    required this.tank,
    this.schedule,
  });

  @override
  State<WaterChangeLogSheet> createState() => _WaterChangeLogSheetState();
}

class _WaterChangeLogSheetState extends State<WaterChangeLogSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _percent;
  late final TextEditingController _litres;
  final _products = TextEditingController();
  final _note = TextEditingController();
  bool _gravelVacuum = false;
  bool _useLitres = false;

  @override
  void initState() {
    super.initState();
    final percent = widget.schedule?.percent ??
        _math.suggestedPercent(widget.tank);
    _percent = TextEditingController(text: '$percent');
    _litres = TextEditingController(
      text: '${_math.litresForPercent(widget.tank.volumeLitres, percent)}',
    );
  }

  @override
  void dispose() {
    _percent.dispose();
    _litres.dispose();
    _products.dispose();
    _note.dispose();
    super.dispose();
  }

  void _onPercentChanged(String value) {
    final p = double.tryParse(value);
    if (p != null) {
      _litres.text =
          '${_math.litresForPercent(widget.tank.volumeLitres, p)}';
    }
  }

  void _onLitresChanged(String value) {
    final l = double.tryParse(value);
    if (l != null) {
      _percent.text =
          '${_math.percentForLitres(widget.tank.volumeLitres, l)}';
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await AquapetScope.of(context).addWaterChangeLog(WaterChangeLog.create(
      aquariumId: widget.tank.id,
      percent: double.parse(_percent.text.trim()),
      litresChanged: double.parse(_litres.text.trim()),
      products: _products.text,
      gravelVacuum: _gravelVacuum,
      note: _note.text,
    ));
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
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
              Text('Log partial water change',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text('${widget.tank.name} · '
                  '${widget.tank.volumeLitres.toStringAsFixed(0)} L tank',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('By %')),
                  ButtonSegment(value: true, label: Text('By litres')),
                ],
                selected: {_useLitres},
                onSelectionChanged: (v) =>
                    setState(() => _useLitres = v.first),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _percent,
                decoration:
                    const InputDecoration(labelText: 'Water changed (%)'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final n = double.tryParse(v?.trim() ?? '');
                  if (n == null || !_math.isValidPercent(n)) {
                    return 'Enter 1–100%';
                  }
                  return null;
                },
                onChanged: _useLitres ? null : _onPercentChanged,
                enabled: !_useLitres,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _litres,
                decoration: const InputDecoration(labelText: 'Volume (L)'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final n = double.tryParse(v?.trim() ?? '');
                  if (n == null || !_math.isValidLitres(widget.tank, n)) {
                    return 'Enter 1–${widget.tank.volumeLitres.toStringAsFixed(0)} L';
                  }
                  return null;
                },
                onChanged: _useLitres ? _onLitresChanged : null,
                enabled: _useLitres,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _products,
                decoration: const InputDecoration(
                    labelText: 'Products / dechlorinator (optional)'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Gravel vacuum'),
                subtitle: const Text('Reminders: match temperature, treat tap water'),
                value: _gravelVacuum,
                onChanged: (v) => setState(() => _gravelVacuum = v),
              ),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check),
                label: const Text('Save water change'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
