import 'package:material_ui/material_ui.dart';

import '../widgets/empty_state.dart';

class FeedingScreen extends StatelessWidget {
  const FeedingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.restaurant_menu_outlined,
      title: 'Feeding schedules',
      message: 'Feeding schedules and mark-fed history arrive in M4.',
    );
  }
}
