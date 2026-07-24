# nepal_map

An interactive, customizable map of Nepal for Flutter. Render **province**
or **district** level maps, handle taps and hover, drop business-location
pins, recolor regions individually or as a whole palette, and drive
everything from a `NepalMapController`.

![screenshot placeholder](https://via.placeholder.com/800x400?text=nepal_map)

## Features

- 🗺️ **Two levels of detail** — 7 provinces or 77 districts, toggle at runtime.
- 👆 **Tap to select** — get a callback with the region id; open your own
  bottom sheet, side panel, dialog, whatever.
- 🖱️ **Hover tooltips** on desktop/web, showing the region name.
- 📍 **Markers/pins** anchored to a district or province — perfect for
  "where we operate" business location screens.
- 🎨 **Fully custom colors** — global palette via `NepalMapStyle`, or
  per-region overrides (e.g. a sales-by-district choropleth).
- ⚡ Pure `CustomPainter` rendering, no image assets, no network calls.
- 🧩 Province outlines are computed at runtime as the geometric union of
  their districts — see "Correcting district names" below for why that
  matters.

## Install

```yaml
dependencies:
  nepal_map: ^0.1.0
```

```dart
import 'package:nepal_map/nepal_map.dart';
```

## Quick start

```dart
NepalMap(
  level: MapLevel.province,
  onTap: (id, level) {
    // id is a province id like 'bagmati', or a district id like 'district_12'
    showModalBottomSheet(
      context: context,
      builder: (_) => Text(id),
    );
  },
)
```

## Use case 1 — "Where we operate" business locations

```dart
final controller = NepalMapController(
  level: MapLevel.district,
  multiSelect: true,
  initialSelection: ['district_1', 'district_15', 'district_40'],
)..setMarkers([
    NepalMapMarker.onDistrict('district_1', id: 'm1', label: 'Flagship Store'),
    NepalMapMarker.onDistrict('district_15', id: 'm2', label: 'Warehouse'),
    NepalMapMarker.onDistrict('district_40', id: 'm3', label: 'Regional Office'),
  ]);

NepalMap(
  controller: controller,
  enableSelection: false, // markers/highlight are data-driven, not user-tapped
  onMarkerTap: (m) => print('Tapped ${m.label}'),
)
```

## Use case 2 — Interactive selection with a bottom sheet

```dart
NepalMap(
  level: MapLevel.district,
  onTap: (districtId, level) {
    showModalBottomSheet(
      context: context,
      builder: (_) => DistrictInfoSheet(districtId: districtId),
    );
  },
)
```

## Use case 3 — Custom colors / choropleth

```dart
final controller = NepalMapController(level: MapLevel.province)
  ..setRegionColor('bagmati', Colors.teal)
  ..setRegionColor('koshi', Colors.amber);

NepalMap(
  controller: controller,
  style: const NepalMapStyle(
    defaultFillColor: Color(0xFFB8BCC4), // the "greyish" default
    selectedFillColor: Colors.indigo,
    borderColor: Color(0xFF6B7280),
  ),
)
```

Set colors dynamically from data, e.g. darker = more sales:

```dart
controller.setRegionColors({
  for (final row in salesByDistrict)
    row.districtId: Colors.blue.withOpacity(row.normalizedSales),
});
```

## API overview

| Class | Purpose |
|---|---|
| `NepalMap` | The widget. Renders and hit-tests the map. |
| `NepalMapController` | Selection, hover, colors, markers, name overrides. `ChangeNotifier`, so you can also watch it with `context.watch` via `ListenableBuilder`/`AnimatedBuilder` if you keep it outside the widget. |
| `NepalMapStyle` | Every color/stroke-width/text-style knob. |
| `NepalMapMarker` | A pin anchored to a district, province, or explicit point. |
| `NepalDistrict` / `NepalProvince` | Read-only region data (id, name, polygon/anchor). |
| `MapLevel` | `province` \| `district`. |

`enableSelection: false` on `NepalMap` lets you use taps purely as an
"open a sheet" trigger without visually highlighting the tapped region —
useful when you're driving the highlight yourself (use case 1 above).

## ⚠️ Important: about district names

The source artwork this package's geometry was extracted from does **not**
carry real district names or province assignments in its metadata — only
the 7 official province names/positions were present. Because of that:

- **District shapes are geographically accurate** (all 77 polygons, traced
  directly from the source map).
- **District `name` fields ship as placeholders**: `'District 1'`,
  `'District 2'`, … `'District 77'`. The `id` fields (`district_1` etc.)
  are stable and safe to use as keys even before you assign real names.
- **`provinceId` on each district is a best-effort heuristic** (nearest
  province-label distance), not verified ground truth. It's reasonable but
  not guaranteed correct along province borders.

### Correcting district names

Do this once, at app startup, before you rely on names:

```dart
controller.applyNameOverrides({
  'district_1': 'Kathmandu',
  'district_2': 'Lalitpur',
  'district_3': 'Bhaktapur',
  // ...
}, provinceOverrides: {
  'district_1': 'bagmati',
  'district_2': 'bagmati',
  'district_3': 'bagmati',
});
```

This is a plain runtime API call — no build step, no regenerating files.
Correcting `provinceOverrides` also automatically fixes that province's
outline shape in `MapLevel.province` mode, since province polygons are
computed as the union of their member districts.

To figure out which placeholder id is which real district, the easiest
approach is visual: run the example app, switch to district mode, tap
each region, and note its `district_N` id against a reference map — or
render `showLabels: true` with district ids as a temporary name map to
see them all on-screen at once.

### Regenerating geometry from the source SVG

If you want to re-derive the data (different simplification tolerance, a
different source map, etc.), see `tool/`:

```bash
python3 tool/extract_geo_data.py     # source_map.svg -> nepal_geo_data.json
python3 tool/generate_dart_data.py   # nepal_geo_data.json -> lib/src/data/nepal_geo_data.dart
```

Requires `numpy`, `Pillow`, and `scikit-image` (`pip install numpy pillow
scikit-image`). You do **not** need to run this to use the package or to
correct names — that's runtime-only via `applyNameOverrides`.

## Notes

- Marker icons use `Icons.*` (Material Icons), so the consuming app needs
  `uses-material-design: true` in its `pubspec.yaml` — this is the default
  for nearly all Flutter apps.
- All geometry is compiled directly into Dart source
  (`lib/src/data/nepal_geo_data.dart`); there are no bundled asset files
  and nothing to declare in your `pubspec.yaml`'s `flutter:` section.

## License

MIT — see `LICENSE`.
