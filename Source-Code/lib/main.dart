import 'package:material_ui/material_ui.dart';

import 'app/aquapet_app.dart';
import 'data/local_storage_service.dart';
import 'state/aquapet_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = LocalStorageService();
  await storage.init();
  final controller = AquapetController(storage);
  await controller.load();
  await controller.loadFishCatalog();
  runApp(AquaPetApp(controller: controller));
}
