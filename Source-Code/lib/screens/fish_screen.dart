import 'package:material_ui/material_ui.dart';

import '../widgets/empty_state.dart';

class FishScreen extends StatelessWidget {
  const FishScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.pets_outlined,
      title: 'Fish & compatibility',
      message: 'Fish species roster and compatibility checking arrive in M5.',
    );
  }
}
