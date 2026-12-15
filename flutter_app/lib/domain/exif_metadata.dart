import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Parsed photography EXIF metadata attached to an imported photo, plus
/// optional per-photo user overrides so stripped/film scans can be edited
/// without destroying the originally parsed metadata.
class PhotoExif {
  const PhotoExif({
    this.make = '',
    this.model = '',
    this.lensModel = '',
    this.focalLength,
    this.focalLength35mm,
    this.fNumber,
    this.exposureTimeSeconds,
    this.iso,
    this.dateTimeOriginal = '',
    this.customModel,
    this.customParams,
    this.customLens,
    this.customDate,
  });

  static const PhotoExif empty = PhotoExif();

  final String make;
  final String model;
  final String lensModel;
  final double? focalLength;
  final int? focalLength35mm;
  final double? fNumber;
  final double? exposureTimeSeconds;
  final int? iso;
  final String dateTimeOriginal;

  /// Optional user-edited overrides for each EXIF watermark field.
  final String? customModel;
  final String? customParams;
  final String? customLens;
  final String? customDate;

  bool get hasCustomModel =>
      customModel != null && customModel!.trim().isNotEmpty;
  bool get hasCustomParams =>
      customParams != null && customParams!.trim().isNotEmpty;
  bool get hasCustomLens =>
      customLens != null && customLens!.trim().isNotEmpty;
  bool get hasCustomDate =>
      customDate != null && customDate!.trim().isNotEmpty;

  bool get isEmpty =>
      make.isEmpty &&
      model.isEmpty &&
      lensModel.isEmpty &&
      focalLength == null &&
      focalLength35mm == null &&
      fNumber == null &&
      exposureTimeSeconds == null &&
      iso == null &&
      dateTimeOriginal.isEmpty &&
      !hasCustomModel &&
      !hasCustomParams &&
      !hasCustomLens &&
      !hasCustomDate;

  bool get hasAny => !isEmpty;

