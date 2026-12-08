import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'models.dart';

const Map<String, String> _brandDisplayPrefix = <String, String>{
  'RICOH': 'Ricoh',
  'FUJIFILM': 'Fujifilm',
  'NIKON': 'Nikon',
  'SONY': 'Sony',
  'LUMIX': 'Lumix',
  'CANON': 'Canon',
  'LEICA': 'Leica',
  'OLYMPUS': 'Olympus',
  'OM SYSTEM': 'OM System',
  'CONTAX': 'Contax',
  'PENTAX': 'Pentax',
  'ROLLEI': 'Rollei',
  'HASSELBLAD': 'Hasselblad',
  'MINOLTA': 'Minolta',
};

CameraTemplate _d(
  String id,
  String brand,
  String model,
  double aspect,
  Rect screen, {
  String? asset,
  String? displayName,
  CameraFinish? finish,
  double screenInset = 0.06,
}) => CameraTemplate(
  id: id,
  asset: asset ?? 'assets/cameras/$id.webp',
  brand: brand,
  model: model,
  displayName: displayName ?? '${_brandDisplayPrefix[brand] ?? brand} $model',
  aspect: aspect,
  screen: screen,
  screenInset: screenInset,
  finish: finish,
);

CameraTemplate _f(
  String id,
  String brand,
  String model,
  double aspect, {
  String? asset,
  String? displayName,
  CameraFinish? finish,
  double screenInset = 0,
}) => CameraTemplate(
  id: id,
  asset: asset ?? 'assets/cameras/$id.webp',
  brand: brand,
  model: model,
  displayName: displayName ?? '${_brandDisplayPrefix[brand] ?? brand} $model',
  aspect: aspect,
  screen: Rect.zero,
  screenInset: screenInset,
  category: CameraCategory.film,
  finish: finish,
);

