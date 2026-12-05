import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'models.dart';

class CameraCatalog {
  static const List<CameraTemplate> all = <CameraTemplate>[
    // RICOH
    CameraTemplate(
      id: 'ricoh-gr4',
      asset: 'assets/cameras/ricoh-gr4.webp',
      brand: 'RICOH',
      model: 'GR IV',
      displayName: 'Ricoh GR IV',
      aspect: 855 / 502,
      screen: Rect.fromLTWH(0.051990, 0.186895, 0.642220, 0.715795),
    ),
    CameraTemplate(
      id: 'ricoh-gr3x',
      asset: 'assets/cameras/ricoh-gr3x.webp',
      brand: 'RICOH',
      model: 'GR IIIx',
      displayName: 'Ricoh GR IIIx',
      aspect: 760 / 453,
      screen: Rect.fromLTWH(0.069737, 0.291391, 0.569737, 0.607064),
      screenInset: 0,
    ),

    // FUJIFILM
    CameraTemplate(
      id: 'fujifilm-x100vi',
      asset: 'assets/cameras/fujifilm-x100vi-silver.webp',
      brand: 'FUJIFILM',
      model: 'X100VI',
      displayName: 'Fujifilm X100VI',
      aspect: 632 / 362,
      screen: Rect.fromLTWH(0.1076, 0.3011, 0.5301, 0.6215),
    ),
    CameraTemplate(
      id: 'fujifilm-xm5',
      asset: 'assets/cameras/fujifilm-xm5-silver.webp',
      brand: 'FUJIFILM',
      model: 'X-M5',
      displayName: 'Fujifilm X-M5',
      aspect: 632 / 367,
      screen: Rect.fromLTWH(0.1277, 0.2343, 0.6044, 0.6894),
    ),
    CameraTemplate(
      id: 'fujifilm-gfx100-ii',
      asset: 'assets/cameras/fujifilm-gfx100-ii.webp',
      brand: 'FUJIFILM',
      model: 'GFX100 II',
      displayName: 'Fujifilm GFX100 II',
      aspect: 825 / 660,
      screen: Rect.fromLTWH(0.065455, 0.460606, 0.506667, 0.443939),
    ),
    CameraTemplate(
      id: 'fujifilm-gfx100rf',
      asset: 'assets/cameras/fujifilm-gfx100rf.webp',
      brand: 'FUJIFILM',
      model: 'GFX100RF',
      displayName: 'Fujifilm GFX100RF',
      aspect: 937 / 581,
      screen: Rect.fromLTWH(0.124867, 0.356282, 0.518677, 0.574871),
    ),
    CameraTemplate(
      id: 'fujifilm-x-e5',
      asset: 'assets/cameras/fujifilm-x-e5.webp',
      brand: 'FUJIFILM',
      model: 'X-E5',
      displayName: 'Fujifilm X-E5',
      aspect: 921 / 505,
      screen: Rect.fromLTWH(0.081433, 0.295050, 0.575461, 0.600000),
    ),
    CameraTemplate(
      id: 'fujifilm-x-h2',
      asset: 'assets/cameras/fujifilm-x-h2.webp',
      brand: 'FUJIFILM',
      model: 'X-H2',
      displayName: 'Fujifilm X-H2',
      aspect: 939 / 639,
      screen: Rect.fromLTWH(0.111821, 0.477308, 0.529286, 0.503912),
    ),
    CameraTemplate(
      id: 'fujifilm-x-h2s',
      asset: 'assets/cameras/fujifilm-x-h2s.webp',
      brand: 'FUJIFILM',
      model: 'X-H2S',
      displayName: 'Fujifilm X-H2S',
      aspect: 923 / 628,
      screen: Rect.fromLTWH(0.114843, 0.485669, 0.534128, 0.514331),
    ),
    CameraTemplate(
      id: 'fujifilm-x-s10',
      asset: 'assets/cameras/fujifilm-x-s10.webp',
      brand: 'FUJIFILM',
      model: 'X-S10',
      displayName: 'Fujifilm X-S10',
      aspect: 953 / 611,
      screen: Rect.fromLTWH(0.115425, 0.499182, 0.561385, 0.458265),
    ),
    CameraTemplate(
      id: 'fujifilm-x-s20',
      asset: 'assets/cameras/fujifilm-x-s20.webp',
      brand: 'FUJIFILM',
      model: 'X-S20',
      displayName: 'Fujifilm X-S20',
      aspect: 1089 / 707,
      screen: Rect.fromLTWH(0.172635, 0.431400, 0.479339, 0.480905),
    ),
    CameraTemplate(
      id: 'fujifilm-x-t30-iii',
      asset: 'assets/cameras/fujifilm-x-t30-iii.webp',
      brand: 'FUJIFILM',
      model: 'X-T30 III',
      displayName: 'Fujifilm X-T30 III',
      aspect: 921 / 593,
      screen: Rect.fromLTWH(0.115092, 0.413153, 0.597177, 0.539629),
    ),
    CameraTemplate(
      id: 'fujifilm-x-t5',
      asset: 'assets/cameras/fujifilm-x-t5.webp',
      brand: 'FUJIFILM',
      model: 'X-T5',
      displayName: 'Fujifilm X-T5',
      aspect: 997 / 655,
      screen: Rect.fromLTWH(0.110331, 0.465649, 0.536610, 0.503817),
    ),
    CameraTemplate(
      id: 'fujifilm-x-t50',
      asset: 'assets/cameras/fujifilm-x-t50.webp',
      brand: 'FUJIFILM',
      model: 'X-T50',
      displayName: 'Fujifilm X-T50',
      aspect: 923 / 602,
      screen: Rect.fromLTWH(0.130011, 0.373754, 0.574215, 0.573090),
    ),

    // NIKON
    CameraTemplate(
      id: 'nikon-z5ii',
      asset: 'assets/cameras/nikon-z5ii.webp',
      brand: 'NIKON',
      model: 'Z5II',
      displayName: 'Nikon Z5II',
      aspect: 678 / 494,
      screen: Rect.fromLTWH(0.1327, 0.4251, 0.5383, 0.5020),
    ),
    CameraTemplate(
      id: 'nikon-z5ii-c',
      asset: 'assets/cameras/nikon-z5ii-c.webp',
      brand: 'NIKON',
      model: 'Z5II C',
      displayName: 'Nikon Z5II C',
      aspect: 686 / 410,
      screen: Rect.fromLTWH(108 / 686, 122 / 410, 367 / 686, 256 / 410),
    ),
    CameraTemplate(
      id: 'nikon-z6iii',
      asset: 'assets/cameras/nikon-z6iii.webp',
      brand: 'NIKON',
      model: 'Z6III',
      displayName: 'Nikon Z6III',
      aspect: 678 / 481,
      screen: Rect.fromLTWH(0.1490, 0.4595, 0.4985, 0.4449),
    ),
    CameraTemplate(
      id: 'nikon-z8',
      asset: 'assets/cameras/nikon-z8.webp',
      brand: 'NIKON',
      model: 'Z8',
      displayName: 'Nikon Z8',
      aspect: 586 / 459,
      screen: Rect.fromLTWH(0.1134, 0.4227, 0.5573, 0.5054),
    ),
    CameraTemplate(
      id: 'nikon-z9',
      asset: 'assets/cameras/nikon-z9.webp',
      brand: 'NIKON',
      model: 'Z9',
      displayName: 'Nikon Z9',
      aspect: 588 / 565,
      // The "Nikon" wordmark sits on the lower bezel, so the rect stops at the
      // 3:2 panel and the photo fills it edge to edge.
      screen: Rect.fromLTWH(0.149660, 0.417699, 0.413265, 0.286726),
      screenInset: 0,
    ),
    CameraTemplate(
      id: 'nikon-zr',
      asset: 'assets/cameras/nikon-zr.webp',
      brand: 'NIKON',
      model: 'ZR',
      displayName: 'Nikon ZR',
      aspect: 678 / 435,
      screen: Rect.fromLTWH(0.1372, 0.1563, 0.6460, 0.7379),
    ),
    CameraTemplate(
      id: 'nikon-z30',
      asset: 'assets/cameras/nikon-z30.webp',
      brand: 'NIKON',
      model: 'Z30',
      displayName: 'Nikon Z30',
      aspect: 678 / 400,
      screen: Rect.fromLTWH(0.081121, 0.262500, 0.597345, 0.655000),
    ),
    CameraTemplate(
      id: 'nikon-z50ii',
      asset: 'assets/cameras/nikon-z50ii.webp',
      brand: 'NIKON',
      model: 'Z50II',
      displayName: 'Nikon Z50II',
      aspect: 686 / 493,
      screen: Rect.fromLTWH(0.142857, 0.409736, 0.553936, 0.525355),
    ),
    CameraTemplate(
      id: 'nikon-zf',
      asset: 'assets/cameras/nikon-zf.webp',
      brand: 'NIKON',
      model: 'Zf',
      displayName: 'Nikon Zf',
      aspect: 686 / 476,
      screen: Rect.fromLTWH(0.131195, 0.451681, 0.498542, 0.478992),
    ),
    CameraTemplate(
      id: 'nikon-zfc',
      asset: 'assets/cameras/nikon-zfc.webp',
      brand: 'NIKON',
      model: 'Zfc',
      displayName: 'Nikon Zfc',
      aspect: 672 / 452,
      screen: Rect.fromLTWH(0.148810, 0.435841, 0.495536, 0.497788),
    ),

    // SONY
    CameraTemplate(
      id: 'sony-a7c2',
      asset: 'assets/cameras/sony-a7c2.webp',
      brand: 'SONY',
      model: 'α7C II',
      displayName: 'Sony α7C II',
      aspect: 518 / 290,
      screen: Rect.fromLTWH(0.1795, 0.3552, 0.4517, 0.5448),
      screenInset: 0,
      finish: CameraFinish.black,
    ),
    CameraTemplate(
      id: 'sony-a7c2-s',
      asset: 'assets/cameras/sony-a7c2-silver.webp',
      brand: 'SONY',
      model: 'α7C II',
      displayName: 'Sony α7C II',
      aspect: 632 / 353,
      screen: Rect.fromLTWH(0.1804, 0.3569, 0.4525, 0.5382),
      screenInset: 0,
      finish: CameraFinish.silver,
    ),
    CameraTemplate(
      id: 'sony-zv-e10',
      asset: 'assets/cameras/sony-zv-e10.webp',
      brand: 'SONY',
      model: 'ZV-E10',
      displayName: 'Sony ZV-E10',
      aspect: 639 / 350,
      screen: Rect.fromLTWH(0.133020, 0.148571, 0.560250, 0.702857),
    ),
    CameraTemplate(
      id: 'sony-a7-iv',
      asset: 'assets/cameras/sony-a7-iv.webp',
      brand: 'SONY',
      model: 'α7 IV',
      displayName: 'Sony α7 IV',
      aspect: 642 / 450,
      screen: Rect.fromLTWH(0.115265, 0.413333, 0.518692, 0.484444),
    ),
    CameraTemplate(
      id: 'sony-a7-v',
      asset: 'assets/cameras/sony-a7-v.webp',
      brand: 'SONY',
      model: 'α7 V',
      displayName: 'Sony α7 V',
      aspect: 533 / 369,
      screen: Rect.fromLTWH(0.138837, 0.417344, 0.478424, 0.463415),
      screenInset: 0,
    ),
    CameraTemplate(
      id: 'sony-a7r-v',
      asset: 'assets/cameras/sony-a7r-v.webp',
      brand: 'SONY',
      model: 'α7R V',
      displayName: 'Sony α7R V',
      aspect: 760 / 524,
      screen: Rect.fromLTWH(0.132895, 0.421756, 0.478947, 0.463740),
      screenInset: 0,
    ),
    CameraTemplate(
      id: 'sony-a6700',
      asset: 'assets/cameras/sony-a6700.webp',
      brand: 'SONY',
      model: 'α6700',
      displayName: 'Sony α6700',
      aspect: 760 / 415,
      screen: Rect.fromLTWH(0.172368, 0.327711, 0.481579, 0.592771),
      screenInset: 0,
    ),

    // LUMIX
    CameraTemplate(
      id: 'lumix-s9',
      asset: 'assets/cameras/lumix-s9.webp',
      brand: 'LUMIX',
      model: 'S9',
      displayName: 'Lumix S9',
      aspect: 624 / 359,
      screen: Rect.fromLTWH(0.1827, 0.3593, 0.4679, 0.5432),
      screenInset: 0,
      finish: CameraFinish.black,
    ),
    CameraTemplate(
      id: 'lumix-s9-s',
      asset: 'assets/cameras/lumix-s9-silver.webp',
      brand: 'LUMIX',
      model: 'S9',
      displayName: 'Lumix S9',
      aspect: 1704 / 981,
      screen: Rect.fromLTWH(0.1837, 0.3588, 0.4654, 0.5423),
      screenInset: 0,
      finish: CameraFinish.silver,
    ),
    CameraTemplate(
      id: 'lumix-s5',
      asset: 'assets/cameras/lumix-s5.webp',
      brand: 'LUMIX',
      model: 'S5',
      displayName: 'Lumix S5',
      aspect: 403 / 281,
      screen: Rect.fromLTWH(0.161290, 0.501779, 0.454094, 0.437722),
      screenInset: 0,
    ),
    CameraTemplate(
      id: 'lumix-s5ii',
      asset: 'assets/cameras/lumix-s5ii.webp',
      brand: 'LUMIX',
      model: 'S5II',
      displayName: 'Lumix S5II',
      aspect: 642 / 490,
      screen: Rect.fromLTWH(0.115265, 0.489796, 0.549844, 0.465306),
    ),
    CameraTemplate(
      id: 'lumix-s1r2',
      asset: 'assets/cameras/lumix-s1r2.webp',
      brand: 'LUMIX',
      model: 'S1R2',
      displayName: 'Lumix S1R2',
      aspect: 680 / 509,
      screen: Rect.fromLTWH(0.161765, 0.532417, 0.467647, 0.416503),
      screenInset: 0,
    ),
    CameraTemplate(
      id: 'lumix-s1m2',
      asset: 'assets/cameras/lumix-s1m2.webp',
      brand: 'LUMIX',
      model: 'S1M2',
      displayName: 'Lumix S1M2',
      aspect: 680 / 509,
      screen: Rect.fromLTWH(0.161765, 0.532417, 0.467647, 0.416503),
      screenInset: 0,
    ),

    // CANON
    CameraTemplate(
      id: 'canon-eos-6d',
      asset: 'assets/cameras/canon-eos-6d.webp',
      brand: 'CANON',
      model: 'EOS 6D',
      displayName: 'Canon EOS 6D',
      aspect: 642 / 499,
      screen: Rect.fromLTWH(0.161994, 0.454910, 0.431464, 0.382766),
    ),
    CameraTemplate(
      id: 'canon-eos-r5',
      asset: 'assets/cameras/canon-eos-r5.webp',
      brand: 'CANON',
      model: 'EOS R5',
      displayName: 'Canon EOS R5',
      aspect: 725 / 535,
      screen: Rect.fromLTWH(0.095172, 0.409346, 0.543448, 0.543925),
    ),
    CameraTemplate(
      id: 'canon-eos-r5-mark-ii',
      asset: 'assets/cameras/canon-eos-r5-mark-ii.webp',
      brand: 'CANON',
      model: 'EOS R5 Mark II',
      displayName: 'Canon EOS R5 Mark II',
      aspect: 536 / 407,
      screen: Rect.fromLTWH(0.128731, 0.429975, 0.507463, 0.501229),
    ),
    CameraTemplate(
      id: 'canon-eos-r5c',
      asset: 'assets/cameras/canon-eos-r5c.webp',
      brand: 'CANON',
      model: 'EOS R5 C',
      displayName: 'Canon EOS R5 C',
      aspect: 760 / 545,
      screen: Rect.fromLTWH(0.115789, 0.458716, 0.473684, 0.440367),
      screenInset: 0,
    ),
    CameraTemplate(
      id: 'canon-eos-r6-mark-ii',
      asset: 'assets/cameras/canon-eos-r6-mark-ii.webp',
      brand: 'CANON',
      model: 'EOS R6 Mark II',
      displayName: 'Canon EOS R6 Mark II',
      aspect: 760 / 559,
      screen: Rect.fromLTWH(0.138158, 0.474061, 0.453947, 0.411449),
      screenInset: 0,
    ),
    CameraTemplate(
      id: 'canon-eos-r6-mark-iii',
      asset: 'assets/cameras/canon-eos-r6-mark-iii.webp',
      brand: 'CANON',
      model: 'EOS R6 Mark III',
      displayName: 'Canon EOS R6 Mark III',
      aspect: 513 / 383,
      screen: Rect.fromLTWH(0.099415, 0.441253, 0.510721, 0.501305),
    ),
    CameraTemplate(
      id: 'canon-eos-r6-v',
      asset: 'assets/cameras/canon-eos-r6-v.webp',
      brand: 'CANON',
      model: 'EOS R6 V',
      displayName: 'Canon EOS R6 V',
      aspect: 517 / 326,
      screen: Rect.fromLTWH(0.127660, 0.303681, 0.473888, 0.585890),
    ),
    CameraTemplate(
      id: 'canon-eos-r8',
      asset: 'assets/cameras/canon-eos-r8.webp',
      brand: 'CANON',
      model: 'EOS R8',
      displayName: 'Canon EOS R8',
      aspect: 569 / 393,
      screen: Rect.fromLTWH(0.172232, 0.452926, 0.441125, 0.424936),
    ),
    CameraTemplate(
      id: 'canon-eos-r8-mark-ii',
      asset: 'assets/cameras/canon-eos-r8-mark-ii.webp',
      brand: 'CANON',
      model: 'EOS R8 Mark II',
      displayName: 'Canon EOS R8 Mark II',
      aspect: 504 / 353,
      screen: Rect.fromLTWH(0.156746, 0.427762, 0.521825, 0.498584),
    ),
    CameraTemplate(
      id: 'canon-powershot-v1',
      asset: 'assets/cameras/canon-powershot-v1.webp',
      brand: 'CANON',
      model: 'PowerShot V1',
      displayName: 'Canon PowerShot V1',
      aspect: 542 / 324,
      screen: Rect.fromLTWH(0.162362, 0.311728, 0.523985, 0.586420),
      screenInset: 0,
    ),
    CameraTemplate(
      id: 'canon-sx220',
      asset: 'assets/cameras/canon-sx220.webp',
      brand: 'CANON',
      model: 'PowerShot SX220 HS',
      displayName: 'Canon PowerShot SX220 HS',
      aspect: 760 / 442,
      screen: Rect.fromLTWH(0.064474, 0.260181, 0.682895, 0.631222),
      screenInset: 0,
    ),

    // LEICA
    CameraTemplate(
      id: 'leica-q3',
      asset: 'assets/cameras/leica-q3.webp',
      brand: 'LEICA',
      model: 'Q3',
      displayName: 'Leica Q3',
      aspect: 760 / 459,
      screen: Rect.fromLTWH(0.152632, 0.374728, 0.450000, 0.531590),
      screenInset: 0,
    ),

    // OLYMPUS
    CameraTemplate(
      id: 'olympus-em5-ii',
      asset: 'assets/cameras/olympus-em5-ii.webp',
      brand: 'OLYMPUS',
      model: 'OM-D E-M5 Mark II',
      displayName: 'Olympus OM-D E-M5 Mark II',
      aspect: 760 / 506,
      screen: Rect.fromLTWH(0.148684, 0.409091, 0.490789, 0.492095),
      screenInset: 0,
    ),

    // OM SYSTEM
    CameraTemplate(
      id: 'om-system-om3',
      asset: 'assets/cameras/om-system-om3.webp',
      brand: 'OM SYSTEM',
      model: 'OM-3',
      displayName: 'OM System OM-3',
      aspect: 760 / 471,
      screen: Rect.fromLTWH(0.134211, 0.397028, 0.435526, 0.471338),
      screenInset: 0,
    ),
    // Classic 35mm film cameras (front-view pure body, no LCD screen cutout)
    CameraTemplate(
      id: 'canon-ae1-film',
      asset: 'assets/cameras/canon-ae1-film.webp',
      brand: 'CANON',
      model: 'AE-1',
      displayName: 'Canon AE-1',
      aspect: 1051 / 685,
      screen: Rect.zero,
      screenInset: 0,
      category: CameraCategory.film,
    ),
    CameraTemplate(
      id: 'contax-g1-film',
      asset: 'assets/cameras/contax-g1-film.webp',
      brand: 'CONTAX',
      model: 'G1',
      displayName: 'Contax G1',
      aspect: 1060 / 610,
      screen: Rect.zero,
      screenInset: 0,
      category: CameraCategory.film,
    ),
    CameraTemplate(
      id: 'contax-t2-film',
      asset: 'assets/cameras/contax-t2-film.webp',
      brand: 'CONTAX',
      model: 'T2',
      displayName: 'Contax T2',
      aspect: 1100 / 665,
      screen: Rect.zero,
      screenInset: 0,
      category: CameraCategory.film,
    ),
    CameraTemplate(
      id: 'nikon-f3-film',
      asset: 'assets/cameras/nikon-f3-film.webp',
      brand: 'NIKON',
      model: 'F3 HP',
      displayName: 'Nikon F3 HP',
      aspect: 1017 / 678,
      screen: Rect.zero,
      screenInset: 0,
      category: CameraCategory.film,
    ),
    CameraTemplate(
      id: 'leica-m6-film',
      asset: 'assets/cameras/leica-m6-film.webp',
      brand: 'LEICA',
      model: 'M6',
      displayName: 'Leica M6',
      aspect: 1023 / 571,
      screen: Rect.zero,
      screenInset: 0,
      category: CameraCategory.film,
    ),
    CameraTemplate(
      id: 'nikon-fm2-film',
      asset: 'assets/cameras/nikon-fm2-film.webp',
      brand: 'NIKON',
      model: 'FM2',
      displayName: 'Nikon FM2',
      aspect: 1100 / 691,
      screen: Rect.zero,
      screenInset: 0,
      category: CameraCategory.film,
    ),
    CameraTemplate(
      id: 'olympus-om1-film',
      asset: 'assets/cameras/olympus-om1-film.webp',
      brand: 'OLYMPUS',
      model: 'OM-1',
      displayName: 'Olympus OM-1',
      aspect: 1064 / 680,
      screen: Rect.zero,
      screenInset: 0,
      category: CameraCategory.film,
    ),
    CameraTemplate(
      id: 'nikon-fe-film',
      asset: 'assets/cameras/nikon-fe-film.webp',
      brand: 'NIKON',
      model: 'FE',
      displayName: 'Nikon FE',
      aspect: 1100 / 780,
      screen: Rect.zero,
      screenInset: 0,
      category: CameraCategory.film,
    ),
    CameraTemplate(
      id: 'nikon-f80-film',
      asset: 'assets/cameras/nikon-f80-film.webp',
      brand: 'NIKON',
      model: 'F80',
      displayName: 'Nikon F80',
      aspect: 1000 / 727,
      screen: Rect.zero,
      screenInset: 0,
      category: CameraCategory.film,
    ),
    CameraTemplate(
      id: 'pentax-17-film',
      asset: 'assets/cameras/pentax-17-film.webp',
      brand: 'PENTAX',
      model: '17',
      displayName: 'Pentax 17',
      aspect: 811 / 476,
      screen: Rect.zero,
      screenInset: 0,
      category: CameraCategory.film,
    ),
    CameraTemplate(
      id: 'rollei-35af-film',
      asset: 'assets/cameras/rollei-35af-film.webp',
      brand: 'ROLLEI',
      model: '35AF',
      displayName: 'Rollei 35AF',
      aspect: 1040 / 731,
      screen: Rect.zero,
      screenInset: 0,
      category: CameraCategory.film,
    ),
    CameraTemplate(
      id: 'olympus-mju-ii-film',
      asset: 'assets/cameras/olympus-mju-ii-film.webp',
      brand: 'OLYMPUS',
      model: 'μ[mju:]-II',
      displayName: 'Olympus μ[mju:]-II',
      aspect: 1040 / 582,
      screen: Rect.zero,
      screenInset: 0,
      category: CameraCategory.film,
    ),
    CameraTemplate(
      id: 'hasselblad-500cm-film',
      asset: 'assets/cameras/hasselblad-500cm-film.webp',
      brand: 'HASSELBLAD',
      model: '500C/M',
      displayName: 'Hasselblad 500C/M',
      aspect: 952 / 797,
      screen: Rect.zero,
      screenInset: 0,
      category: CameraCategory.film,
    ),
    CameraTemplate(
      id: 'minolta-x700-film',
      asset: 'assets/cameras/minolta-x700-film.webp',
      brand: 'MINOLTA',
      model: 'X-700',
      displayName: 'Minolta X-700',
      aspect: 1040 / 771,
      screen: Rect.zero,
      screenInset: 0,
      category: CameraCategory.film,
    ),
  ];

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

  static CameraTemplate find(String id) {
    for (final CameraTemplate template in all) {
      if (template.id == id) return template;
    }
    return all.first;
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

  /// Preloads [priorityId] (if provided) on demand without eagerly decoding
  /// all full-resolution camera textures into memory.
  static Future<void> loadRemaining({
    String? priorityId,
    int batchSize = 3,
  }) async {
    if (priorityId != null) {
      pin(priorityId);
      await loadOne(priorityId);
    }
  }

  static Future<void> load({String? priorityId}) =>
      loadRemaining(priorityId: priorityId ?? all.first.id);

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
