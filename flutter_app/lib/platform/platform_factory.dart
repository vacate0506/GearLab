import 'dart:io';

import 'android_app_platform.dart';
import 'app_platform.dart';
import 'macos_app_platform.dart';
import 'windows_app_platform.dart';

AppPlatform createAppPlatform() {
  if (Platform.isWindows) return WindowsAppPlatform();
  if (Platform.isAndroid) return AndroidAppPlatform();
  if (Platform.isMacOS) return MacosAppPlatform();
  return WindowsAppPlatform();
}