class CameraCatalog {
  static final List<CameraTemplate> all = List<CameraTemplate>.unmodifiable(
    <CameraTemplate>[
    _d('ricoh-gr4', 'RICOH', 'GR IV', 855 / 502, const Rect.fromLTWH(0.051990, 0.186895, 0.642220, 0.715795)),
    _d('ricoh-gr3x', 'RICOH', 'GR IIIx', 760 / 453, const Rect.fromLTWH(0.069737, 0.291391, 0.569737, 0.607064), screenInset: 0),
    _d('fujifilm-x100vi', 'FUJIFILM', 'X100VI', 632 / 362, const Rect.fromLTWH(0.1076, 0.3011, 0.5301, 0.6215), asset: 'assets/cameras/fujifilm-x100vi-silver.webp'),
    _d('fujifilm-xm5', 'FUJIFILM', 'X-M5', 632 / 367, const Rect.fromLTWH(0.1277, 0.2343, 0.6044, 0.6894), asset: 'assets/cameras/fujifilm-xm5-silver.webp'),
    _d('fujifilm-gfx100-ii', 'FUJIFILM', 'GFX100 II', 825 / 660, const Rect.fromLTWH(0.065455, 0.460606, 0.506667, 0.443939)),
    _d('fujifilm-gfx100rf', 'FUJIFILM', 'GFX100RF', 937 / 581, const Rect.fromLTWH(0.124867, 0.356282, 0.518677, 0.574871)),
    _d('fujifilm-x-e5', 'FUJIFILM', 'X-E5', 921 / 505, const Rect.fromLTWH(0.081433, 0.295050, 0.575461, 0.600000)),
    _d('fujifilm-x-h2', 'FUJIFILM', 'X-H2', 939 / 639, const Rect.fromLTWH(0.111821, 0.477308, 0.529286, 0.503912)),
    _d('fujifilm-x-h2s', 'FUJIFILM', 'X-H2S', 923 / 628, const Rect.fromLTWH(0.114843, 0.485669, 0.534128, 0.514331)),
    _d('fujifilm-x-s10', 'FUJIFILM', 'X-S10', 953 / 611, const Rect.fromLTWH(0.115425, 0.499182, 0.561385, 0.458265)),
    _d('fujifilm-x-s20', 'FUJIFILM', 'X-S20', 1089 / 707, const Rect.fromLTWH(0.172635, 0.431400, 0.479339, 0.480905)),
    _d('fujifilm-x-t30-iii', 'FUJIFILM', 'X-T30 III', 921 / 593, const Rect.fromLTWH(0.115092, 0.413153, 0.597177, 0.539629)),
    _d('fujifilm-x-t5', 'FUJIFILM', 'X-T5', 997 / 655, const Rect.fromLTWH(0.110331, 0.465649, 0.536610, 0.503817)),
    _d('fujifilm-x-t50', 'FUJIFILM', 'X-T50', 923 / 602, const Rect.fromLTWH(0.130011, 0.373754, 0.574215, 0.573090)),
    _d('nikon-z5ii', 'NIKON', 'Z5II', 678 / 494, const Rect.fromLTWH(0.1327, 0.4251, 0.5383, 0.5020)),
    _d('nikon-z5ii-c', 'NIKON', 'Z5II C', 686 / 410, const Rect.fromLTWH(108 / 686, 122 / 410, 367 / 686, 256 / 410)),
    _d('nikon-z6iii', 'NIKON', 'Z6III', 678 / 481, const Rect.fromLTWH(0.1490, 0.4595, 0.4985, 0.4449)),
    _d('nikon-z8', 'NIKON', 'Z8', 586 / 459, const Rect.fromLTWH(0.1134, 0.4227, 0.5573, 0.5054)),
    _d('nikon-z9', 'NIKON', 'Z9', 588 / 565, const Rect.fromLTWH(0.149660, 0.417699, 0.413265, 0.286726), screenInset: 0),
    _d('nikon-zr', 'NIKON', 'ZR', 678 / 435, const Rect.fromLTWH(0.1372, 0.1563, 0.6460, 0.7379)),
    _d('nikon-z30', 'NIKON', 'Z30', 678 / 400, const Rect.fromLTWH(0.081121, 0.262500, 0.597345, 0.655000)),
    _d('nikon-z50ii', 'NIKON', 'Z50II', 686 / 493, const Rect.fromLTWH(0.142857, 0.409736, 0.553936, 0.525355)),
    _d('nikon-zf', 'NIKON', 'Zf', 686 / 476, const Rect.fromLTWH(0.131195, 0.451681, 0.498542, 0.478992)),
    _d('nikon-zfc', 'NIKON', 'Zfc', 672 / 452, const Rect.fromLTWH(0.148810, 0.435841, 0.495536, 0.497788)),
    _d('sony-a7c2', 'SONY', 'α7C II', 518 / 290, const Rect.fromLTWH(0.1795, 0.3552, 0.4517, 0.5448), finish: CameraFinish.black, screenInset: 0),
    _d('sony-a7c2-s', 'SONY', 'α7C II', 632 / 353, const Rect.fromLTWH(0.1804, 0.3569, 0.4525, 0.5382), asset: 'assets/cameras/sony-a7c2-silver.webp', finish: CameraFinish.silver, screenInset: 0),
    _d('sony-zv-e10', 'SONY', 'ZV-E10', 639 / 350, const Rect.fromLTWH(0.133020, 0.148571, 0.560250, 0.702857)),
    _d('sony-a7-iv', 'SONY', 'α7 IV', 642 / 450, const Rect.fromLTWH(0.115265, 0.413333, 0.518692, 0.484444)),
    _d('sony-a7-v', 'SONY', 'α7 V', 533 / 369, const Rect.fromLTWH(0.138837, 0.417344, 0.478424, 0.463415), screenInset: 0),
    _d('sony-a7r-v', 'SONY', 'α7R V', 760 / 524, const Rect.fromLTWH(0.132895, 0.421756, 0.478947, 0.463740), screenInset: 0),
    _d('sony-a6700', 'SONY', 'α6700', 760 / 415, const Rect.fromLTWH(0.172368, 0.327711, 0.481579, 0.592771), screenInset: 0),
    _d('lumix-s9', 'LUMIX', 'S9', 624 / 359, const Rect.fromLTWH(0.1827, 0.3593, 0.4679, 0.5432), finish: CameraFinish.black, screenInset: 0),
    _d('lumix-s9-s', 'LUMIX', 'S9', 1704 / 981, const Rect.fromLTWH(0.1837, 0.3588, 0.4654, 0.5423), asset: 'assets/cameras/lumix-s9-silver.webp', finish: CameraFinish.silver, screenInset: 0),
    _d('lumix-s5', 'LUMIX', 'S5', 403 / 281, const Rect.fromLTWH(0.161290, 0.501779, 0.454094, 0.437722), screenInset: 0),
    _d('lumix-s5ii', 'LUMIX', 'S5II', 642 / 490, const Rect.fromLTWH(0.115265, 0.489796, 0.549844, 0.465306)),
    _d('lumix-s1r2', 'LUMIX', 'S1R2', 680 / 509, const Rect.fromLTWH(0.161765, 0.532417, 0.467647, 0.416503), screenInset: 0),
    _d('lumix-s1m2', 'LUMIX', 'S1M2', 680 / 509, const Rect.fromLTWH(0.161765, 0.532417, 0.467647, 0.416503), screenInset: 0),
    _d('lumix-s1h', 'LUMIX', 'S1H', 973 / 705, const Rect.fromLTWH(0.1593, 0.5489, 0.4296, 0.3957), screenInset: 0),
    _d('canon-eos-6d', 'CANON', 'EOS 6D', 642 / 499, const Rect.fromLTWH(0.161994, 0.454910, 0.431464, 0.382766)),
    _d('canon-eos-r5', 'CANON', 'EOS R5', 725 / 535, const Rect.fromLTWH(0.095172, 0.409346, 0.543448, 0.543925)),
    _d('canon-eos-r5-mark-ii', 'CANON', 'EOS R5 Mark II', 536 / 407, const Rect.fromLTWH(0.128731, 0.429975, 0.507463, 0.501229)),
    _d('canon-eos-r5c', 'CANON', 'EOS R5 C', 760 / 545, const Rect.fromLTWH(0.115789, 0.458716, 0.473684, 0.440367), screenInset: 0),
    _d('canon-eos-r6-mark-ii', 'CANON', 'EOS R6 Mark II', 760 / 559, const Rect.fromLTWH(0.138158, 0.474061, 0.453947, 0.411449), screenInset: 0),
    _d('canon-eos-r6-mark-iii', 'CANON', 'EOS R6 Mark III', 513 / 383, const Rect.fromLTWH(0.099415, 0.441253, 0.510721, 0.501305)),
    _d('canon-eos-r6-v', 'CANON', 'EOS R6 V', 517 / 326, const Rect.fromLTWH(0.127660, 0.303681, 0.473888, 0.585890)),
    _d('canon-eos-r8', 'CANON', 'EOS R8', 569 / 393, const Rect.fromLTWH(0.172232, 0.452926, 0.441125, 0.424936)),
    _d('canon-eos-r8-mark-ii', 'CANON', 'EOS R8 Mark II', 504 / 353, const Rect.fromLTWH(0.156746, 0.427762, 0.521825, 0.498584)),
    _d('canon-powershot-v1', 'CANON', 'PowerShot V1', 542 / 324, const Rect.fromLTWH(0.162362, 0.311728, 0.523985, 0.586420), screenInset: 0),
    _d('canon-sx220', 'CANON', 'PowerShot SX220 HS', 760 / 442, const Rect.fromLTWH(0.064474, 0.260181, 0.682895, 0.631222), screenInset: 0),
    _d('leica-q3', 'LEICA', 'Q3', 760 / 459, const Rect.fromLTWH(0.152632, 0.374728, 0.450000, 0.531590), screenInset: 0),
    _d('olympus-em5-ii', 'OLYMPUS', 'OM-D E-M5 Mark II', 760 / 506, const Rect.fromLTWH(0.148684, 0.409091, 0.490789, 0.492095), screenInset: 0),
    _d('om-system-om3', 'OM SYSTEM', 'OM-3', 760 / 471, const Rect.fromLTWH(0.134211, 0.397028, 0.435526, 0.471338), screenInset: 0),
    _f('canon-ae1-film', 'CANON', 'AE-1', 1051 / 685, screenInset: 0),
    _f('contax-g1-film', 'CONTAX', 'G1', 1060 / 610, screenInset: 0),
    _f('contax-t2-film', 'CONTAX', 'T2', 1100 / 665, screenInset: 0),
    _f('nikon-f3-film', 'NIKON', 'F3 HP', 1017 / 678, screenInset: 0),
    _f('leica-m6-film', 'LEICA', 'M6', 1023 / 571, screenInset: 0),
    _f('nikon-fm2-film', 'NIKON', 'FM2', 1100 / 691, screenInset: 0),
    _f('olympus-om1-film', 'OLYMPUS', 'OM-1', 1064 / 680, screenInset: 0),
    _f('nikon-fe-film', 'NIKON', 'FE', 1100 / 780, screenInset: 0),
    _f('nikon-f80-film', 'NIKON', 'F80', 1000 / 727, screenInset: 0),
    _f('pentax-17-film', 'PENTAX', '17', 811 / 476, screenInset: 0),
    _f('rollei-35af-film', 'ROLLEI', '35AF', 1040 / 731, screenInset: 0),
    _f('olympus-mju-ii-film', 'OLYMPUS', 'μ[mju:]-II', 1040 / 582, screenInset: 0),
    _f('hasselblad-500cm-film', 'HASSELBLAD', '500C/M', 952 / 797, screenInset: 0),
    _f('minolta-x700-film', 'MINOLTA', 'X-700', 1040 / 771, screenInset: 0),
    ],
  );

