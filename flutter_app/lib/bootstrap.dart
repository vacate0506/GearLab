import 'dart:async';

import 'package:flutter/widgets.dart';

import 'app/gearlab_app.dart';
import 'platform/platform_factory.dart';
import 'presentation/editor/editor_controller.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final GearLabController controller = GearLabController(createAppPlatform());
  // Mount the UI immediately so Android never hangs on a blank splash while
  // camera assets and saved library photos decode asynchronously.
  runApp(GearLabApp(controller: controller));
  unawaited(controller.initialize(backgroundCameras: true));
}
