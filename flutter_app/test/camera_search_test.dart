import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/presentation/editor/camera_search.dart';
import 'package:gearlab/presentation/editor/recent_cameras.dart';

void main() {
  const Map<String, String> aliases = <String, String>{
    'FUJIFILM': '富士 富士胶片',
    'NIKON': '尼康',
    'CANON': '佳能',
    'SONY': '索尼',
    'LUMIX': '松下',
    'RICOH': '理光',
    'OLYMPUS': '奥林巴斯 奥巴 喵兔',
    'OM SYSTEM': '奥之心 奥林巴斯 奥巴 om olympus',
    'CONTAX': '康泰时',
    'LEICA': '徕卡',
    'PENTAX': '宾得',
    'ROLLEI': '禄来 禄莱',
    'HASSELBLAD': '哈苏',
    'MINOLTA': '美能达',
    'SIGMA': '适马',
    'DJI': '大疆 灵眸 pocket 御 晓 悟',
  };

  List<String> idsFor(String query) =>
      searchCameras(CameraCatalog.all, query, aliases: aliases)
          .map((CameraTemplate template) => template.id)
          .toList();

  test('empty or whitespace query keeps every body; unmatched returns empty', () {
    expect(searchCameras(CameraCatalog.all, '').length, CameraCatalog.all.length);
    expect(searchCameras(CameraCatalog.all, '   ').length, CameraCatalog.all.length);
    expect(idsFor('zzzz'), isEmpty);
    expect(idsFor('mamiya'), isEmpty);
  });

  test('matches substrings, Greek/Roman numerals, hyphens, CJK aliases, and multi-finish bodies', () {
    expect(idsFor('x100'), contains('fujifilm-x100vi'));
    expect(idsFor('SONY'), everyElement(startsWith('sony-')));
    expect(idsFor('α6700'), contains('sony-a6700'));
    expect(idsFor('索尼6700'), contains('sony-a6700'));
    expect(idsFor('佳能r62'), contains('canon-eos-r6-mark-ii'));
    expect(idsFor('佳能rp'), contains('canon-eos-rp'));
    expect(idsFor('佳能m6'), contains('canon-eos-m6'));
    expect(idsFor('a7r3'), contains('sony-a7r-iii'));
    expect(idsFor('a7r4'), contains('sony-a7r-iv'));
    expect(idsFor('a7r6'), contains('sony-a7r-vi'));
    expect(idsFor('索尼r3'), contains('sony-a7r-iii'));
    expect(idsFor('尼康d850'), contains('nikon-d850'));
    expect(idsFor('奥巴em1x'), contains('olympus-em1x'));
    expect(idsFor('a1 2'), contains('sony-a1-ii'));
    expect(idsFor('适马fp'), containsAll(<String>['sigma-fp', 'sigma-fp-ii']));
    expect(idsFor('大疆pocket3'), contains('dji-osmo-pocket-3'));
    expect(idsFor('pocket 4 pro'), contains('dji-osmo-pocket-4-pro'));
    expect(idsFor('佳能eos3'), contains('canon-eos-3-film'));
    expect(idsFor('奥林巴斯tg7'), containsAll(<String>['om-system-tg-7', 'om-system-tg-7-r']));
    expect(idsFor('尼康zf'), containsAll(<String>['nikon-zf', 'nikon-zf-b']));
    expect(idsFor('尼康d700'), contains('nikon-d700'));
    expect(idsFor('尼康d7100'), contains('nikon-d7100'));
    expect(idsFor('rx100vii'), contains('sony-rx100m7'));
    expect(idsFor('s1rm2'), contains('lumix-s1r2'));
    expect(idsFor('zv-e10 ii'), contains('sony-zv-e10-ii'));
    expect(idsFor('喵兔'), contains('olympus-mju-ii-film'));
    expect(idsFor('奥巴e5m2'), contains('olympus-em5-ii'));
    expect(idsFor('hasselblad'), contains('hasselblad-500cm-film'));
    expect(idsFor('leica'), containsAll(<String>['leica-q3', 'leica-m6-film']));
    expect(
      idsFor('松下gm1'),
      containsAll(<String>['lumix-gm1', 'lumix-gm1-s', 'lumix-gm1-o']),
    );
  });

  test('supports split/reordered tokens, subsequences, CJK brand filtering, and stable ordering', () {
    expect(idsFor('fuji 100'), contains('fujifilm-x100vi'));
    expect(idsFor('100 fuji'), contains('fujifilm-x100vi'));
    expect(idsFor('fx100'), contains('fujifilm-x100vi'));
    expect(idsFor('富士x100'), contains('fujifilm-x100vi'));
    expect(idsFor('索尼'), everyElement(startsWith('sony-')));
    expect(idsFor('尼康'), everyElement(startsWith('nikon-')));
    expect(idsFor('理光'), everyElement(startsWith('ricoh-')));

    final List<String> ids = idsFor('x');
    final List<String> catalogIds = CameraCatalog.all
        .map((CameraTemplate template) => template.id)
        .where(ids.contains)
        .toList();
    expect(ids, catalogIds);
    expect(ids.toSet().length, ids.length);
  });

  test('mergeRecentCameras deduplicates, preserves batch order, caps limit, and ignores empty', () {
    expect(mergeRecentCameras(const <String>[], <String>['a']), <String>['a']);
    expect(
      mergeRecentCameras(const <String>['a', 'b', 'c'], <String>['c']),
      <String>['c', 'a', 'b'],
    );
    expect(
      mergeRecentCameras(const <String>['z'], <String>['a', 'b', 'a']),
      <String>['a', 'b', 'z'],
    );
    final List<String> ten = List<String>.generate(10, (int i) => 'c$i');
    final List<String> capped = mergeRecentCameras(ten, <String>['new']);
    expect(capped.length, kRecentCameraLimit);
    expect(capped.first, 'new');
    expect(capped.contains('c9'), isFalse);
    expect(capped.contains('c8'), isTrue);
    expect(
      mergeRecentCameras(const <String>['a', 'b'], const <String>[]),
      const <String>['a', 'b'],
    );
  });
}
