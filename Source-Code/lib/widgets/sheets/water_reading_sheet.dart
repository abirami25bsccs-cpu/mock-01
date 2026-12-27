import 'package:material_ui/material_ui.dart';

import '../../models/aquarium.dart';
import '../../models/water_reading.dart';
import '../../state/aquapet_scope.dart';

Future<void> showWaterReadingSheet(BuildContext context, Aquarium tank) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => WaterReadingSheet(tank: tank),
  );
}

class WaterReadingSheet extends StatefulWidget {
  final Aquarium tank;

  const WaterReadingSheet({super.key, required this.tank});

  @override
  State<WaterReadingSheet> createState() => _WaterReadingSheetState();
}

class _WaterReadingSheetState extends State<WaterReadingSheet> {
  final _formKey = GlobalKey<FormState>();
  final _ph = TextEditingController(text: '7.0');
  final _ammonia = TextEditingController(text: '0.0');
  final _temp = TextEditingController(text: '25.0');
  final _note = TextEditingController();

  @override
  void dispose() {
    _ph.dispose();
    _ammonia.dispose();
    _temp.dispose();
    _note.dispose();
    super.dispose();
  }

  double? _number(String? text) => double.tryParse(text?.trim() ?? '');

  String? _validateRange(String? text, double min, double max, String label) {
    final value = _number(text);
    if (value == null || value < min || value > max) {
      return 'Enter $label between $min and $max';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final controller = AquapetScope.of(context);
    await controller.addWaterReading(WaterReading.create(
      aquariumId: widget.tank.id,
      ph: _number(_ph.text)!,
      ammoniaPpm: _number(_ammonia.text)!,
      temperatureC: _number(_temp.text)!,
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
              Text('Log water reading',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text('Target: pH ${widget.tank.phMin.toStringAsFixed(1)}–'
                  '${widget.tank.phMax.toStringAsFixed(1)} · Ammonia ≤ '
                  '${widget.tank.ammoniaMaxPpm} ppm · '
                  '${widget.tank.tempMinC.toStringAsFixed(0)}–'
                  '${widget.tank.tempMaxC.toStringAsFixed(0)} °C',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 16),
              TextFormField(
                controller: _ph,
                decoration: const InputDecoration(labelText: 'pH'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => _validateRange(v, 0, 14, 'pH'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ammonia,
                decoration:
                    const InputDecoration(labelText: 'Ammonia (NH₃/NH₄⁺, ppm)'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => _validateRange(v, 0, 50, 'ammonia'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _temp,
                decoration: const InputDecoration(labelText: 'Temperature (°C)'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => _validateRange(v, 0, 45, 'temperature'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(labelText: 'Note (optional)'),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Save reading'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
