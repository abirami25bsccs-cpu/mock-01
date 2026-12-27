import 'package:material_ui/material_ui.dart';

import '../widgets/empty_state.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmptyState(
      icon: Icons.notifications_none,
      title: 'Alerts',
      message: 'Water-quality and overdue-task alerts arrive in M6.',
    );
  }
}
