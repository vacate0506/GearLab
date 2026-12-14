import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/domain/poster_renderer.dart';
import 'package:material_ui/material_ui.dart';

import 'support/test_helpers.dart';

/// FNV-1a 64-bit. Stable across runs and platforms, and captures any change in
/// the rendered RGBA bytes without requiring a binary golden file.
int _fnv1a(List<int> bytes) {
  int hash = 0xcbf29ce484222325;
  for (final int byte in bytes) {
    hash ^= byte;
    hash = (hash * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF;
  }
  return hash;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('poster pixels stay byte-identical', () async {
    final ui.Image camera = await makeSolidImage(600, 400, const Color(0xFF9AA0A6));
    final ui.Image photo = await makeSolidImage(300, 300, const Color(0xFF2F6F9F));
    const CameraTemplate template = CameraTemplate(
      id: 'test-camera',
      asset: 'unused',
      brand: 'TEST',
      model: 'X1',
      displayName: 'Test X1',
      aspect: 1.5,
      screen: Rect.fromLTWH(0.1, 0.2, 0.6, 0.5),
      screenInset: 0.06,
    );
    final StyleSettings style = StyleSettings(
      cameraId: 'test-camera',
      cameraScale: 0.5,
      title: 'Test X1',
      subtitle: 'Shanghai · 2026',
    );
    final ui.Image rendered = await renderPoster(
      plan: PosterPlan.forWidth(1080, 1),
      style: style,
      template: template,
      camera: camera,
      photo: photo,
    );
    try {
      final ByteData? data = await rendered.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      expect(data, isNotNull);
      final int hash = _fnv1a(data!.buffer.asUint8List());
      expect(
        hash,
        0x71b1763ae4c1552d,
        reason: 'The poster renderer is a business invariant; pixels must not '
            'change during UI-only refactors.',
      );
    } finally {
      rendered.dispose();
      camera.dispose();
      photo.dispose();
    }
  });
}
