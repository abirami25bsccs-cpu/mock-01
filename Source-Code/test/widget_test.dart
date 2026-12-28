import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aquapet/app/aquapet_app.dart';
import 'package:aquapet/data/fish_catalog_repository.dart';
import 'package:aquapet/data/local_storage_service.dart';
import 'package:aquapet/models/aquarium.dart';
import 'package:aquapet/models/feeding.dart';
import 'package:aquapet/models/fish.dart';
import 'package:aquapet/models/water_change.dart';
import 'package:aquapet/models/water_reading.dart';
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

  testWidgets('Water tab renders status chips and reading history',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final controller = AquapetController(
      LocalStorageService.withPreferences(prefs),
    );
    await controller.load();
    final tank = Aquarium.create(name: 'Betta Tank', volumeLitres: 30);
    await controller.addAquarium(tank);
    await controller.addWaterReading(WaterReading.create(
      aquariumId: tank.id,
      ph: 7.0,
      ammoniaPpm: 0,
      temperatureC: 25,
      note: 'Weekly test',
    ));

    await tester.pumpWidget(AquaPetApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Water'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Water quality · Betta Tank'), findsOneWidget);
    expect(find.text('Good'), findsWidgets);
    expect(find.textContaining('Weekly test'), findsOneWidget);
  });

  testWidgets('Water changes tab renders schedule, calculator and logs',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final controller = AquapetController(
      LocalStorageService.withPreferences(prefs),
    );
    await controller.load();
    final tank = Aquarium.create(name: 'Betta Tank', volumeLitres: 40);
    await controller.addAquarium(tank);
    await controller.saveWaterChangeSchedule(WaterChangeSchedule.create(
      aquariumId: tank.id,
      intervalDays: 7,
      percent: 25,
    ));
    await controller.addWaterChangeLog(WaterChangeLog.create(
      aquariumId: tank.id,
      percent: 25,
      litresChanged: 10,
      products: 'Dechlorinator',
    ));

    await tester.pumpWidget(AquaPetApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Water'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Water changes'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Water changes · Betta Tank'), findsOneWidget);
    expect(find.text('Volume calculator'), findsOneWidget);
    expect(find.textContaining('10.0 L'), findsWidgets);
    await tester.scrollUntilVisible(
      find.textContaining('Dechlorinator'),
      300,
    );
    expect(find.textContaining('Change history ('), findsOneWidget);
    expect(find.textContaining('Dechlorinator'), findsOneWidget);
  });

  testWidgets('Feeding tab shows checklist and one-tap mark fed',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final controller = AquapetController(
      LocalStorageService.withPreferences(prefs),
    );
    await controller.load();
    final tank = Aquarium.create(name: 'Betta Tank', volumeLitres: 30);
    await controller.addAquarium(tank);
    final schedule = FeedingSchedule.create(
      aquariumId: tank.id,
      foodName: 'Betta pellets',
      amount: '2 pellets',
      timesOfDay: ['08:00', '18:00'],
      daysOfWeek: [1, 2, 3, 4, 5, 6, 7],
    );
    await controller.saveFeedingSchedule(schedule);

    await tester.pumpWidget(AquaPetApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Feeding'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Feeding · Betta Tank'), findsOneWidget);
    expect(find.textContaining('Today’s feeding checklist'), findsOneWidget);
    expect(find.textContaining('Betta pellets (2 pellets)'), findsWidgets);
    expect(find.text('Feeding history (0)'), findsOneWidget);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    expect(find.text('Feeding history (1)'), findsOneWidget);
  });

  testWidgets('Fish tab shows compatibility verdict and roster',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final json = File('assets/data/fish_catalog.json').readAsStringSync();
    final catalog = FishCatalogRepository.fromJsonString(json);
    final controller = AquapetController(
      LocalStorageService.withPreferences(prefs),
      fishCatalog: catalog,
    );
    await controller.load();
    final tank = Aquarium.create(name: 'Community', volumeLitres: 100);
    await controller.addAquarium(tank);
    await controller.saveTankFish(TankFish(
      id: 'f-1',
      aquariumId: tank.id,
      speciesId: 'neon-tetra',
      count: 6,
      addedOn: DateTime(2026, 12, 27),
    ));

    await tester.pumpWidget(AquaPetApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fish'));
    await tester.pumpAndSettle();

    expect(find.text('Compatibility: Compatible'), findsOneWidget);
    expect(find.text('Neon Tetra'), findsOneWidget);
  });

  testWidgets('Alerts and Settings screens render and show rule toggles',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final controller = AquapetController(
      LocalStorageService.withPreferences(prefs),
    );
    await controller.load();
    final tank = Aquarium.create(name: 'Main Tank', volumeLitres: 80);
    await controller.addAquarium(tank);
    await controller.addWaterReading(WaterReading.create(
      aquariumId: tank.id,
      ph: 8.5,
      ammoniaPpm: 0.5,
      temperatureC: 25,
    ));

    await tester.pumpWidget(AquaPetApp(controller: controller));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alerts'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Active alerts (2)'), findsOneWidget);
    expect(find.text('Alert rules'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Export JSON backup'), findsOneWidget);
    expect(find.text('Load sample tank'), findsOneWidget);
  });

  testWidgets('Add aquarium modal sheet saves and persists via app root',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final controller = AquapetController(
      LocalStorageService.withPreferences(prefs),
    );
    await controller.load();

    await tester.pumpWidget(AquaPetApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add aquarium'));
    await tester.pumpAndSettle();
    expect(find.text('Save aquarium'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Aquarium name'),
      'Main Tank',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Volume (L)'),
      '120',
    );
    await tester.ensureVisible(find.text('Save aquarium'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save aquarium'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Save aquarium'), findsNothing);
    expect(controller.aquariums, hasLength(1));
    expect(controller.aquariums.single.name, 'Main Tank');
    expect(find.text('Main Tank'), findsOneWidget);
    expect(find.text('No aquariums yet'), findsNothing);

    final reloaded = AquapetController(
      LocalStorageService.withPreferences(prefs),
    );
    await reloaded.load();
    expect(reloaded.aquariums, hasLength(1));
    expect(reloaded.aquariums.single.volumeLitres, 120);
  });

  testWidgets('Log reading modal sheet saves and closes via app root',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final controller = AquapetController(
      LocalStorageService.withPreferences(prefs),
    );
    await controller.load();
    final tank = Aquarium.create(name: 'Main Tank', volumeLitres: 120);
    await controller.addAquarium(tank);

    await tester.pumpWidget(AquaPetApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log reading').first);
    await tester.pumpAndSettle();
    expect(find.text('Save reading'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Note (optional)'),
      'Weekly check',
    );
    await tester.ensureVisible(find.text('Save reading'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save reading'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Save reading'), findsNothing);
    expect(controller.readingsFor(tank.id), hasLength(1));
    expect(find.text('7.00'), findsOneWidget);

    await tester.tap(find.text('Water'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Weekly check'), findsOneWidget);
  });
}
