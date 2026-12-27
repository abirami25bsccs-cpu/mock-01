import 'package:material_ui/material_ui.dart';

import '../services/water_quality_service.dart';

Color statusColor(ParameterStatus status, ColorScheme scheme) {
  switch (status) {
    case ParameterStatus.good:
      return Colors.green;
    case ParameterStatus.watch:
      return Colors.amber.shade800;
    case ParameterStatus.danger:
      return scheme.error;
  }
}

class StatusChip extends StatelessWidget {
  final ParameterStatus status;
  final String? label;

  const StatusChip({super.key, required this.status, this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = statusColor(status, scheme);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label ?? const WaterQualityService().statusLabel(status),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
