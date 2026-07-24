import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_map/nepal_map.dart';

void main() {
  test('bundled data has 7 provinces and 77 districts', () {
    final controller = NepalMapController();
    expect(controller.provinces.length, 7);
    expect(controller.districts.length, 77);
  });

  test('bundled metadata covers all districts with real names', () {
    final controller = NepalMapController();
    expect(kNepalDistrictMetadata.length, 77);
    expect(controller.district('district_24')!.name, 'Kathmandu');
    expect(controller.metadata('district_24')!.population, greaterThan(0));
  });

  test('every district references a valid province id', () {
    final controller = NepalMapController();
    final provinceIds = controller.provinces.map((p) => p.id).toSet();
    for (final d in controller.districts) {
      expect(provinceIds.contains(d.provinceId), isTrue,
          reason: '${d.id} has unknown provinceId ${d.provinceId}');
    }
  });

  test('provincePath is a non-empty union of its districts', () {
    final controller = NepalMapController();
    for (final p in controller.provinces) {
      final path = controller.provincePath(p.id);
      expect(path.getBounds().isEmpty, isFalse,
          reason: 'province ${p.id} produced an empty path');
    }
  });

  test('applyNameOverrides updates name and invalidates province cache', () {
    final controller = NepalMapController(applyBundledMetadata: false);
    final before = controller.provincePath('bagmati').getBounds();
    controller.applyNameOverrides(
      {'district_1': 'Kathmandu'},
      provinceOverrides: {'district_1': 'bagmati'},
    );
    expect(controller.district('district_1')!.name, 'Kathmandu');
    final after = controller.provincePath('bagmati').getBounds();
    expect(identical(before, after), isFalse);
  });

  test('select respects selection mode', () {
    final single = NepalMapController(applyBundledMetadata: false);
    single.select('district_1');
    single.select('district_2');
    expect(single.selectedIds, {'district_2'});

    final multi = NepalMapController(
      selectionMode: SelectionMode.multiple,
      applyBundledMetadata: false,
    );
    multi.select('district_1');
    multi.select('district_2');
    expect(multi.selectedIds, {'district_1', 'district_2'});
    multi.select('district_1');
    expect(multi.selectedIds, {'district_2'});
  });

  test('searchDistricts finds by name and slug', () {
    final controller = NepalMapController();
    expect(
      controller.searchDistricts('kathmandu').map((d) => d.name),
      contains('Kathmandu'),
    );
    expect(
      controller.findDistrict('jhapa')?.name,
      'Jhapa',
    );
  });

  test('applyHeatmap assigns colors by value', () {
    final controller = NepalMapController(applyBundledMetadata: false);
    controller.applyHeatmap({
      'district_1': 0,
      'district_2': 100,
    });
    expect(controller.isHeatmapActive, isTrue);
    expect(controller.colorOf('district_1'), isNotNull);
    expect(controller.colorOf('district_2'), isNotNull);
  });

  test('highlightCoverage selects and colors districts', () {
    final controller = NepalMapController(applyBundledMetadata: false);
    controller.highlightCoverage(['district_1', 'district_2']);
    expect(controller.selectedIds, {'district_1', 'district_2'});
    expect(controller.colorOf('district_1'), isNotNull);
  });

  test('disabled districts cannot be selected', () {
    final controller = NepalMapController(applyBundledMetadata: false);
    controller.setDisabled(['district_1']);
    controller.select('district_1');
    expect(controller.selectedIds, isEmpty);
  });

  testWidgets('NepalMap renders without throwing', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 300,
            child: NepalMap(),
          ),
        ),
      ),
    );
    expect(find.byType(NepalMap), findsOneWidget);
  });

  testWidgets('tapping a province calls onTap with its id', (tester) async {
    String? tappedId;
    final controller = NepalMapController(
      level: MapLevel.province,
      applyBundledMetadata: false,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 300,
            child: NepalMap(
              controller: controller,
              enableZoomPan: false,
              onTap: (id, level) => tappedId = id,
            ),
          ),
        ),
      ),
    );
    await tester.tapAt(const Offset(200, 150));
    await tester.pump();
    expect(tappedId, isNotNull);
  });
}
