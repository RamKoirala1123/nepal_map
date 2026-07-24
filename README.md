# nepal_map

An interactive, customizable map of Nepal for Flutter. Render **province**
or **district** level maps, handle taps and hover, zoom & pan, search &
focus, heatmaps, business coverage highlights, markers, and drive
everything from a `NepalMapController`.

## Features

- **77 districts & 7 provinces** — toggle at runtime, with bundled real names and metadata
- **Interactive selection** — single or multi-select, tap callbacks, bottom sheets, navigation
- **Province shading** — districts grouped visually by province (subtle grey tones by default)
- **Hover tooltips** — desktop/web with custom `tooltipBuilder`
- **Zoom & pan** — pinch/scroll via `InteractiveViewer`, reset view button
- **Search & focus** — `searchDistricts()` + `focusOn()` with camera animation
- **Heatmap mode** — `applyHeatmap()` for population, sales, election results, etc.
- **Business coverage** — `highlightCoverage()` for branch/delivery/ISP maps
- **Markers** — pins anchored to districts or provinces
- **Custom data layer** — attach arbitrary data per district for dashboards
- **Built-in metadata** — population, area, headquarters, lat/lng for every district
- **Accessibility** — semantic labels, keyboard-friendly zoom reset
- **Fully customizable** — colors, borders, animations, province palette
- **Pure CustomPainter** — no image assets, no network calls

## Install

```yaml
dependencies:
  nepal_map: ^0.2.0
```

```dart
import 'package:nepal_map/nepal_map.dart';
```

## Quick start

```dart
NepalMap(
  level: MapLevel.district,
  onTap: (id, level) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Text(id),
    );
  },
)
```

## Use case — Business coverage map

```dart
final controller = NepalMapController(level: MapLevel.district)
  ..highlightCoverage(
    ['district_24', 'district_22', 'district_34'], // Kathmandu, Lalitpur, Chitwan
    color: const Color(0xFF34D399),
  )
  ..setMarkers([
    NepalMapMarker.onDistrict('district_24', id: 'hq', label: 'Head Office'),
  ]);

NepalMap(controller: controller, enableSelection: false);
```

## Use case — Population heatmap

```dart
controller.applyHeatmap({
  for (final m in kNepalDistrictMetadata)
    m.id: m.population.toDouble(),
}, low: const Color(0xFFEFF6FF), high: const Color(0xFF1E40AF));
```

## Use case — Search & focus

```dart
final results = controller.searchDistricts('pokhara');
if (results.isNotEmpty) {
  controller.focusOn(results.first.id); // selects + zooms camera
}
```

## Use case — Custom district data

```dart
controller.attachData('district_24', {'sales': 120000, 'growth': 0.12});
final stats = controller.dataOf<Map<String, dynamic>>('district_24');
```

## Use case — Election / choropleth

```dart
controller.setRegionColors({
  for (final row in electionResults)
    row.districtId: row.partyColor,
});
```

## API overview

| Class | Purpose |
|---|---|
| `NepalMap` | The widget — rendering, gestures, zoom, tooltips |
| `NepalMapController` | Selection, hover, heatmap, search, markers, data |
| `NepalMapStyle` | Colors, borders, animation durations, province palette |
| `DistrictMetadata` | Population, area, HQ, coordinates per district |
| `DistrictData<T>` | Typed wrapper for attaching custom payloads |
| `NepalMapMarker` | Pin anchored to district, province, or point |
| `MapLevel` | `province` \| `district` |
| `SelectionMode` | `single` \| `multiple` |
| `DistrictColorMode` | `flat` \| `byProvince` |

### Controller highlights

```dart
controller.select('district_24');
controller.selectProvince('bagmati');
controller.setDisabled(['district_62']); // Humla — no interaction
controller.clearSelection();
controller.applyHeatmap(values);
controller.highlightCoverage(ids);
controller.searchDistricts('morang');
controller.focusOn('district_24');
controller.findDistrict('kathmandu'); // by slug
```

## District names & metadata

All 77 districts ship with **real English names**, Nepali names, province
assignments, 2021 census population, area, and geographic coordinates —
applied automatically via bundled metadata.

Lookup tables:

```dart
kNepalDistrictMetadata          // List<DistrictMetadata>
kNepalDistrictMetadataById      // Map by district_1..district_77
kNepalDistrictMetadataBySlug    // Map by kathmandu, jhapa, etc.
```

To override names at runtime (e.g. after updating geometry):

```dart
controller.applyNameOverrides({'district_1': 'Custom Name'});
```

## Regenerating geometry

Your SVG is stored at `tool/source_map.svg`. To re-derive geometry:

```bash
python tool/extract_geo_data.py
python tool/generate_dart_data.py
python tool/generate_metadata.py
```

Requires `numpy`, `Pillow`, `scikit-image`.

## Default appearance

- Grey-toned map with province-shaded districts
- White borders between districts
- Smooth hover/selection color animations
- Accent blue selected state
- Fully overridable via `NepalMapStyle`

## License

MIT — see `LICENSE`.