  PhotoExif copyWith({
    String? customModel,
    bool clearCustomModel = false,
    String? customParams,
    bool clearCustomParams = false,
    String? customLens,
    bool clearCustomLens = false,
    String? customDate,
    bool clearCustomDate = false,
  }) {
    return PhotoExif(
      make: make,
      model: model,
      lensModel: lensModel,
      focalLength: focalLength,
      focalLength35mm: focalLength35mm,
      fNumber: fNumber,
      exposureTimeSeconds: exposureTimeSeconds,
      iso: iso,
      dateTimeOriginal: dateTimeOriginal,
      customModel: clearCustomModel ? null : (customModel ?? this.customModel),
      customParams: clearCustomParams
          ? null
          : (customParams ?? this.customParams),
      customLens: clearCustomLens ? null : (customLens ?? this.customLens),
      customDate: clearCustomDate ? null : (customDate ?? this.customDate),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PhotoExif &&
          make == other.make &&
          model == other.model &&
          lensModel == other.lensModel &&
          focalLength == other.focalLength &&
          focalLength35mm == other.focalLength35mm &&
          fNumber == other.fNumber &&
          exposureTimeSeconds == other.exposureTimeSeconds &&
          iso == other.iso &&
          dateTimeOriginal == other.dateTimeOriginal &&
          customModel == other.customModel &&
          customParams == other.customParams &&
          customLens == other.customLens &&
          customDate == other.customDate;

  @override
  int get hashCode => Object.hash(
    make,
    model,
    lensModel,
    focalLength,
    focalLength35mm,
    fNumber,
    exposureTimeSeconds,
    iso,
    dateTimeOriginal,
    customModel,
    customParams,
    customLens,
    customDate,
  );

  /// Canonical brand key (e.g. `NIKON`, `SONY`, `CANON`, `FUJIFILM`, `LUMIX`,
  /// `RICOH`, `LEICA`, `HASSELBLAD`, `DJI`, `OLYMPUS`, `PENTAX`, `SIGMA`).
  String get canonicalBrand => canonicalizeBrand(make, model: model);

  /// Clean display model without duplicated brand prefixes and with tasteful
  /// typographic conventions (e.g. Nikon `Z_30` → `ℤ 30`, Sony `ILCE-7M4` → `α7 IV`).
  String get displayModel => formatCameraModel(make: make, model: model);

  /// Full human-readable camera title combining brand + formatted model
  /// (e.g. `Nikon ℤ 5 II`, `Sony α7C II`, `Canon EOS R5`, `Ricoh GR IV`).
  String get fullCameraTitle {
    final String m = displayModel.isNotEmpty ? displayModel : model.trim();
    final String brandLabel = _brandDisplayName(canonicalBrand);
    if (m.isEmpty) return brandLabel;
    if (brandLabel.isEmpty) return m;
    if (m.toUpperCase().startsWith(brandLabel.toUpperCase())) return m;
    return '$brandLabel $m';
  }

  /// Formats shooting parameters such as `35mm  f/2.8  1/500s  ISO 100`.
  String formatExposureSummary({bool use35mmFocal = true}) {
    final List<String> parts = <String>[];
    final int? focal = use35mmFocal
        ? (focalLength35mm ?? focalLength?.round())
        : (focalLength?.round() ?? focalLength35mm);
    if (focal != null && focal > 0) {
      parts.add('${focal}mm');
    }
    if (fNumber != null && fNumber! > 0) {
      parts.add('f/${_formatAperture(fNumber!)}');
    }
    if (exposureTimeSeconds != null && exposureTimeSeconds! > 0) {
      parts.add('${_formatShutter(exposureTimeSeconds!)}s');
    }
    if (iso != null && iso! > 0) {
      parts.add('ISO $iso');
    }
    return parts.join('  ');
  }

  /// Formats `2026:11:30 15:37:00` into `2026.11.30 15:37`.
  String get formattedDate {
    final String raw = dateTimeOriginal.trim();
    if (raw.isEmpty) return '';
    final List<String> segments = raw.split(RegExp(r'\s+'));
    final String date = segments.first.replaceAll(':', '.');
    if (segments.length < 2) return date;
    final List<String> timeParts = segments[1].split(':');
    if (timeParts.length >= 2) {
      return '$date ${timeParts[0]}:${timeParts[1]}';
    }
    return '$date ${segments[1]}';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    if (make.isNotEmpty) 'make': make,
    if (model.isNotEmpty) 'model': model,
    if (lensModel.isNotEmpty) 'lensModel': lensModel,
    'focalLength': ?focalLength,
    'focalLength35mm': ?focalLength35mm,
    'fNumber': ?fNumber,
    'exposureTimeSeconds': ?exposureTimeSeconds,
    'iso': ?iso,
    if (dateTimeOriginal.isNotEmpty) 'dateTimeOriginal': dateTimeOriginal,
    if (hasCustomModel) 'customModel': customModel!.trim(),
    if (hasCustomParams) 'customParams': customParams!.trim(),
    if (hasCustomLens) 'customLens': customLens!.trim(),
    if (hasCustomDate) 'customDate': customDate!.trim(),
  };

  static PhotoExif fromJson(dynamic raw) {
    if (raw is! Map) return PhotoExif.empty;
    String? readOptional(String key) {
      final dynamic v = raw[key];
      if (v is! String) return null;
      final String trimmed = v.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    return PhotoExif(
      make: raw['make'] is String ? raw['make'] as String : '',
      model: raw['model'] is String ? raw['model'] as String : '',
      lensModel: raw['lensModel'] is String ? raw['lensModel'] as String : '',
      focalLength: raw['focalLength'] is num
          ? (raw['focalLength'] as num).toDouble()
          : null,
      focalLength35mm: raw['focalLength35mm'] is num
          ? (raw['focalLength35mm'] as num).toInt()
          : null,
      fNumber: raw['fNumber'] is num ? (raw['fNumber'] as num).toDouble() : null,
      exposureTimeSeconds: raw['exposureTimeSeconds'] is num
          ? (raw['exposureTimeSeconds'] as num).toDouble()
          : null,
      iso: raw['iso'] is num ? (raw['iso'] as num).toInt() : null,
      dateTimeOriginal: raw['dateTimeOriginal'] is String
          ? raw['dateTimeOriginal'] as String
          : '',
      customModel: readOptional('customModel'),
      customParams: readOptional('customParams'),
      customLens: readOptional('customLens'),
      customDate: readOptional('customDate'),
    );
  }
}

const int _jpegExifHeaderWindowBytes = 131072; // 128 KB covers APP1 in >99.9% of JPEGs.

/// Reads only the metadata header of [path] (128 KB for JPEGs) and parses
/// [PhotoExif] without loading the entire multi-megabyte image into Dart RAM.
Future<PhotoExif> extractPhotoExifFromFile(String path) async {
  try {
    final File file = File(path);
    final RandomAccessFile raf = await file.open();
    try {
      final int length = await raf.length();
      if (length < 4) return PhotoExif.empty;
      final Uint8List probe = await raf.read(
        math.min(length, _jpegExifHeaderWindowBytes),
      );
      if (probe.length >= 2 && probe[0] == 0xFF && probe[1] == 0xD8) {
        final PhotoExif fast = extractPhotoExif(probe);
        if (fast.hasAny || length <= _jpegExifHeaderWindowBytes) {
          return fast;
        }
        // Rare fallback: APP1 sits past 128 KB (e.g. oversized ICC/XMP prefix).
        await raf.setPosition(0);
        final Uint8List wider = await raf.read(math.min(length, 524288));
        return extractPhotoExif(wider);
      }
      // Only TIFF containers carry EXIF outside JPEG; skip full-file reads for
      // PNG/WebP/BMP/GIF/etc. so multi-MB non-EXIF images incur zero RAM spikes.
      final bool isTiff =
          probe.length >= 4 &&
          ((probe[0] == 0x49 && probe[1] == 0x49 && probe[2] == 0x2A) ||
              (probe[0] == 0x4D && probe[1] == 0x4D && probe[3] == 0x2A));
      if (!isTiff) return PhotoExif.empty;
      await raf.setPosition(0);
      final Uint8List full = await raf.read(length);
      return await extractPhotoExifAsync(full);
    } finally {
      await raf.close();
    }
  } catch (_) {
    return PhotoExif.empty;
  }
}

/// Extracts [PhotoExif] from [bytes]. For JPEGs, slices only the leading 128 KB
/// header synchronously to avoid copying multi-megabyte image payloads across
/// isolates; falls back to an isolate only for large non-JPEG containers.
Future<PhotoExif> extractPhotoExifAsync(Uint8List bytes) {
  if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
    final Uint8List header = bytes.length <= _jpegExifHeaderWindowBytes
        ? bytes
        : Uint8List.sublistView(bytes, 0, _jpegExifHeaderWindowBytes);
    final PhotoExif fast = extractPhotoExif(header);
    if (fast.hasAny || bytes.length <= _jpegExifHeaderWindowBytes) {
      return Future<PhotoExif>.value(fast);
    }
    final Uint8List wider = Uint8List.sublistView(
      bytes,
      0,
      math.min(bytes.length, 524288),
    );
    return Future<PhotoExif>.value(extractPhotoExif(wider));
  }
  if (bytes.length <= 64 * 1024) {
    return Future<PhotoExif>.value(extractPhotoExif(bytes));
  }
  return compute<Uint8List, PhotoExif>(extractPhotoExif, bytes);
}

/// Extracts [PhotoExif] from raw image bytes (JPEG / TIFF). Never throws.
PhotoExif extractPhotoExif(Uint8List bytes) {
  try {
    img.ExifData? exif;
    if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
      exif = img.decodeJpgExif(bytes);
    } else if (bytes.length >= 4 &&
        ((bytes[0] == 0x49 && bytes[1] == 0x49 && bytes[2] == 0x2A) ||
            (bytes[0] == 0x4D && bytes[1] == 0x4D && bytes[3] == 0x2A))) {
      final img.TiffDecoder decoder = img.TiffDecoder();
      decoder.startDecode(bytes);
      exif = decoder.exif;
    }
    if (exif == null || exif.isEmpty) return PhotoExif.empty;

    final img.IfdDirectory ifd0 = exif.imageIfd;
    final img.IfdDirectory exifIfd = exif.exifIfd;

    final String make = _cleanAscii(_readTagString(ifd0, 0x010F));
    final String model = _cleanAscii(_readTagString(ifd0, 0x0110));
    final String lensModel = _cleanAscii(_readTagString(exifIfd, 0xA434));
    final String dateTime = _cleanAscii(
      _readTagString(exifIfd, 0x9003).isNotEmpty
          ? _readTagString(exifIfd, 0x9003)
          : _readTagString(ifd0, 0x0132),
    );
    final double? exposure = _readTagDouble(exifIfd, 0x829A);
    final double? fNumber = _readTagDouble(exifIfd, 0x829D);
    final int? iso =
        _readTagInt(exifIfd, 0x8827) ?? _readTagInt(exifIfd, 0x8833);
    final double? focal = _readTagDouble(exifIfd, 0x920A);
    final int? focal35 = _readTagInt(exifIfd, 0xA405);

    return PhotoExif(
      make: make,
      model: model,
      lensModel: lensModel,
      focalLength: focal,
      focalLength35mm: focal35,
      fNumber: fNumber,
      exposureTimeSeconds: exposure,
      iso: iso,
      dateTimeOriginal: dateTime,
    );
  } catch (_) {
    return PhotoExif.empty;
  }
}

String _readTagString(img.IfdDirectory dir, int tag) {
  final img.IfdValue? value = dir[tag];
  if (value == null) return '';
  return value.toString();
}

double? _readTagDouble(img.IfdDirectory dir, int tag) {
  final img.IfdValue? value = dir[tag];
  if (value == null || value.length == 0) return null;
  final double result = value.toDouble();
  if (result.isNaN || result.isInfinite || result <= 0) return null;
  return result;
}

int? _readTagInt(img.IfdDirectory dir, int tag) {
  final img.IfdValue? value = dir[tag];
  if (value == null || value.length == 0) return null;
  final int result = value.toInt();
  return result > 0 ? result : null;
}

String _cleanAscii(String raw) {
  return raw.replaceAll('\u0000', '').replaceAll(RegExp(r'\s+'), ' ').trim();
}

String _formatAperture(double value) {
  final double rounded = (value * 10).round() / 10;
  if (rounded == rounded.roundToDouble()) {
    return rounded.round().toString();
  }
  return rounded.toStringAsFixed(1);
}

String _formatShutter(double seconds) {
  if (seconds >= 1.0) {
    final double rounded = (seconds * 10).round() / 10;
    return rounded == rounded.roundToDouble()
        ? rounded.round().toString()
        : rounded.toStringAsFixed(1);
  }
  final int denom = (1.0 / seconds).round();
  return denom <= 1 ? '1' : '1/$denom';
}

/// Maps raw EXIF make/model strings to a canonical camera brand key.
String canonicalizeBrand(String rawMake, {String model = ''}) {
  final String combined = '${rawMake.toUpperCase()} ${model.toUpperCase()}';
  if (combined.contains('NIKON')) return 'NIKON';
  if (combined.contains('SONY') || combined.contains('ILCE')) return 'SONY';
  if (combined.contains('CANON') || combined.contains('EOS ')) return 'CANON';
  if (combined.contains('FUJIFILM') || combined.contains('FUJI')) {
    return 'FUJIFILM';
  }
  if (combined.contains('PANASONIC') || combined.contains('LUMIX')) {
    return 'LUMIX';
  }
  if (combined.contains('RICOH') || combined.contains('GR III') || combined.contains('GR IV')) {
    return 'RICOH';
  }
  if (combined.contains('LEICA')) return 'LEICA';
  if (combined.contains('HASSELBLAD')) return 'HASSELBLAD';
  if (combined.contains('DJI')) return 'DJI';
  if (combined.contains('OLYMPUS') || combined.contains('OM DIGITAL')) {
    return 'OLYMPUS';
  }
  if (combined.contains('PENTAX')) return 'PENTAX';
  if (combined.contains('SIGMA')) return 'SIGMA';
  if (combined.contains('APPLE') || combined.contains('IPHONE')) return 'APPLE';
  final String cleaned = rawMake
      .replaceAll(RegExp(r'\b(CORPORATION|CORP\.?|INC\.?|CO\.?,?\s*LTD\.?|IMAGING|COMPANY)\b', caseSensitive: false), '')
      .trim();
  return cleaned.toUpperCase();
}

/// Formats raw EXIF camera model strings for watermark display.
String formatCameraModel({required String make, required String model}) {
  String text = model.trim();
  if (text.isEmpty) return '';
  final String brand = canonicalizeBrand(make, model: model);

  // Strip redundant brand prefixes (e.g. "NIKON Z 30" -> "Z 30", "Canon EOS R5" -> "EOS R5").
  if (brand.isNotEmpty) {
    text = text
        .replaceFirst(RegExp('^$brand\\s+', caseSensitive: false), '')
        .replaceFirst(RegExp('^PANASONIC\\s+', caseSensitive: false), '')
        .replaceFirst(RegExp('^RICOH\\s+', caseSensitive: false), '')
        .trim();
  }

  if (brand == 'NIKON') {
    text = text.replaceAll(RegExp(r'\bZ', caseSensitive: false), 'ℤ');
    final List<String> parts = text.split('_');
    if (parts.length > 1) {
      final String tail = parts.removeLast();
      final int? gen = int.tryParse(tail);
      final String suffix = gen != null ? _toRoman(gen) : tail;
      text = '${parts.join(' ')} $suffix'.trim();
    }
  } else if (brand == 'SONY') {
    const Map<String, String> sonyMap = <String, String>{
      'ILCE-7CM2': 'α7C II',
      'ILCE-7C': 'α7C',
      'ILCE-7M4': 'α7 IV',
      'ILCE-7M3': 'α7 III',
      'ILCE-7M2': 'α7 II',
      'ILCE-7RM6': 'α7R VI',
      'ILCE-7RM5': 'α7R V',
      'ILCE-7RM4A': 'α7R IV',
      'ILCE-7RM4': 'α7R IV',
      'ILCE-7RM3': 'α7R III',
      'ILCE-7SM3': 'α7S III',
      'ILCE-9M3': 'α9 III',
      'ILCE-1M2': 'α1 II',
      'ILCE-1': 'α1',
      'ILCE-6700': 'α6700',
      'ILCE-6400': 'α6400',
      'ILCE-6000': 'α6000',
    };
    final String upper = text.toUpperCase();
    if (sonyMap.containsKey(upper)) {
      text = sonyMap[upper]!;
    } else if (upper.startsWith('ILCE-')) {
      text = 'α${text.substring(5)}';
    }
  }

  return text.replaceAll(RegExp(r'\s+'), ' ').trim();
}

String _toRoman(int n) {
  return switch (n) {
    1 => 'I',
    2 => 'II',
    3 => 'III',
    4 => 'IV',
    5 => 'V',
    _ => n.toString(),
  };
}

String _brandDisplayName(String canonical) {
  return switch (canonical) {
    'NIKON' => 'Nikon',
    'SONY' => 'Sony',
    'CANON' => 'Canon',
    'FUJIFILM' => 'Fujifilm',
    'LUMIX' => 'Lumix',
    'RICOH' => 'Ricoh',
    'LEICA' => 'Leica',
    'HASSELBLAD' => 'Hasselblad',
    'DJI' => 'DJI',
    'OLYMPUS' => 'Olympus',
    'PENTAX' => 'Pentax',
    'SIGMA' => 'Sigma',
    'APPLE' => 'Apple',
    _ => canonical,
  };
}