  static final Map<String, ui.Image> images = <String, ui.Image>{};
  static final List<String> _lruOrder = <String>[];
  static final Map<String, Future<ui.Image?>> _inFlight =
      <String, Future<ui.Image?>>{};
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static String? _pinnedId;

  /// Maximum number of full-resolution camera body GPU textures kept resident
  /// simultaneously. Camera picker cards use lightweight thumbnails via
  /// `Image.asset(..., cacheWidth: 280)`, so only active/recent bodies need
  /// full-resolution `ui.Image` decoding.
  static int maxCachedFullImages = 6;

  static final Map<String, CameraTemplate> _byId = <String, CameraTemplate>{
    for (final CameraTemplate template in all) template.id: template,
  };

  static CameraTemplate find(String id) => _byId[id] ?? all.first;

  /// Marks [id] as the active camera so the LRU cache will not evict it.
  static void pin(String id) {
    final String resolved = find(id).id;
    _pinnedId = resolved;
    if (images.containsKey(resolved)) {
      _touchLru(resolved);
    }
  }

  static void _touchLru(String id) {
    _lruOrder.remove(id);
    _lruOrder.add(id);
  }

  static void _evictOverflow({String? protectId}) {
    final int limit = maxCachedFullImages < 1 ? 1 : maxCachedFullImages;
    while (images.length > limit && _lruOrder.isNotEmpty) {
      final int victimIdx = _lruOrder.indexWhere(
        (String id) => id != _pinnedId && id != protectId,
      );
      if (victimIdx < 0) break;
      final String victimId = _lruOrder.removeAt(victimIdx);
      final ui.Image? evicted = images.remove(victimId);
      evicted?.dispose();
    }
  }

