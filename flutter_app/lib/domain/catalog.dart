import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'canvas_utils.dart';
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
    _d('ricoh-gr3x', 'RICOH', 'GR IIIx', 760 / 453, const Rect.fromLTWH(0.069737, 0.291391, 0.609737, 0.607064), screenInset: 0),
    _d('ricoh-gx100', 'RICOH', 'GX100', 443 / 257, const Rect.fromLTWH(0.054176, 0.369650, 0.455982, 0.575875), screenInset: 0),
    _d('fujifilm-x100vi', 'FUJIFILM', 'X100VI', 632 / 362, const Rect.fromLTWH(0.1076, 0.3011, 0.5301, 0.6215), asset: 'assets/cameras/fujifilm-x100vi-silver.webp'),
    _d('fujifilm-xm5', 'FUJIFILM', 'X-M5', 632 / 367, const Rect.fromLTWH(0.1277, 0.2343, 0.6044, 0.6894), asset: 'assets/cameras/fujifilm-xm5-silver.webp'),
    _d('fujifilm-gfx100-ii', 'FUJIFILM', 'GFX100 II', 825 / 660, const Rect.fromLTWH(0.065455, 0.460606, 0.506667, 0.443939)),
    _d('fujifilm-gfx100rf', 'FUJIFILM', 'GFX100RF', 937 / 581, const Rect.fromLTWH(0.124867, 0.356282, 0.518677, 0.574871)),
    _d('fujifilm-x-e1', 'FUJIFILM', 'X-E1', 498 / 279, const Rect.fromLTWH(0.176707, 0.347670, 0.415663, 0.559140), screenInset: 0),
    _d('fujifilm-x-e5', 'FUJIFILM', 'X-E5', 921 / 505, const Rect.fromLTWH(0.081433, 0.295050, 0.575461, 0.600000)),
    _d('fujifilm-x-h2', 'FUJIFILM', 'X-H2', 939 / 639, const Rect.fromLTWH(0.111821, 0.477308, 0.529286, 0.503912)),
    _d('fujifilm-x-h2s', 'FUJIFILM', 'X-H2S', 923 / 628, const Rect.fromLTWH(0.114843, 0.485669, 0.534128, 0.514331)),
    _d('fujifilm-x-s10', 'FUJIFILM', 'X-S10', 953 / 611, const Rect.fromLTWH(0.115425, 0.499182, 0.561385, 0.458265)),
    _d('fujifilm-x-s20', 'FUJIFILM', 'X-S20', 960 / 623, const Rect.fromLTWH(0.172635, 0.431400, 0.479339, 0.480905)),
    _d('fujifilm-x-t30-iii', 'FUJIFILM', 'X-T30 III', 921 / 593, const Rect.fromLTWH(0.115092, 0.413153, 0.597177, 0.539629)),
    _d('fujifilm-x-t4', 'FUJIFILM', 'X-T4', 960 / 630, const Rect.fromLTWH(0.125000, 0.415000, 0.466000, 0.464000), finish: CameraFinish.black, screenInset: 0),
    _d('fujifilm-x-t4-s', 'FUJIFILM', 'X-T4', 960 / 632, const Rect.fromLTWH(0.125000, 0.415000, 0.466000, 0.464000), asset: 'assets/cameras/fujifilm-x-t4-silver.webp', finish: CameraFinish.silver, screenInset: 0),
    _d('fujifilm-x-t5', 'FUJIFILM', 'X-T5', 960 / 631, const Rect.fromLTWH(0.110331, 0.465649, 0.536610, 0.503817), finish: CameraFinish.black),
    _d('fujifilm-x-t5-s', 'FUJIFILM', 'X-T5', 960 / 638, const Rect.fromLTWH(0.106000, 0.435000, 0.536610, 0.503817), asset: 'assets/cameras/fujifilm-x-t5-silver.webp', finish: CameraFinish.silver),
    _d('fujifilm-x-t6', 'FUJIFILM', 'X-T6', 960 / 636, const Rect.fromLTWH(0.133, 0.442, 0.495, 0.474), finish: CameraFinish.black, screenInset: 0),
    _d('fujifilm-x-t6-s', 'FUJIFILM', 'X-T6', 960 / 638, const Rect.fromLTWH(0.133, 0.442, 0.495, 0.474), asset: 'assets/cameras/fujifilm-x-t6-silver.webp', finish: CameraFinish.silver, screenInset: 0),
    _d('fujifilm-x-t50', 'FUJIFILM', 'X-T50', 923 / 602, const Rect.fromLTWH(0.130011, 0.373754, 0.574215, 0.573090)),
    _d('nikon-z5', 'NIKON', 'Z5', 567 / 408, const Rect.fromLTWH(0.127, 0.456, 0.481, 0.448), screenInset: 0),
    _d('nikon-z5ii', 'NIKON', 'Z5II', 678 / 494, const Rect.fromLTWH(0.1327, 0.4251, 0.5383, 0.5020)),
    _d('nikon-z5ii-c', 'NIKON', 'Z5IIC', 686 / 410, const Rect.fromLTWH(108 / 686, 122 / 410, 367 / 686, 256 / 410)),
    _d('nikon-z6ii', 'NIKON', 'Z6II', 536 / 385, const Rect.fromLTWH(0.134328, 0.467532, 0.520149, 0.433766), screenInset: 0),
    _d('nikon-z6iii', 'NIKON', 'Z6III', 678 / 481, const Rect.fromLTWH(0.1190, 0.4595, 0.5285, 0.4449)),
    _d('nikon-z7ii', 'NIKON', 'Z7II', 536 / 385, const Rect.fromLTWH(0.134328, 0.467532, 0.520149, 0.433766), screenInset: 0),
    _d('nikon-z8', 'NIKON', 'Z8', 586 / 459, const Rect.fromLTWH(0.1134, 0.4227, 0.5573, 0.5054)),
    _d('nikon-z9', 'NIKON', 'Z9', 588 / 565, const Rect.fromLTWH(0.149660, 0.357699, 0.463265, 0.346726), screenInset: 0),
    _d('nikon-zr', 'NIKON', 'ZR', 678 / 435, const Rect.fromLTWH(0.1072, 0.1563, 0.6760, 0.7379)),
    _d('nikon-z30', 'NIKON', 'Z30', 678 / 400, const Rect.fromLTWH(0.081121, 0.262500, 0.597345, 0.655000)),
    _d('nikon-z50', 'NIKON', 'Z50', 960 / 686, const Rect.fromLTWH(0.110417, 0.435860, 0.507292, 0.479592), screenInset: 0),
    _d('nikon-z50ii', 'NIKON', 'Z50II', 686 / 493, const Rect.fromLTWH(0.142857, 0.409736, 0.553936, 0.525355)),
    _d('nikon-z70', 'NIKON', 'Z70', 648 / 462, const Rect.fromLTWH(0.151235, 0.463203, 0.487654, 0.456710), screenInset: 0),
    _d('nikon-zf', 'NIKON', 'Zf', 686 / 476, const Rect.fromLTWH(0.131195, 0.451681, 0.498542, 0.478992)),
    _d('nikon-zfc', 'NIKON', 'Zfc', 672 / 452, const Rect.fromLTWH(0.148810, 0.435841, 0.495536, 0.497788)),
    _d('nikon-d610', 'NIKON', 'D610', 950 / 752, const Rect.fromLTWH(0.161053, 0.462766, 0.454737, 0.436170), screenInset: 0),
    _d('nikon-d7000', 'NIKON', 'D7000', 960 / 757, const Rect.fromLTWH(0.178, 0.430, 0.458, 0.455), screenInset: 0),
    _d('nikon-d7200', 'NIKON', 'D7200', 960 / 734, const Rect.fromLTWH(0.169375, 0.440518, 0.461875, 0.455477), screenInset: 0),
    _d('nikon-d750', 'NIKON', 'D750', 960 / 764, const Rect.fromLTWH(0.185417, 0.513927, 0.466250, 0.432408), screenInset: 0),
    _d('nikon-d810', 'NIKON', 'D810', 945 / 752, const Rect.fromLTWH(0.176720, 0.472074, 0.434921, 0.421543), screenInset: 0),
    _d('sony-a7c', 'SONY', 'α7C', 960 / 510, const Rect.fromLTWH(0.123958, 0.292157, 0.494792, 0.631373), screenInset: 0),
    _d('sony-a7c2', 'SONY', 'α7C II', 518 / 290, const Rect.fromLTWH(0.1295, 0.3352, 0.5017, 0.5848), finish: CameraFinish.black, screenInset: 0),
    _d('sony-a7c2-s', 'SONY', 'α7C II', 632 / 353, const Rect.fromLTWH(0.1304, 0.3369, 0.5025, 0.5782), asset: 'assets/cameras/sony-a7c2-silver.webp', finish: CameraFinish.silver, screenInset: 0),
    _d('sony-zv-e10', 'SONY', 'ZV-E10', 960 / 503, const Rect.fromLTWH(0.180208, 0.196819, 0.485417, 0.697813), screenInset: 0),
    _d('sony-zv-e10-ii', 'SONY', 'ZV-E10 II', 960 / 529, const Rect.fromLTWH(0.179167, 0.249527, 0.510417, 0.618147), screenInset: 0),
    _d('sony-a7', 'SONY', 'α7', 960 / 674, const Rect.fromLTWH(0.159375, 0.446588, 0.450000, 0.476261), asset: 'assets/cameras/sony-a7r.webp', screenInset: 0),
    _d('sony-a7-iv', 'SONY', 'α7 IV', 960 / 658, const Rect.fromLTWH(0.161458, 0.454407, 0.447917, 0.437690), screenInset: 0),
    _d('sony-a7-v', 'SONY', 'α7 V', 533 / 369, const Rect.fromLTWH(0.138837, 0.417344, 0.478424, 0.463415), screenInset: 0),
    _d('sony-a7r', 'SONY', 'α7R', 960 / 674, const Rect.fromLTWH(0.159375, 0.446588, 0.450000, 0.476261), screenInset: 0),
    _d('sony-a7r-ii', 'SONY', 'α7R II', 960 / 670, const Rect.fromLTWH(0.134375, 0.438806, 0.433333, 0.464179), screenInset: 0),
    _d('sony-a7r-v', 'SONY', 'α7R V', 760 / 524, const Rect.fromLTWH(0.132895, 0.421756, 0.478947, 0.463740), screenInset: 0),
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
    _d('canon-powershot-v1', 'CANON', 'PowerShot V1', 542 / 324, const Rect.fromLTWH(0.152362, 0.311728, 0.583985, 0.586420), screenInset: 0),
    _d('canon-sx220', 'CANON', 'PowerShot SX220 HS', 760 / 442, const Rect.fromLTWH(0.064474, 0.260181, 0.682895, 0.631222), screenInset: 0),
    _d('leica-cl', 'LEICA', 'CL', 960 / 552, const Rect.fromLTWH(0.268750, 0.358696, 0.464583, 0.528986), screenInset: 0),
    _d('leica-m-typ-240', 'LEICA', 'M (Typ 240)', 960 / 541, const Rect.fromLTWH(0.262500, 0.316081, 0.478125, 0.600739), finish: CameraFinish.black, screenInset: 0),
    _d('leica-m-typ-240-s', 'LEICA', 'M (Typ 240)', 960 / 542, const Rect.fromLTWH(0.262500, 0.313653, 0.479167, 0.605166), asset: 'assets/cameras/leica-m-typ-240-silver.webp', finish: CameraFinish.silver, screenInset: 0),
    _d('leica-m11', 'LEICA', 'M11', 960 / 538, const Rect.fromLTWH(0.280208, 0.325279, 0.430208, 0.511152), screenInset: 0),
    _d('leica-q3', 'LEICA', 'Q3', 760 / 459, const Rect.fromLTWH(0.112632, 0.374728, 0.530000, 0.541590), screenInset: 0),
    _d('hasselblad-907x', 'HASSELBLAD', '907X', 960 / 923, const Rect.fromLTWH(0.125, 0.240, 0.705, 0.545), screenInset: 0),
    _d('hasselblad-x1d-ii-50c', 'HASSELBLAD', 'X1D II 50C', 960 / 646, const Rect.fromLTWH(0.067, 0.308, 0.526, 0.555), screenInset: 0),
    _d('hasselblad-x2d-100c', 'HASSELBLAD', 'X2D 100C', 960 / 695, const Rect.fromLTWH(0.071, 0.318, 0.536, 0.550), screenInset: 0),
    _d('hasselblad-x2d-ii-100c', 'HASSELBLAD', 'X2D II 100C', 960 / 694, const Rect.fromLTWH(0.072, 0.325, 0.532, 0.535), screenInset: 0),
    _d('olympus-em5-ii', 'OLYMPUS', 'OM-D E-M5 Mark II', 760 / 506, const Rect.fromLTWH(0.148684, 0.409091, 0.490789, 0.492095), finish: CameraFinish.silver, screenInset: 0),
    _d('olympus-em5-ii-b', 'OLYMPUS', 'OM-D E-M5 Mark II', 960 / 638, const Rect.fromLTWH(0.147917, 0.409091, 0.491667, 0.492163), asset: 'assets/cameras/olympus-em5-ii-black.webp', finish: CameraFinish.black, screenInset: 0),
    _d('om-system-om3', 'OM SYSTEM', 'OM-3', 760 / 471, const Rect.fromLTWH(0.134211, 0.397028, 0.435526, 0.501338), screenInset: 0),
    _d('om-system-om5', 'OM SYSTEM', 'OM-5', 960 / 628, const Rect.fromLTWH(0.146875, 0.431529, 0.476042, 0.485669), screenInset: 0),
    _f('canon-ae1-film', 'CANON', 'AE-1', 960 / 626, screenInset: 0),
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

  /// Maximum number of full-resolution camera body GPU textures kept resident
  /// simultaneously. Camera picker cards use lightweight thumbnails via
  /// `Image.asset(..., cacheWidth: 180)`, so only active/recent bodies need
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
    final Future<ui.Image?> task = _enqueueDecode(
      prior,
      template,
      onlyIfPinned: onlyIfPinned,
    );
    _decodeChain = task.then<void>((_) {}, onError: (_) {});
    _inFlight[template.id] = task;
    return task;
  }

  static Future<ui.Image?> _enqueueDecode(
    Future<void> prior,
    CameraTemplate template, {
    required bool onlyIfPinned,
  }) async {
    try {
      await prior;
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
      final ByteData data = await rootBundle.load(template.asset);
      if (onlyIfPinned &&
          _pinnedId != template.id &&
          !_requiredIds.contains(template.id)) {
        return null;
      }
      final ui.Codec codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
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
      _requiredIds.remove(template.id);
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
    _requiredIds.clear();
    _pinnedId = null;
    _decodeChain = Future<void>.value();
  }
}
