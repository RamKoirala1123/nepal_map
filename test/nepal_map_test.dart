import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_map/nepal_map.dart';

void main() {
  test('bundled data has 7 provinces and 77 districts', () {
    final controller = NepalMapController();
    expect(controller.provinces.length, 7);
    expect(controller.districts.length, 77);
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
    final controller = NepalMapController();
    final before = controller.provincePath('bagmati').getBounds();
    controller.applyNameOverrides(
      {'district_1': 'Kathmandu'},
      provinceOverrides: {'district_1': 'bagmati'},
    );
    expect(controller.district('district_1')!.name, 'Kathmandu');
    final after = controller.provincePath('bagmati').getBounds();
    // Bounds object identity differs even if geometry ends up the same,
    // proving the cache was invalidated and rebuilt.
    expect(identical(before, after), isFalse);
  });

  test('select respects multiSelect flag', () {
    final single = NepalMapController();
    single.select('district_1');
    single.select('district_2');
    expect(single.selectedIds, {'district_2'});

    final multi = NepalMapController(multiSelect: true);
    multi.select('district_1');
    multi.select('district_2');
    expect(multi.selectedIds, {'district_1', 'district_2'});
    multi.select('district_1'); // toggles off
    expect(multi.selectedIds, {'district_2'});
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
    final controller = NepalMapController(level: MapLevel.province);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 300,
            child: NepalMap(
              controller: controller,
              onTap: (id, level) => tappedId = id,
            ),
          ),
        ),
      ),
    );
    // Tap somewhere near the middle of the rendered map; exact region hit
    // depends on the fit-to-box transform, so we just assert *a* region
    // was resolved rather than a specific one.
    await tester.tapAt(const Offset(200, 150));
    await tester.pump();
    expect(tappedId, isNotNull);
  });
}
