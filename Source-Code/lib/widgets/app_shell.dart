import 'package:material_ui/material_ui.dart';

import '../screens/alerts_screen.dart';
import '../screens/feeding_screen.dart';
import '../screens/fish_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/today_screen.dart';
import '../screens/water_screen.dart';
import '../state/aquapet_scope.dart';
import 'sheets/tank_editor_sheet.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = [
    TodayScreen(),
    WaterScreen(),
    FeedingScreen(),
    FishScreen(),
    AlertsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final controller = AquapetScope.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final alertCount = controller.activeAlerts().length;
        return Scaffold(
          appBar: AppBar(
            title: const Text('AquaPet'),
            actions: [
              if (_selectedIndex == 0)
                IconButton(
                  tooltip: 'Add aquarium',
                  icon: const Icon(Icons.add),
                  onPressed: () => showTankEditorSheet(context),
                ),
              IconButton(
                tooltip: 'Settings',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AquapetScope(
                        controller: controller,
                        child: const SettingsScreen(),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          body: SafeArea(
            child: IndexedStack(
              index: _selectedIndex,
              children: _pages,
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Today',
              ),
              const NavigationDestination(
                icon: Icon(Icons.water_drop_outlined),
                selectedIcon: Icon(Icons.water_drop),
                label: 'Water',
              ),
              const NavigationDestination(
                icon: Icon(Icons.restaurant_menu_outlined),
                selectedIcon: Icon(Icons.restaurant_menu),
                label: 'Feeding',
              ),
              const NavigationDestination(
                icon: Icon(Icons.pets_outlined),
                selectedIcon: Icon(Icons.pets),
                label: 'Fish',
              ),
              NavigationDestination(
                icon: Badge.count(
                  count: alertCount,
                  isLabelVisible: alertCount > 0,
                  child: const Icon(Icons.notifications_outlined),
                ),
                selectedIcon: Badge.count(
                  count: alertCount,
                  isLabelVisible: alertCount > 0,
                  child: const Icon(Icons.notifications),
                ),
                label: 'Alerts',
              ),
            ],
          ),
        );
      },
    );
  }
}
