import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app/gearlab_app.dart';
import 'design/tokens.dart';
import 'domain/app_update.dart';
import 'domain/catalog.dart';
import 'platform/app_platform.dart';
import 'platform/platform_factory.dart';
import 'presentation/editor/editor_controller.dart';

/// Configures crash-proof global error handlers and a minimal dependency-free
/// Safe Mode UI so unexpected widget or runtime errors never trap the user in
/// an unrecoverable grey/red Flutter box.
void installSafeModeErrorHandlers() {
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('GEARLAB FLUTTER ERROR: ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    debugPrint('GEARLAB UNHANDLED ERROR: $error\n$stack');
    return true;
  };
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return _SafeModeErrorCard(summary: details.exceptionAsString());
  };
}

class _SafeModeErrorCard extends StatelessWidget {
  const _SafeModeErrorCard({required this.summary});

  final String summary;

  @override
  Widget build(BuildContext context) {
    final bool isDark =
        PlatformDispatcher.instance.platformBrightness == Brightness.dark;
    final GlPalette p = isDark ? GlPalette.dark : GlPalette.light;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: p.canvas,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            if (constraints.maxHeight < 120 || constraints.maxWidth < 160) {
              return ClipRect(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.all(GlSpace.xs),
                      child: Text(
                        '!',
                        style: GlType.heading.copyWith(color: p.danger),
                      ),
                    ),
                  ),
                ),
              );
            }
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(GlSpace.lg),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: GlBreakpoint.narrowModal,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(GlSpace.lg),
                    decoration: BoxDecoration(
                      color: p.raised,
                      borderRadius: BorderRadius.circular(GlRadius.lg),
                      border: Border.all(color: p.lineStrong),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'GearLab $kAppVersion — Safe Mode',
                          style: GlType.heading.copyWith(color: p.ink),
                        ),
                        const SizedBox(height: GlSpace.sm),
                        Text(
                          'An unexpected UI error occurred. Restart GearLab or install the latest release from $kGitHubReleasesUrl.',
                          style: GlType.body.copyWith(color: p.ink2),
                        ),
                        const SizedBox(height: GlSpace.sm),
                        Text(
                          summary,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: GlType.caption.copyWith(color: p.danger),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  installSafeModeErrorHandlers();
  final AppPlatform platform = createAppPlatform();
  CameraCatalog.maxCachedFullImages = platform.isDesktop ? 12 : 6;
  final GearLabController controller = GearLabController(platform);
  // Mount the UI immediately so Android never hangs on a blank splash while
  // camera assets and saved library photos decode asynchronously.
  runApp(GearLabApp(controller: controller));
  unawaited(
    controller
        .initialize(backgroundCameras: true)
        .then((_) {
          controller.scheduleStartupPrompts();
        })
        .catchError((Object error, StackTrace stack) {
          debugPrint('GEARLAB INIT ERROR: $error\n$stack');
        }),
  );
}
