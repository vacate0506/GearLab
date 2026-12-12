import 'package:flutter_test/flutter_test.dart';
import 'package:gearlab/domain/catalog.dart';
import 'package:gearlab/domain/models.dart';
import 'package:gearlab/presentation/editor/camera_search.dart';

void main() {
  // Stand-in for the localized brand aliases the panel passes in.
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
  };

  List<String> idsFor(String query) =>
      searchCameras(CameraCatalog.all, query, aliases: aliases)
          .map((CameraTemplate template) => template.id)
          .toList();

  test('an empty query keeps every body', () {
    expect(
      searchCameras(CameraCatalog.all, '').length,
      CameraCatalog.all.length,
    );
    expect(
      searchCameras(CameraCatalog.all, '   ').length,
      CameraCatalog.all.length,
    );
  });

  test('plain substrings still match', () {
    expect(idsFor('x100'), contains('fujifilm-x100vi'));
    expect(idsFor('SONY'), everyElement(startsWith('sony-')));
    expect(idsFor('a6700'), contains('sony-a6700'));
    expect(idsFor('α6700'), contains('sony-a6700'));
    expect(idsFor('索尼6700'), contains('sony-a6700'));
    expect(idsFor('奥巴e5m2'), contains('olympus-em5-ii'));
    expect(idsFor('佳能r5c'), contains('canon-eos-r5c'));
    expect(idsFor('佳能r62'), contains('canon-eos-r6-mark-ii'));
    expect(idsFor('佳能v1'), contains('canon-powershot-v1'));
    expect(idsFor('佳能sx220'), contains('canon-sx220'));
    expect(idsFor('索尼a7r5'), contains('sony-a7r-v'));
    expect(idsFor('索尼a75'), contains('sony-a7-v'));
    expect(idsFor('徕卡q3'), contains('leica-q3'));
    expect(idsFor('理光gr3x'), contains('ricoh-gr3x'));
    expect(idsFor('松下s1h'), contains('lumix-s1h'));
    expect(idsFor('lumix s1h'), contains('lumix-s1h'));
    expect(idsFor('奥之心om3'), contains('om-system-om3'));
    expect(idsFor('宾得17'), contains('pentax-17-film'));
    expect(idsFor('禄来35af'), contains('rollei-35af-film'));
    expect(idsFor('喵兔'), contains('olympus-mju-ii-film'));
    expect(idsFor('mju2'), contains('olympus-mju-ii-film'));
    expect(idsFor('哈苏500cm'), contains('hasselblad-500cm-film'));
    expect(idsFor('美能达x700'), contains('minolta-x700-film'));
    expect(idsFor('contax g1'), contains('contax-g1-film'));
    expect(idsFor('康泰时g1'), contains('contax-g1-film'));
    expect(idsFor('s5ii'), contains('lumix-s5ii'));
    expect(idsFor('s5iix'), contains('lumix-s5iix'));
    expect(idsFor('s1rm2'), contains('lumix-s1r2'));
    expect(idsFor('s1rii'), contains('lumix-s1r2'));
    expect(idsFor('rx100vii'), contains('sony-rx100m7'));
    expect(idsFor('哈苏907x'), contains('hasselblad-907x'));
    expect(idsFor('哈苏x2d'), contains('hasselblad-x2d-ii-100c'));
    expect(idsFor('徕卡m11'), contains('leica-m11'));
    expect(idsFor('奥之心om5'), contains('om-system-om5'));
    expect(idsFor('尼康d7200'), contains('nikon-d7200'));
    expect(idsFor('尼康d610'), contains('nikon-d610'));
    expect(idsFor('富士xt4'), containsAll(<String>['fujifilm-x-t4', 'fujifilm-x-t4-s']));
    expect(idsFor('徕卡240'), containsAll(<String>['leica-m-typ-240', 'leica-m-typ-240-s']));
    expect(idsFor('索尼a7'), contains('sony-a7'));
    expect(idsFor('理光gx100'), contains('ricoh-gx100'));
    expect(idsFor('富士xe1'), contains('fujifilm-x-e1'));
    expect(idsFor('索尼zve10ii'), contains('sony-zv-e10-ii'));
    expect(idsFor('zv-e10 ii'), contains('sony-zv-e10-ii'));
    expect(idsFor('松下gm1'), containsAll(<String>['lumix-gm1', 'lumix-gm1-s', 'lumix-gm1-o']));
    expect(idsFor('lumix gm1'), containsAll(<String>['lumix-gm1', 'lumix-gm1-s', 'lumix-gm1-o']));
    expect(idsFor('佳能r50v'), contains('canon-eos-r50-v'));
  });

  test('tokens may be split or reordered', () {
    expect(idsFor('fuji 100'), contains('fujifilm-x100vi'));
    expect(idsFor('100 fuji'), contains('fujifilm-x100vi'));
  });

  test('chars may match without being adjacent', () {
    expect(idsFor('fx100'), contains('fujifilm-x100vi'));
  });

  test('chinese brand names reach the latin brand', () {
    expect(idsFor('富士x100'), contains('fujifilm-x100vi'));
    expect(idsFor('索尼'), everyElement(startsWith('sony-')));
    expect(idsFor('尼康'), everyElement(startsWith('nikon-')));
    expect(idsFor('理光'), everyElement(startsWith('ricoh-')));
  });

  test('a query that matches nothing returns nothing', () {
    expect(idsFor('zzzz'), isEmpty);
    expect(idsFor('mamiya'), isEmpty);
    expect(idsFor('hasselblad'), contains('hasselblad-500cm-film'));
    expect(idsFor('leica'), containsAll(<String>['leica-q3', 'leica-m6-film']));
  });

  test('results keep catalog order and never duplicate', () {
    final List<String> ids = idsFor('x');
    final List<String> catalogIds = CameraCatalog.all
        .map((CameraTemplate template) => template.id)
        .where(ids.contains)
        .toList();
    expect(ids, catalogIds);
    expect(ids.toSet().length, ids.length);
  });
}
