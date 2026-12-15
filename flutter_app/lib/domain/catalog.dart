import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'canvas_utils.dart';
import 'exif_metadata.dart';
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
  'SIGMA': 'Sigma',
  'DJI': 'DJI',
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
    _d('ricoh-gr3x', 'RICOH', 'GR IIIx', 760 / 453, const Rect.fromLTWH(0.069737, 0.291391, 0.609737, 0.607064), screenInset: 0),
    _d('ricoh-gx100', 'RICOH', 'GX100', 443 / 257, const Rect.fromLTWH(0.054176, 0.369650, 0.455982, 0.575875), screenInset: 0),
    _d('fujifilm-x100vi', 'FUJIFILM', 'X100VI', 632 / 362, const Rect.fromLTWH(0.1076, 0.3011, 0.5301, 0.6215), asset: 'assets/cameras/fujifilm-x100vi-silver.webp'),
    _d('fujifilm-xm5', 'FUJIFILM', 'X-M5', 632 / 367, const Rect.fromLTWH(0.1277, 0.2343, 0.6044, 0.6894), asset: 'assets/cameras/fujifilm-xm5-silver.webp'),
    _d('fujifilm-gfx100-ii', 'FUJIFILM', 'GFX100 II', 825 / 660, const Rect.fromLTWH(0.065455, 0.460606, 0.506667, 0.443939)),
    _d('fujifilm-gfx100rf', 'FUJIFILM', 'GFX100RF', 960 / 601, const Rect.fromLTWH(0.104167, 0.329451, 0.550000, 0.602329)),
    _d('fujifilm-x-e1', 'FUJIFILM', 'X-E1', 498 / 279, const Rect.fromLTWH(0.176707, 0.347670, 0.415663, 0.559140), screenInset: 0),
    _d('fujifilm-x-e5', 'FUJIFILM', 'X-E5', 921 / 505, const Rect.fromLTWH(0.081433, 0.295050, 0.575461, 0.600000)),
    _d('fujifilm-x-h2', 'FUJIFILM', 'X-H2', 939 / 639, const Rect.fromLTWH(0.111821, 0.477308, 0.529286, 0.503912)),
    _d('fujifilm-x-h2s', 'FUJIFILM', 'X-H2S', 923 / 628, const Rect.fromLTWH(0.114843, 0.485669, 0.534128, 0.514331)),
    _d('fujifilm-x-s10', 'FUJIFILM', 'X-S10', 953 / 611, const Rect.fromLTWH(0.195425, 0.469182, 0.481385, 0.488265)),
    _d('fujifilm-x-s20', 'FUJIFILM', 'X-S20', 960 / 623, const Rect.fromLTWH(0.172635, 0.431400, 0.479339, 0.480905)),
    _d('fujifilm-x-t30-iii', 'FUJIFILM', 'X-T30 III', 921 / 593, const Rect.fromLTWH(0.115092, 0.413153, 0.597177, 0.539629), finish: CameraFinish.black),
    _d('fujifilm-x-t30-iii-s', 'FUJIFILM', 'X-T30 III', 500 / 324, const Rect.fromLTWH(0.140000, 0.401235, 0.494000, 0.515432), asset: 'assets/cameras/fujifilm-x-t30-iii-silver.webp', finish: CameraFinish.silver, screenInset: 0),
    _d('fujifilm-x-t3', 'FUJIFILM', 'X-T3', 960 / 646, const Rect.fromLTWH(0.115208, 0.449752, 0.494167, 0.462012), screenInset: 0),
    _d('fujifilm-x-t4', 'FUJIFILM', 'X-T4', 960 / 630, const Rect.fromLTWH(0.125000, 0.415000, 0.506000, 0.484000), finish: CameraFinish.black, screenInset: 0),
    _d('fujifilm-x-t4-s', 'FUJIFILM', 'X-T4', 960 / 632, const Rect.fromLTWH(0.125000, 0.415000, 0.506000, 0.484000), asset: 'assets/cameras/fujifilm-x-t4-silver.webp', finish: CameraFinish.silver, screenInset: 0),
    _d('fujifilm-x-t5', 'FUJIFILM', 'X-T5', 960 / 631, const Rect.fromLTWH(0.110331, 0.465649, 0.536610, 0.503817), finish: CameraFinish.black),
    _d('fujifilm-x-t5-s', 'FUJIFILM', 'X-T5', 960 / 638, const Rect.fromLTWH(0.106000, 0.435000, 0.536610, 0.503817), asset: 'assets/cameras/fujifilm-x-t5-silver.webp', finish: CameraFinish.silver),
    _d('fujifilm-x-t6', 'FUJIFILM', 'X-T6', 960 / 636, const Rect.fromLTWH(0.133, 0.442, 0.495, 0.474), finish: CameraFinish.black, screenInset: 0),
    _d('fujifilm-x-t6-s', 'FUJIFILM', 'X-T6', 960 / 638, const Rect.fromLTWH(0.133, 0.442, 0.495, 0.474), asset: 'assets/cameras/fujifilm-x-t6-silver.webp', finish: CameraFinish.silver, screenInset: 0),
    _d('fujifilm-x-t50', 'FUJIFILM', 'X-T50', 923 / 602, const Rect.fromLTWH(0.130011, 0.373754, 0.574215, 0.573090)),
    _d('nikon-z5', 'NIKON', 'Z5', 567 / 408, const Rect.fromLTWH(0.127000, 0.456000, 0.511000, 0.448000), screenInset: 0),
    _d('nikon-z5ii', 'NIKON', 'Z5II', 678 / 494, const Rect.fromLTWH(0.1327, 0.4251, 0.5383, 0.5020)),
    _d('nikon-z5ii-c', 'NIKON', 'Z5IIC', 686 / 410, const Rect.fromLTWH(108 / 686, 122 / 410, 367 / 686, 256 / 410)),
    _d('nikon-z6', 'NIKON', 'Z6', 566 / 407, const Rect.fromLTWH(0.134276, 0.464373, 0.503498, 0.439803), screenInset: 0),
    _d('nikon-z6ii', 'NIKON', 'Z6II', 536 / 385, const Rect.fromLTWH(0.134328, 0.467532, 0.520149, 0.433766), screenInset: 0),
    _d('nikon-z6iii', 'NIKON', 'Z6III', 678 / 481, const Rect.fromLTWH(0.1190, 0.4595, 0.5285, 0.4449)),
    _d('nikon-z7ii', 'NIKON', 'Z7II', 536 / 385, const Rect.fromLTWH(0.134328, 0.467532, 0.520149, 0.433766), screenInset: 0),
    _d('nikon-z8', 'NIKON', 'Z8', 586 / 459, const Rect.fromLTWH(0.1134, 0.4227, 0.5573, 0.5054)),
    _d('nikon-z9', 'NIKON', 'Z9', 588 / 565, const Rect.fromLTWH(0.149660, 0.377699, 0.463265, 0.326726), screenInset: 0),
    _d('nikon-zr', 'NIKON', 'ZR', 678 / 435, const Rect.fromLTWH(0.1072, 0.1563, 0.6760, 0.7379)),
    _d('nikon-z30', 'NIKON', 'Z30', 678 / 400, const Rect.fromLTWH(0.081121, 0.262500, 0.597345, 0.655000)),
    _d('nikon-z50', 'NIKON', 'Z50', 960 / 686, const Rect.fromLTWH(0.110417, 0.435860, 0.507292, 0.479592), screenInset: 0),
    _d('nikon-z50ii', 'NIKON', 'Z50II', 686 / 493, const Rect.fromLTWH(0.142857, 0.409736, 0.553936, 0.525355)),
    _d('nikon-z70', 'NIKON', 'Z70', 648 / 462, const Rect.fromLTWH(0.151235, 0.463203, 0.487654, 0.456710), screenInset: 0),
    _d('nikon-zf', 'NIKON', 'Zf', 686 / 476, const Rect.fromLTWH(0.131195, 0.451681, 0.498542, 0.478992), finish: CameraFinish.silver),
    _d('nikon-zf-b', 'NIKON', 'Zf', 654 / 444, const Rect.fromLTWH(0.131195, 0.451681, 0.498542, 0.478992), asset: 'assets/cameras/nikon-zf-black.webp', finish: CameraFinish.black),
    _d('nikon-zfc', 'NIKON', 'Zfc', 672 / 452, const Rect.fromLTWH(0.148810, 0.435841, 0.495536, 0.497788)),
    _d('nikon-d3', 'NIKON', 'D3', 927 / 890, const Rect.fromLTWH(0.207120, 0.384270, 0.376483, 0.294382), screenInset: 0),
    _d('nikon-d80', 'NIKON', 'D80', 960 / 727, const Rect.fromLTWH(0.176250, 0.443659, 0.383125, 0.411912), screenInset: 0),
    _d('nikon-d90', 'NIKON', 'D90', 960 / 740, const Rect.fromLTWH(0.166875, 0.449730, 0.451875, 0.423243), screenInset: 0),
    _d('nikon-d610', 'NIKON', 'D610', 950 / 752, const Rect.fromLTWH(0.161053, 0.462766, 0.454737, 0.436170), screenInset: 0),
    _d('nikon-d700', 'NIKON', 'D700', 916 / 747, const Rect.fromLTWH(0.191048, 0.479250, 0.410480, 0.380187), screenInset: 0),
    _d('nikon-d7000', 'NIKON', 'D7000', 960 / 757, const Rect.fromLTWH(0.178, 0.430, 0.458, 0.455), screenInset: 0),
    _d('nikon-d7100', 'NIKON', 'D7100', 960 / 734, const Rect.fromLTWH(0.169375, 0.440518, 0.461875, 0.455477), asset: 'assets/cameras/nikon-d7200.webp', screenInset: 0),
    _d('nikon-d7200', 'NIKON', 'D7200', 960 / 734, const Rect.fromLTWH(0.169375, 0.440518, 0.461875, 0.455477), screenInset: 0),
    _d('nikon-d750', 'NIKON', 'D750', 960 / 764, const Rect.fromLTWH(0.185417, 0.513927, 0.466250, 0.432408), screenInset: 0),
    _d('nikon-d800', 'NIKON', 'D800', 960 / 788, const Rect.fromLTWH(0.177083, 0.478426, 0.443750, 0.408629), screenInset: 0),
    _d('nikon-d810', 'NIKON', 'D810', 945 / 752, const Rect.fromLTWH(0.186720, 0.472074, 0.414921, 0.421543), screenInset: 0),
    _d('nikon-d850', 'NIKON', 'D850', 960 / 789, const Rect.fromLTWH(0.210417, 0.532319, 0.434375, 0.397972), screenInset: 0),
    _d('sony-a7c', 'SONY', 'α7C', 960 / 510, const Rect.fromLTWH(0.123958, 0.292157, 0.494792, 0.631373), screenInset: 0),
    _d('sony-a7c2', 'SONY', 'α7C II', 518 / 290, const Rect.fromLTWH(0.1295, 0.3352, 0.5017, 0.5848), finish: CameraFinish.black, screenInset: 0),
    _d('sony-a7c2-s', 'SONY', 'α7C II', 632 / 353, const Rect.fromLTWH(0.1304, 0.3369, 0.5025, 0.5782), asset: 'assets/cameras/sony-a7c2-silver.webp', finish: CameraFinish.silver, screenInset: 0),
    _d('sony-zv-e10', 'SONY', 'ZV-E10', 960 / 503, const Rect.fromLTWH(0.140208, 0.196819, 0.525417, 0.697813), finish: CameraFinish.black, screenInset: 0),
    _d('sony-zv-e10-w', 'SONY', 'ZV-E10', 500 / 262, const Rect.fromLTWH(0.142000, 0.198473, 0.526000, 0.698473), asset: 'assets/cameras/sony-zv-e10-white.webp', finish: CameraFinish.white, screenInset: 0),
    _d('sony-zv-e10-ii', 'SONY', 'ZV-E10 II', 960 / 529, const Rect.fromLTWH(0.139167, 0.249527, 0.550417, 0.618147), screenInset: 0),
    _d('sony-a1-ii', 'SONY', 'α1 II', 498 / 343, const Rect.fromLTWH(0.134538, 0.419825, 0.479920, 0.466472), screenInset: 0),
    _d('sony-a7', 'SONY', 'α7', 960 / 674, const Rect.fromLTWH(0.159375, 0.446588, 0.450000, 0.476261), asset: 'assets/cameras/sony-a7r.webp', screenInset: 0),
    _d('sony-a7-ii', 'SONY', 'α7 II', 960 / 669, const Rect.fromLTWH(0.131250, 0.437967, 0.438542, 0.470852), screenInset: 0),
    _d('sony-a7-iv', 'SONY', 'α7 IV', 960 / 658, const Rect.fromLTWH(0.161458, 0.454407, 0.447917, 0.437690), screenInset: 0),
    _d('sony-a7-v', 'SONY', 'α7 V', 533 / 369, const Rect.fromLTWH(0.138837, 0.417344, 0.478424, 0.463415), screenInset: 0),
    _d('sony-a7r', 'SONY', 'α7R', 960 / 674, const Rect.fromLTWH(0.159375, 0.446588, 0.450000, 0.476261), screenInset: 0),
    _d('sony-a7r-ii', 'SONY', 'α7R II', 960 / 670, const Rect.fromLTWH(0.134375, 0.438806, 0.433333, 0.464179), screenInset: 0),
    _d('sony-a7r-iii', 'SONY', 'α7R III', 960 / 673, const Rect.fromLTWH(0.162500, 0.435364, 0.443750, 0.478455), screenInset: 0),
    _d('sony-a7r-iv', 'SONY', 'α7R IV', 960 / 668, const Rect.fromLTWH(0.168750, 0.432635, 0.433333, 0.467066), screenInset: 0),
    _d('sony-a7r-v', 'SONY', 'α7R V', 960 / 654, const Rect.fromLTWH(0.134375, 0.422018, 0.473958, 0.466361), screenInset: 0),
    _d('sony-a7r-vi', 'SONY', 'α7R VI', 960 / 654, const Rect.fromLTWH(0.135417, 0.423547, 0.471875, 0.464832), screenInset: 0),
    _d('sony-a6000', 'SONY', 'α6000', 960 / 502, const Rect.fromLTWH(0.094792, 0.360558, 0.511458, 0.555777), screenInset: 0),
    _d('sony-a6400', 'SONY', 'α6400', 960 / 502, const Rect.fromLTWH(0.098958, 0.362550, 0.509375, 0.557769), screenInset: 0),
    _d('sony-a6700', 'SONY', 'α6700', 760 / 415, const Rect.fromLTWH(0.122368, 0.327711, 0.531579, 0.592771), screenInset: 0),
    _d('sony-nex-7', 'SONY', 'NEX-7', 960 / 507, const Rect.fromLTWH(0.127617, 0.366038, 0.510469, 0.550943), screenInset: 0),
    _d('sony-fx30', 'SONY', 'FX30', 960 / 585, const Rect.fromLTWH(0.143750, 0.300855, 0.467708, 0.577778), screenInset: 0),
    _d('sony-rx100m7', 'SONY', 'DSC-RX100M7', 960 / 553, const Rect.fromLTWH(0.130, 0.155, 0.605, 0.755), screenInset: 0),
    _d('lumix-s9', 'LUMIX', 'S9', 624 / 359, const Rect.fromLTWH(0.1827, 0.3593, 0.4979, 0.5432), finish: CameraFinish.black, screenInset: 0),
    _d('lumix-s9-s', 'LUMIX', 'S9', 960 / 553, const Rect.fromLTWH(0.1837, 0.3588, 0.4954, 0.5423), asset: 'assets/cameras/lumix-s9-silver.webp', finish: CameraFinish.silver, screenInset: 0),
    _d('lumix-s9-g', 'LUMIX', 'S9', 960 / 543, const Rect.fromLTWH(0.175, 0.352, 0.495, 0.564), asset: 'assets/cameras/lumix-s9-green.webp', finish: CameraFinish.green, screenInset: 0),
    _d('lumix-s5', 'LUMIX', 'S5', 403 / 281, const Rect.fromLTWH(0.161290, 0.501779, 0.484094, 0.437722), screenInset: 0),
    _d('lumix-s5ii', 'LUMIX', 'S5M2', 642 / 490, const Rect.fromLTWH(0.115265, 0.489796, 0.549844, 0.465306)),
    _d('lumix-s5iix', 'LUMIX', 'S5M2X', 960 / 728, const Rect.fromLTWH(0.163, 0.527, 0.478, 0.408), screenInset: 0),
    _d('lumix-s1r2', 'LUMIX', 'S1RM2', 680 / 509, const Rect.fromLTWH(0.161765, 0.532417, 0.497647, 0.416503), screenInset: 0),
    _d('lumix-s1m2', 'LUMIX', 'S1M2', 680 / 509, const Rect.fromLTWH(0.161765, 0.532417, 0.497647, 0.416503), screenInset: 0),
    _d('lumix-s1h', 'LUMIX', 'S1H', 960 / 696, const Rect.fromLTWH(0.1593, 0.5489, 0.4296, 0.3957), screenInset: 0),
    _d('lumix-g9ii', 'LUMIX', 'G9II', 960 / 723, const Rect.fromLTWH(0.162500, 0.532503, 0.466667, 0.416321), screenInset: 0),
    _d('lumix-gh5', 'LUMIX', 'GH5', 920 / 612, const Rect.fromLTWH(0.180435, 0.468954, 0.458696, 0.464052), screenInset: 0),
    _d('lumix-gh5s', 'LUMIX', 'GH5S', 960 / 639, const Rect.fromLTWH(0.178125, 0.469484, 0.459375, 0.463224), screenInset: 0),
    _d('lumix-gh5ii', 'LUMIX', 'GH5II', 960 / 898, const Rect.fromLTWH(0.198958, 0.341871, 0.434375, 0.311804), screenInset: 0),
    _d('lumix-gh6', 'LUMIX', 'GH6', 960 / 671, const Rect.fromLTWH(0.138542, 0.512668, 0.446875, 0.430700), screenInset: 0),
    _d('lumix-gh7', 'LUMIX', 'GH7', 960 / 675, const Rect.fromLTWH(0.138542, 0.509630, 0.446875, 0.426667), screenInset: 0),
    _d('lumix-gm1', 'LUMIX', 'GM1', 960 / 512, const Rect.fromLTWH(0.145833, 0.183594, 0.583333, 0.736328), finish: CameraFinish.black, screenInset: 0),
    _d('lumix-gm1-s', 'LUMIX', 'GM1', 960 / 508, const Rect.fromLTWH(0.145833, 0.185039, 0.581250, 0.738189), asset: 'assets/cameras/lumix-gm1-silver.webp', finish: CameraFinish.silver, screenInset: 0),
    _d('lumix-gm1-o', 'LUMIX', 'GM1', 960 / 522, const Rect.fromLTWH(0.147917, 0.199234, 0.589583, 0.722222), asset: 'assets/cameras/lumix-gm1-orange.webp', finish: CameraFinish.orange, screenInset: 0),
    _d('canon-eos-1dx-mark-iii', 'CANON', 'EOS-1D X Mark III', 895 / 960, const Rect.fromLTWH(0.069817, 0.379379, 0.448980, 0.286286), screenInset: 0),
    _d('canon-eos-5d-mark-ii', 'CANON', 'EOS 5D Mark II', 500 / 381, const Rect.fromLTWH(0.146, 0.452, 0.400, 0.386), screenInset: 0),
    _d('canon-eos-5d-mark-iii', 'CANON', 'EOS 5D Mark III', 497 / 384, const Rect.fromLTWH(0.148, 0.445, 0.460, 0.410), screenInset: 0),
    _d('canon-eos-5d-mark-iv', 'CANON', 'EOS 5D Mark IV', 960 / 745, const Rect.fromLTWH(0.145833, 0.444295, 0.457292, 0.406711), screenInset: 0),
    _d('canon-eos-6d', 'CANON', 'EOS 6D', 642 / 499, const Rect.fromLTWH(0.161994, 0.454910, 0.431464, 0.382766)),
    _d('canon-eos-7d', 'CANON', 'EOS 7D', 960 / 724, const Rect.fromLTWH(0.155, 0.490, 0.405, 0.415), screenInset: 0),
    _d('canon-eos-60d', 'CANON', 'EOS 60D', 960 / 712, const Rect.fromLTWH(0.115, 0.440, 0.480, 0.455), screenInset: 0),
    _d('canon-eos-90d', 'CANON', 'EOS 90D', 960 / 717, const Rect.fromLTWH(0.145833, 0.465830, 0.469792, 0.432357), screenInset: 0),
    _d('canon-eos-r5', 'CANON', 'EOS R5', 725 / 535, const Rect.fromLTWH(0.095172, 0.409346, 0.543448, 0.543925)),
    _d('canon-eos-r5-mark-ii', 'CANON', 'EOS R5 Mark II', 536 / 407, const Rect.fromLTWH(0.128731, 0.429975, 0.507463, 0.501229)),
    _d('canon-eos-r5c', 'CANON', 'EOS R5 C', 760 / 545, const Rect.fromLTWH(0.115789, 0.458716, 0.473684, 0.440367), screenInset: 0),
    _d('canon-eos-r6', 'CANON', 'EOS R6', 960 / 700, const Rect.fromLTWH(0.105, 0.437, 0.515, 0.525), screenInset: 0),
    _d('canon-eos-r6-mark-ii', 'CANON', 'EOS R6 Mark II', 960 / 706, const Rect.fromLTWH(0.103125, 0.436261, 0.520833, 0.533739), screenInset: 0),
    _d('canon-eos-r6-mark-iii', 'CANON', 'EOS R6 Mark III', 513 / 383, const Rect.fromLTWH(0.099415, 0.441253, 0.510721, 0.501305)),
    _d('canon-eos-r6-v', 'CANON', 'EOS R6 V', 517 / 326, const Rect.fromLTWH(0.127660, 0.303681, 0.473888, 0.585890)),
    _d('canon-eos-r7', 'CANON', 'EOS R7', 960 / 679, const Rect.fromLTWH(0.102083, 0.390280, 0.551042, 0.583211), screenInset: 0),
    _d('canon-eos-r8', 'CANON', 'EOS R8', 569 / 393, const Rect.fromLTWH(0.152232, 0.432926, 0.511125, 0.464936)),
    _d('canon-eos-r8-mark-ii', 'CANON', 'EOS R8 Mark II', 504 / 353, const Rect.fromLTWH(0.156746, 0.427762, 0.521825, 0.498584)),
    _d('canon-eos-r10', 'CANON', 'EOS R10', 960 / 702, const Rect.fromLTWH(0.110417, 0.413105, 0.621875, 0.549858), screenInset: 0),
    _d('canon-eos-r50-v', 'CANON', 'EOS R50 V', 500 / 318, const Rect.fromLTWH(0.115, 0.245, 0.642, 0.650), finish: CameraFinish.black, screenInset: 0),
    _d('canon-eos-r50-v-w', 'CANON', 'EOS R50 V', 680 / 440, const Rect.fromLTWH(0.115, 0.245, 0.642, 0.650), asset: 'assets/cameras/canon-eos-r50-v-white.webp', finish: CameraFinish.white, screenInset: 0),
    _d('canon-eos-r100', 'CANON', 'EOS R100', 960 / 720, const Rect.fromLTWH(0.079167, 0.368056, 0.650000, 0.559722), screenInset: 0),
    _d('canon-eos-rp', 'CANON', 'EOS RP', 960 / 637, const Rect.fromLTWH(0.176042, 0.434851, 0.480208, 0.485086), screenInset: 0),
    _d('canon-eos-m6', 'CANON', 'EOS M6', 960 / 565, const Rect.fromLTWH(0.153125, 0.307965, 0.530208, 0.603540), screenInset: 0),
    _d('canon-powershot-v1', 'CANON', 'PowerShot V1', 542 / 324, const Rect.fromLTWH(0.152362, 0.311728, 0.583985, 0.586420), screenInset: 0),
    _d('canon-sx220', 'CANON', 'PowerShot SX220 HS', 760 / 442, const Rect.fromLTWH(0.064474, 0.260181, 0.682895, 0.631222), screenInset: 0),
    _d('leica-cl', 'LEICA', 'CL', 960 / 552, const Rect.fromLTWH(0.268750, 0.358696, 0.464583, 0.528986), screenInset: 0),
    _d('leica-d-lux-8', 'LEICA', 'D-Lux 8', 500 / 277, const Rect.fromLTWH(0.188000, 0.314079, 0.506000, 0.617329), finish: CameraFinish.black, screenInset: 0),
    _d('leica-d-lux-8-s', 'LEICA', 'D-Lux 8', 484 / 274, const Rect.fromLTWH(0.188017, 0.321168, 0.504132, 0.602190), asset: 'assets/cameras/leica-d-lux-8-silver.webp', finish: CameraFinish.silver, screenInset: 0),
    _d('leica-d-lux-typ-109', 'LEICA', 'D-Lux (Typ 109)', 464 / 246, const Rect.fromLTWH(0.183190, 0.304878, 0.484914, 0.601626), screenInset: 0),
    _d('leica-m-typ-240', 'LEICA', 'M (Typ 240)', 960 / 541, const Rect.fromLTWH(0.262500, 0.316081, 0.478125, 0.600739), finish: CameraFinish.black, screenInset: 0),
    _d('leica-m-typ-240-s', 'LEICA', 'M (Typ 240)', 960 / 542, const Rect.fromLTWH(0.262500, 0.313653, 0.479167, 0.605166), asset: 'assets/cameras/leica-m-typ-240-silver.webp', finish: CameraFinish.silver, screenInset: 0),
    _d('leica-m11', 'LEICA', 'M11', 960 / 538, const Rect.fromLTWH(0.280208, 0.325279, 0.430208, 0.511152), screenInset: 0),
    _d('leica-q3', 'LEICA', 'Q3', 760 / 459, const Rect.fromLTWH(0.112632, 0.374728, 0.530000, 0.541590), screenInset: 0),
    _d('leica-t', 'LEICA', 'T', 960 / 543, const Rect.fromLTWH(0.178000, 0.238000, 0.610000, 0.598000), screenInset: 0),
    _d('leica-tl', 'LEICA', 'TL', 960 / 529, const Rect.fromLTWH(0.180208, 0.243856, 0.617708, 0.633270), screenInset: 0),
    _d('hasselblad-907x', 'HASSELBLAD', '907X', 960 / 923, const Rect.fromLTWH(0.125, 0.240, 0.705, 0.545), screenInset: 0),
    _d('hasselblad-x1d-ii-50c', 'HASSELBLAD', 'X1D II 50C', 960 / 646, const Rect.fromLTWH(0.067, 0.308, 0.526, 0.555), screenInset: 0),
    _d('hasselblad-x2d-100c', 'HASSELBLAD', 'X2D 100C', 960 / 695, const Rect.fromLTWH(0.071, 0.318, 0.536, 0.550), screenInset: 0),
    _d('hasselblad-x2d-ii-100c', 'HASSELBLAD', 'X2D II 100C', 960 / 694, const Rect.fromLTWH(0.072, 0.325, 0.532, 0.535), screenInset: 0),
    _d('olympus-em1-ii', 'OLYMPUS', 'OM-D E-M1 Mark II', 960 / 649, const Rect.fromLTWH(0.148958, 0.454545, 0.464583, 0.459168), screenInset: 0),
    _d('olympus-em1-iii', 'OLYMPUS', 'OM-D E-M1 Mark III', 960 / 648, const Rect.fromLTWH(0.150000, 0.456790, 0.462500, 0.458333), screenInset: 0),
    _d('olympus-em1x', 'OLYMPUS', 'OM-D E-M1X', 748 / 752, const Rect.fromLTWH(0.137701, 0.320479, 0.431818, 0.287234), screenInset: 0),
    _d('olympus-em5-ii', 'OLYMPUS', 'OM-D E-M5 Mark II', 760 / 506, const Rect.fromLTWH(0.148684, 0.409091, 0.490789, 0.492095), finish: CameraFinish.silver, screenInset: 0),
    _d('olympus-em5-ii-b', 'OLYMPUS', 'OM-D E-M5 Mark II', 960 / 638, const Rect.fromLTWH(0.147917, 0.409091, 0.491667, 0.492163), asset: 'assets/cameras/olympus-em5-ii-black.webp', finish: CameraFinish.black, screenInset: 0),
    _d('om-system-om1', 'OM SYSTEM', 'OM-1', 960 / 651, const Rect.fromLTWH(0.152083, 0.428571, 0.471500, 0.460829), screenInset: 0),
    _d('om-system-om3', 'OM SYSTEM', 'OM-3', 760 / 471, const Rect.fromLTWH(0.134211, 0.397028, 0.435526, 0.501338), screenInset: 0),
    _d('om-system-om5', 'OM SYSTEM', 'OM-5', 960 / 628, const Rect.fromLTWH(0.146875, 0.431529, 0.476042, 0.485669), screenInset: 0),
    _d('om-system-tg-7', 'OM SYSTEM', 'Tough TG-7', 500 / 291, const Rect.fromLTWH(0.132000, 0.226804, 0.560000, 0.656357), finish: CameraFinish.black, screenInset: 0),
    _d('om-system-tg-7-r', 'OM SYSTEM', 'Tough TG-7', 500 / 291, const Rect.fromLTWH(0.132000, 0.226804, 0.560000, 0.656357), asset: 'assets/cameras/om-system-tg-7-red.webp', finish: CameraFinish.red, screenInset: 0),
    _d('sigma-fp', 'SIGMA', 'fp', 600 / 337, const Rect.fromLTWH(0.088000, 0.098000, 0.547000, 0.726000), screenInset: 0),
    _d('sigma-fp-ii', 'SIGMA', 'fp II', 600 / 332, const Rect.fromLTWH(0.092000, 0.095000, 0.533000, 0.725000), screenInset: 0),
    _d('dji-osmo-pocket-3', 'DJI', 'Osmo Pocket 3', 119 / 459, const Rect.fromLTWH(0.151261, 0.385621, 0.689076, 0.315904), screenInset: 0),
    _d('dji-osmo-pocket-4', 'DJI', 'Osmo Pocket 4', 172 / 458, const Rect.fromLTWH(0.075581, 0.399563, 0.819767, 0.176856), screenInset: 0),
    _d('dji-osmo-pocket-4-pro', 'DJI', 'Osmo Pocket 4 Pro', 171 / 506, const Rect.fromLTWH(0.076023, 0.458498, 0.824561, 0.158103), screenInset: 0),
    _f('canon-ae1-film', 'CANON', 'AE-1', 960 / 626, screenInset: 0),
    _f('canon-eos-3-film', 'CANON', 'EOS 3', 520 / 410, screenInset: 0),
    _f('contax-g1-film', 'CONTAX', 'G1', 960 / 552, screenInset: 0),
    _f('contax-t2-film', 'CONTAX', 'T2', 960 / 580, screenInset: 0),
    _f('nikon-f3-film', 'NIKON', 'F3 HP', 960 / 640, screenInset: 0),
    _f('leica-m6-film', 'LEICA', 'M6', 960 / 536, screenInset: 0),
    _f('nikon-fm2-film', 'NIKON', 'FM2', 960 / 603, screenInset: 0),
    _f('olympus-om1-film', 'OLYMPUS', 'OM-1', 960 / 614, screenInset: 0),
    _f('olympus-35-rc-film', 'OLYMPUS', '35 RC', 792 / 504, screenInset: 0),
    _f('nikon-fe-film', 'NIKON', 'FE', 960 / 681, screenInset: 0),
    _f('nikon-f80-film', 'NIKON', 'F80', 960 / 698, screenInset: 0),
    _f('pentax-17-film', 'PENTAX', '17', 811 / 476, screenInset: 0),
    _f('rollei-35af-film', 'ROLLEI', '35AF', 960 / 675, screenInset: 0),
    _f('olympus-mju-ii-film', 'OLYMPUS', 'μ[mju:]-II', 960 / 537, screenInset: 0),
    _f('hasselblad-500cm-film', 'HASSELBLAD', '500C/M', 952 / 797, screenInset: 0),
    _f('minolta-x700-film', 'MINOLTA', 'X-700', 960 / 712, screenInset: 0),
    ],
  );

  static final Map<String, ui.Image> images = <String, ui.Image>{};
  static final List<String> _lruOrder = <String>[];
  static final Map<String, Future<ui.Image?>> _inFlight =
      <String, Future<ui.Image?>>{};
  static final Set<String> _requiredIds = <String>{};
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static String? _pinnedId;
  static Future<void> _decodeChain = Future<void>.value();
  static int _cacheGeneration = 0;

  static final Map<String, ui.Image> thumbs = <String, ui.Image>{};
  static final List<String> _thumbLruOrder = <String>[];
  static final Map<String, int> _thumbRefs = <String, int>{};
  static final Map<String, Future<ui.Image?>> _thumbInFlight =
      <String, Future<ui.Image?>>{};
  static Future<void> _thumbDecodeChain = Future<void>.value();

  /// Maximum number of full-resolution camera body GPU textures kept resident
  /// simultaneously. Camera picker cards use serialized 180px thumbnails via
  /// [loadThumb], so only active/recent bodies need full-resolution `ui.Image`
  /// decoding.
  static int maxCachedFullImages = 6;

  /// Maximum number of 180px picker card thumbnails retained in GPU memory.
  /// Mounted cards are reference-counted via [retainThumb]/[releaseThumb] so
  /// visible thumbnails are never evicted mid-frame.
  static int maxCachedThumbs = 96;

  static final Map<String, CameraTemplate> _byId = <String, CameraTemplate>{
    for (final CameraTemplate template in all) template.id: template,
  };
  static List<CameraTemplate> _custom = const <CameraTemplate>[];
  static Map<String, CameraTemplate> _customById = const <String, CameraTemplate>{};

  static List<CameraTemplate> get custom => _custom;

  static List<CameraTemplate> get available => _custom.isEmpty
      ? all
      : List<CameraTemplate>.unmodifiable(<CameraTemplate>[...all, ..._custom]);

  static bool get hasDrones =>
      all.any((CameraTemplate t) => t.isDrone);

  /// Replaces the active custom template registry and evicts any removed or
  /// modified custom files from the GPU texture cache.
  static void setCustomTemplates(List<CameraTemplate> templates) {
    final Map<String, CameraTemplate> prev = _customById;
    final List<CameraTemplate> next = List<CameraTemplate>.unmodifiable(templates);
    final Map<String, CameraTemplate> nextById = <String, CameraTemplate>{
      for (final CameraTemplate t in next) t.id: t,
    };
    final List<ui.Image> evictedImages = <ui.Image>[];
    for (final MapEntry<String, CameraTemplate> entry in prev.entries) {
      final CameraTemplate? replacement = nextById[entry.key];
      if (replacement == null ||
          replacement.customFilePath != entry.value.customFilePath) {
        _inFlight.remove(entry.key);
        _requiredIds.remove(entry.key);
        _lruOrder.remove(entry.key);
        final ui.Image? evicted = images.remove(entry.key);
        if (evicted != null) evictedImages.add(evicted);
        _thumbInFlight.remove(entry.key);
        _thumbLruOrder.remove(entry.key);
        if (replacement == null) {
          _thumbRefs.remove(entry.key);
        }
        final ui.Image? evictedThumb = thumbs.remove(entry.key);
        if (evictedThumb != null) evictedImages.add(evictedThumb);
      }
    }
    _custom = next;
    _customById = nextById;
    revision.value++;
    for (final ui.Image img in evictedImages) {
      deferDisposeImage(img);
    }
  }

  static CameraTemplate find(String id) =>
      _customById[id] ?? _byId[id] ?? all.first;

  /// Returns true when [a] and [b] represent the same physical camera model
  /// (e.g. black vs silver finish variants of Nikon Zf or Fujifilm X-T5).
  static bool isSameModelFamily(CameraTemplate a, CameraTemplate b) =>
      a.brand == b.brand &&
      _normalizeExifModelKey(a.model) == _normalizeExifModelKey(b.model);

  /// Matches imported photo EXIF metadata against built-in camera bodies using
  /// strict normalized brand + exact model keys (avoiding substring collisions
  /// such as `X-T3` vs `X-T30`, `Z5` vs `Z50`, or `GR III` vs `GR IIIx`).
  ///
  /// Prefers digital bodies over film bodies and exact brand matches over
  /// cross-brand bridges (`OLYMPUS` ↔ `OM SYSTEM`). Returns `null` when no
  /// high-confidence match exists.
  static CameraTemplate? matchExif(PhotoExif exif) {
    final String rawModel = exif.model.trim();
    final String displayModel = exif.displayModel.trim();
    if (rawModel.isEmpty && displayModel.isEmpty) return null;

    final String brand = exif.canonicalBrand.trim().toUpperCase();
    final Set<String> candidateKeys = <String>{
      if (displayModel.isNotEmpty) ..._exifModelKeys(displayModel, brand),
      if (rawModel.isNotEmpty) ..._exifModelKeys(rawModel, brand),
    }..removeWhere((String k) => k.isEmpty);
    if (candidateKeys.isEmpty) return null;

    CameraTemplate? searchPass({
      required bool exactBrandOnly,
      required bool digitalOnly,
    }) {
      for (final CameraTemplate t in all) {
        if (digitalOnly && t.isFilm) continue;
        if (!digitalOnly && !t.isFilm) continue;
        if (brand.isNotEmpty) {
          if (exactBrandOnly) {
            if (t.brand != brand) continue;
          } else if (!_brandsCompatible(brand, t.brand)) {
            continue;
          }
        }
        final Set<String> templateKeys = _exifModelKeys(t.model, t.brand);
        for (final String key in candidateKeys) {
          if (templateKeys.contains(key)) return t;
        }
      }
      return null;
    }

    return searchPass(exactBrandOnly: true, digitalOnly: true) ??
        searchPass(exactBrandOnly: false, digitalOnly: true) ??
        searchPass(exactBrandOnly: true, digitalOnly: false) ??
        searchPass(exactBrandOnly: false, digitalOnly: false);
  }

  static bool _brandsCompatible(String exifBrand, String templateBrand) {
    if (exifBrand == templateBrand) return true;
    const Set<String> omPair = <String>{'OLYMPUS', 'OM SYSTEM'};
    if (omPair.contains(exifBrand) && omPair.contains(templateBrand)) {
      return true;
    }
    return false;
  }

  static Set<String> _exifModelKeys(String raw, String brand) {
    final Set<String> out = <String>{};
    void addKey(String s) {
      final String k = _normalizeExifModelKey(s);
      if (k.isNotEmpty) out.add(k);
    }

    String cleaned = raw.trim();
    // Strip duplicated brand prefix (e.g. "NIKON Z 6" -> "Z 6", "Canon EOS R5" -> "EOS R5").
    cleaned = cleaned.replaceFirst(
      RegExp(
        r'^(?:RICOH(?:\s+IMAGING)?|FUJIFILM|NIKON(?:\s+CORPORATION)?|SONY|PANASONIC|LUMIX|CANON|LEICA(?:\s+CAMERA(?:\s+AG)?)?|OLYMPUS(?:\s+IMAGING)?|OM\s+SYSTEM|OM\s+DIGITAL\s+SOLUTIONS|CONTAX|PENTAX|ROLLEI|HASSELBLAD|MINOLTA|SIGMA|DJI)\s+',
        caseSensitive: false,
      ),
      '',
    );
    addKey(cleaned);

    // Strip common manufacturer series prefixes so e.g. `DC-S9` <-> `S9`,
    // `DSC-RX100M7` <-> `RX100 VII`, `OM-D E-M1 Mark II` <-> `E-M1MarkII`,
    // `EOS R5` <-> `R5`, `Tough TG-7` <-> `TG-7` match reliably.
    final String strippedSeries = cleaned.replaceFirst(
      RegExp(
        r'^(?:ILCE-|ILME-|DSC-|DC-|DMC-|EOS[\s\-]+|OM-D\s+|TOUGH\s+|POWERSHOT\s+)',
        caseSensitive: false,
      ),
      '',
    );
    if (strippedSeries != cleaned) {
      addKey(strippedSeries);
    }
    // Sony EXIF ILCE-7M4 / ILCE-7RM5 / ILCE-7CM2 / ILCE-6700 / ILCE-1M2 -> a74 / a7r5 / a7c2 / a6700 / a12
    if (brand == 'SONY' || cleaned.toUpperCase().startsWith('ILCE-')) {
      final RegExpMatch? ilce = RegExp(
        r'^ILCE-(.+)$',
        caseSensitive: false,
      ).firstMatch(cleaned);
      if (ilce != null) {
        addKey('a${ilce.group(1)}');
      }
    }
    return out;
  }

  static String _normalizeExifModelKey(String value) {
    String s = value
        .trim()
        .toLowerCase()
        .replaceAll('α', 'a')
        .replaceAll('ℤ', 'z')
        .replaceAll('μ', 'u');
    // Nikon EXIF underscore revision suffixes (e.g. `Z 5_2` -> `Z 5 2`, `Z 6_3` -> `Z 6 3`).
    s = s.replaceAllMapped(RegExp(r'_(\d+)'), (Match m) => ' ${m.group(1)}');
    // "Mark II / III / IV" & "m2 / m3 / m4 / m5 / m7" -> single revision digits.
    s = s
        .replaceAll(RegExp(r'\bmark\s*iv\b'), ' 4')
        .replaceAll(RegExp(r'\bmark\s*iii\b'), ' 3')
        .replaceAll(RegExp(r'\bmark\s*ii\b'), ' 2')
        .replaceAll(RegExp(r'\bmark\s*i\b'), ' 1')
        .replaceAll(RegExp(r'mark\s*iv(?=$|[^a-z])'), '4')
        .replaceAll(RegExp(r'mark\s*iii(?=$|[^a-z])'), '3')
        .replaceAll(RegExp(r'mark\s*ii(?=$|[^a-z])'), '2')
        .replaceAll(RegExp(r'vii(?=$|[^a-z])'), '7')
        .replaceAll(RegExp(r'iii(?=$|[^a-z]|x(?=$|[^a-z]))'), '3')
        .replaceAll(RegExp(r'ii(?=$|[^a-z]|x(?=$|[^a-z]))'), '2')
        .replaceAll(RegExp(r'(?:^|(?<=[\s\d]))iv(?=$|[^a-z])'), '4')
        .replaceAll(RegExp(r'(?:^|(?<=[\s\d]))vi(?=$|[^a-z])'), '6')
        .replaceAll(RegExp(r'(?:^|(?<=[\s\d]))v(?=$|[^a-z])'), '5')
        .replaceAllMapped(
          RegExp(r'(?<=[a-z0-9])m(\d)(?=$|[^0-9])'),
          (Match m) => m.group(1)!,
        );
    return s.replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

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
      deferDisposeImage(evicted);
    }
  }

  /// Decodes a single full-resolution camera body asset on demand,
  /// deduplicating concurrent requests, serializing GPU texture uploads,
  /// keeping GPU memory bounded via LRU, and notifying [revision] once ready.
  ///
  /// When [onlyIfPinned] is true, a queued decode is skipped if another camera
  /// became active before its turn arrives (avoiding GPU/codec thrashing during
  /// rapid camera switching).
  static Future<ui.Image?> loadOne(String id, {bool onlyIfPinned = false}) {
    final CameraTemplate template = find(id);
    final ui.Image? cached = images[template.id];
    if (cached != null) {
      _touchLru(template.id);
      return Future<ui.Image?>.value(cached);
    }
    if (!onlyIfPinned) {
      _requiredIds.add(template.id);
    }
    final Future<ui.Image?>? active = _inFlight[template.id];
    if (active != null) return active;
    final Future<void> prior = _decodeChain;
    late final Future<ui.Image?> task;
    task = _enqueueDecode(
      prior,
      template,
      onlyIfPinned: onlyIfPinned,
    ).whenComplete(() {
      if (identical(_inFlight[template.id], task)) {
        _inFlight.remove(template.id);
      }
      if (!_inFlight.containsKey(template.id)) {
        _requiredIds.remove(template.id);
      }
    });
    _decodeChain = task.then<void>((_) {}, onError: (_) {});
    _inFlight[template.id] = task;
    return task;
  }

  static bool _isStaleCustomTemplate(CameraTemplate template) =>
      template.isCustom &&
      _customById[template.id]?.customFilePath != template.customFilePath;

  static Future<ui.Image?> _enqueueDecode(
    Future<void> prior,
    CameraTemplate template, {
    required bool onlyIfPinned,
  }) async {
    final int gen = _cacheGeneration;
    try {
      await prior;
      if (gen != _cacheGeneration || _isStaleCustomTemplate(template)) {
        return null;
      }
      final ui.Image? cached = images[template.id];
      if (cached != null) {
        _touchLru(template.id);
        return cached;
      }
      if (onlyIfPinned &&
          _pinnedId != template.id &&
          !_requiredIds.contains(template.id)) {
        return null;
      }
      final Uint8List bytes;
      if (template.customFilePath != null) {
        bytes = await File(template.customFilePath!).readAsBytes();
      } else {
        final ByteData data = await rootBundle.load(template.asset);
        bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      }
      if (gen != _cacheGeneration || _isStaleCustomTemplate(template)) {
        return null;
      }
      if (onlyIfPinned &&
          _pinnedId != template.id &&
          !_requiredIds.contains(template.id)) {
        return null;
      }
      final ui.Codec codec = await ui.instantiateImageCodec(bytes);
      final ui.FrameInfo frame;
      try {
        frame = await codec.getNextFrame();
      } finally {
        codec.dispose();
      }
      if (gen != _cacheGeneration || _isStaleCustomTemplate(template)) {
        frame.image.dispose();
        return null;
      }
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
      revision.value++;
      _evictOverflow(protectId: template.id);
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  /// Increments the active UI reference count for exact template [id] so LRU
  /// eviction never drops its cached thumbnail while a card is mounted.
  static void retainThumb(String id) {
    if (id.isEmpty) return;
    _thumbRefs[id] = (_thumbRefs[id] ?? 0) + 1;
    if (thumbs.containsKey(id)) {
      _touchThumbLru(id);
    }
  }

  /// Decrements the active UI reference count for exact template [id] (never
  /// falling back to `all.first`) and trims unreferenced LRU overflow via
  /// deferred GPU disposal.
  static void releaseThumb(String id) {
    if (id.isEmpty) return;
    final int? current = _thumbRefs[id];
    if (current == null) return;
    final int next = current - 1;
    if (next <= 0) {
      _thumbRefs.remove(id);
      _evictThumbOverflow();
    } else {
      _thumbRefs[id] = next;
    }
  }

  static void _touchThumbLru(String id) {
    _thumbLruOrder.remove(id);
    _thumbLruOrder.add(id);
  }

  static void _evictThumbOverflow({String? protectId}) {
    final int limit = maxCachedThumbs < 1 ? 1 : maxCachedThumbs;
    while (thumbs.length > limit && _thumbLruOrder.isNotEmpty) {
      final int victimIdx = _thumbLruOrder.indexWhere(
        (String id) => id != protectId && (_thumbRefs[id] ?? 0) <= 0,
      );
      if (victimIdx < 0) break;
      final String victimId = _thumbLruOrder.removeAt(victimIdx);
      final ui.Image? evicted = thumbs.remove(victimId);
      deferDisposeImage(evicted);
    }
  }

  /// Decodes a single 180px picker-card thumbnail on a strictly serialized
  /// single-channel queue, preventing concurrent WebP decode and GPU texture
  /// upload bursts when opening or scrolling the 160+ camera catalog on
  /// Windows. Queued decodes whose card scrolled off-screen (`_thumbRefs == 0`)
  /// are skipped immediately with zero native work.
  static Future<ui.Image?> loadThumb(String id) {
    final CameraTemplate? template = _customById[id] ?? _byId[id];
    if (template == null) return Future<ui.Image?>.value(null);
    final ui.Image? cached = thumbs[template.id];
    if (cached != null) {
      _touchThumbLru(template.id);
      return Future<ui.Image?>.value(cached);
    }
    final Future<ui.Image?>? active = _thumbInFlight[template.id];
    if (active != null) return active;
    final Future<void> prior = _thumbDecodeChain;
    late final Future<ui.Image?> task;
    task = _enqueueThumbDecode(prior, template).whenComplete(() {
      if (identical(_thumbInFlight[template.id], task)) {
        _thumbInFlight.remove(template.id);
      }
    });
    _thumbDecodeChain = task.then<void>((_) {}, onError: (_) {});
    _thumbInFlight[template.id] = task;
    return task;
  }

  static Future<ui.Image?> _enqueueThumbDecode(
    Future<void> prior,
    CameraTemplate template,
  ) async {
    final int gen = _cacheGeneration;
    try {
      await prior;
      if (gen != _cacheGeneration || _isStaleCustomTemplate(template)) {
        return null;
      }
      final ui.Image? cached = thumbs[template.id];
      if (cached != null) {
        _touchThumbLru(template.id);
        return cached;
      }
      if ((_thumbRefs[template.id] ?? 0) <= 0) {
        return null;
      }
      final Uint8List bytes;
      if (template.customFilePath != null) {
        bytes = await File(template.customFilePath!).readAsBytes();
      } else {
        final ByteData data = await rootBundle.load(template.asset);
        bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      }
      if (gen != _cacheGeneration ||
          _isStaleCustomTemplate(template) ||
          (_thumbRefs[template.id] ?? 0) <= 0) {
        return null;
      }
      final ui.Codec codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: 180,
      );
      final ui.FrameInfo frame;
      try {
        frame = await codec.getNextFrame();
      } finally {
        codec.dispose();
      }
      if (gen != _cacheGeneration ||
          _isStaleCustomTemplate(template) ||
          (_thumbRefs[template.id] ?? 0) <= 0) {
        frame.image.dispose();
        return null;
      }
      final ui.Image previous = thumbs.putIfAbsent(
        template.id,
        () => frame.image,
      );
      if (!identical(previous, frame.image)) {
        frame.image.dispose();
        _touchThumbLru(template.id);
        return previous;
      }
      _touchThumbLru(template.id);
      _evictThumbOverflow(protectId: template.id);
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  @visibleForTesting
  static void clearCacheForTesting() {
    _cacheGeneration++;
    final List<ui.Image> toDispose = <ui.Image>[
      ...images.values,
      ...thumbs.values,
    ];
    images.clear();
    _lruOrder.clear();
    _inFlight.clear();
    _requiredIds.clear();
    _pinnedId = null;
    thumbs.clear();
    _thumbLruOrder.clear();
    _thumbRefs.clear();
    _thumbInFlight.clear();
    _custom = const <CameraTemplate>[];
    _customById = const <String, CameraTemplate>{};
    _decodeChain = Future<void>.value();
    _thumbDecodeChain = Future<void>.value();
    for (final ui.Image img in toDispose) {
      deferDisposeImage(img);
    }
  }
}