  /// Decodes a single full-resolution camera body asset on demand,
  /// deduplicating concurrent requests, keeping GPU memory bounded via LRU,
  /// and notifying [revision] once ready.
  static Future<ui.Image?> loadOne(String id) {
    final CameraTemplate template = find(id);
    final ui.Image? cached = images[template.id];
    if (cached != null) {
      _touchLru(template.id);
      return Future<ui.Image?>.value(cached);
    }
    final Future<ui.Image?>? active = _inFlight[template.id];
    if (active != null) return active;
    final Future<ui.Image?> task = _decodeTemplate(template);
    _inFlight[template.id] = task;
    return task;
  }

  static Future<ui.Image?> _decodeTemplate(CameraTemplate template) async {
    try {
      final ByteData data = await rootBundle.load(template.asset);
      final ui.Codec codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
      );
      final ui.FrameInfo frame = await codec.getNextFrame();
      codec.dispose();
      final ui.Image previous = images.putIfAbsent(
        template.id,
        () => frame.image,
      );
      if (!identical(previous, frame.image)) {
        frame.image.dispose();
        _touchLru(template.id);
        return previous;
      }
      _touchLru(template.id);
      _evictOverflow(protectId: template.id);
      revision.value++;
      return frame.image;
    } catch (_) {
      return null;
    } finally {
      _inFlight.remove(template.id);
    }
  }

  @visibleForTesting
  static void clearCacheForTesting() {
    for (final ui.Image img in images.values) {
      img.dispose();
    }
    images.clear();
    _lruOrder.clear();
    _inFlight.clear();
    _pinnedId = null;
  }
}
