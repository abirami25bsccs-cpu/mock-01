import 'package:material_ui/material_ui.dart';

import '../widgets/empty_state.dart';

class WaterScreen extends StatelessWidget {
  const WaterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.science_outlined,
      title: 'Water quality',
      message: 'Manual pH, ammonia and temperature logging with reading history arrives in M2.',
    );
  }
}
