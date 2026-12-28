import 'package:material_ui/material_ui.dart';

import '../state/aquapet_controller.dart';
import '../state/aquapet_scope.dart';
import '../widgets/app_shell.dart';
import 'theme.dart';

class AquaPetApp extends StatelessWidget {
  final AquapetController controller;

  const AquaPetApp({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    // Keep AquapetScope above MaterialApp's root Navigator so modal sheets,
    // dialogs and pushed routes all inherit the controller automatically.
    return AquapetScope(
      controller: controller,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => MaterialApp(
          title: 'AquaPet',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.settings.themeModeValue,
          home: const AppShell(),
        ),
      ),
    );
  }
}
