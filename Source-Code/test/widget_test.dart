import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aquapet/app/aquapet_app.dart';
import 'package:aquapet/data/local_storage_service.dart';
import 'package:aquapet/models/aquarium.dart';
import 'package:aquapet/state/aquapet_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('AquaPet shows empty state and five bottom navigation items',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final controller = AquapetController(
      LocalStorageService.withPreferences(prefs),
    );
    await controller.load();

    await tester.pumpWidget(AquaPetApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('AquaPet'), findsOneWidget);
    expect(find.text('No aquariums yet'), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
  });

  testWidgets('AquaPet renders an added aquarium on Today', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final controller = AquapetController(
      LocalStorageService.withPreferences(prefs),
    );
    await controller.load();
    await controller.addAquarium(
      Aquarium.create(name: 'Betta Tank', volumeLitres: 30),
    );

    await tester.pumpWidget(AquaPetApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('No aquariums yet'), findsNothing);
    expect(find.text('Betta Tank'), findsOneWidget);
    expect(find.text('30 L · freshwater · pH 6.5–7.8 · 22–28 °C'),
        findsOneWidget);
  });
}
