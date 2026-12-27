import 'package:material_ui/material_ui.dart';

import '../../models/aquarium.dart';
import '../../state/aquapet_scope.dart';

Future<void> showTankEditorSheet(
  BuildContext context, {
  Aquarium? tank,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => TankEditorSheet(tank: tank),
  );
}

class TankEditorSheet extends StatefulWidget {
  final Aquarium? tank;

  const TankEditorSheet({super.key, this.tank});

  @override
  State<TankEditorSheet> createState() => _TankEditorSheetState();
}

class _TankEditorSheetState extends State<TankEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _volume;
  late final TextEditingController _phMin;
  late final TextEditingController _phMax;
  late final TextEditingController _ammoniaMax;
  late final TextEditingController _tempMin;
  late final TextEditingController _tempMax;
  late String _waterType;

  @override
  void initState() {
    super.initState();
    final tank = widget.tank;
    _name = TextEditingController(text: tank?.name ?? '');
    _volume = TextEditingController(
        text: tank == null ? '' : tank.volumeLitres.toStringAsFixed(0));
    _phMin = TextEditingController(text: (tank?.phMin ?? 6.5).toString());
    _phMax = TextEditingController(text: (tank?.phMax ?? 7.8).toString());
    _ammoniaMax =
        TextEditingController(text: (tank?.ammoniaMaxPpm ?? 0.25).toString());
    _tempMin = TextEditingController(text: (tank?.tempMinC ?? 22).toString());
    _tempMax = TextEditingController(text: (tank?.tempMaxC ?? 28).toString());
    _waterType = tank?.waterType ?? 'freshwater';
  }

  @override
  void dispose() {
    _name.dispose();
    _volume.dispose();
    _phMin.dispose();
    _phMax.dispose();
    _ammoniaMax.dispose();
    _tempMin.dispose();
    _tempMax.dispose();
    super.dispose();
  }

  double? _number(String? text) => double.tryParse(text?.trim() ?? '');

  String? _validatePositive(String? text, String label) {
    final value = _number(text);
    if (value == null || value <= 0) return 'Enter a valid $label';
    return null;
  }

  String? _validatePh(String? text) {
    final value = _number(text);
    if (value == null || value < 0 || value > 14) return 'pH must be 0–14';
    return null;
  }

  String? _validateNonNegative(String? text) {
    final value = _number(text);
    if (value == null || value < 0) return 'Must be 0 or greater';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final controller = AquapetScope.of(context);
    final minPh = _number(_phMin.text)!;
    final maxPh = _number(_phMax.text)!;
    final minTemp = _number(_tempMin.text)!;
    final maxTemp = _number(_tempMax.text)!;
    final tank = widget.tank;

    if (tank == null) {
      await controller.addAquarium(Aquarium.create(
        name: _name.text,
        volumeLitres: _number(_volume.text)!,
        waterType: _waterType,
        phMin: minPh,
        phMax: maxPh,
        ammoniaMaxPpm: _number(_ammoniaMax.text)!,
        tempMinC: minTemp,
        tempMaxC: maxTemp,
      ));
    } else {
      await controller.updateAquarium(tank.copyWith(
        name: _name.text.trim(),
        volumeLitres: _number(_volume.text)!,
        waterType: _waterType,
        phMin: minPh,
        phMax: maxPh,
        ammoniaMaxPpm: _number(_ammoniaMax.text)!,
        tempMinC: minTemp,
        tempMaxC: maxTemp,
      ));
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.tank != null;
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
                isEdit ? 'Edit aquarium' : 'Add aquarium',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Aquarium name'),
                validator: (value) =>
                    (value?.trim().isEmpty ?? true) ? 'Enter a name' : null,
                autofocus: true,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _volume,
                      decoration: const InputDecoration(
                        labelText: 'Volume (L)',
                      ),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: (value) =>
                          _validatePositive(value, 'volume in litres'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _waterType,
                      decoration: const InputDecoration(labelText: 'Type'),
                      items: const [
                        DropdownMenuItem(
                            value: 'freshwater', child: Text('Freshwater')),
                        DropdownMenuItem(
                            value: 'saltwater', child: Text('Saltwater')),
                      ],
                      onChanged: (value) =>
                          setState(() => _waterType = value ?? 'freshwater'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Safe target ranges',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _phMin,
                      decoration: const InputDecoration(labelText: 'pH min'),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: _validatePh,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _phMax,
                      decoration: const InputDecoration(labelText: 'pH max'),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: _validatePh,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ammoniaMax,
                decoration: const InputDecoration(
                  labelText: 'Ammonia max (ppm)',
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: _validateNonNegative,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _tempMin,
                      decoration: const InputDecoration(labelText: 'Temp min (°C)'),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: (value) =>
                          _validatePositive(value, 'minimum temperature'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _tempMax,
                      decoration: const InputDecoration(labelText: 'Temp max (°C)'),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: (value) =>
                          _validatePositive(value, 'maximum temperature'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(isEdit ? 'Save changes' : 'Save aquarium'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
