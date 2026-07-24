## 0.2.0

- Added bundled metadata for all 77 districts (names, population, area, coordinates)
- Added search (`searchDistricts`), focus (`focusOn`), and slug lookup (`findDistrict`)
- Added heatmap mode (`applyHeatmap`) and business coverage (`highlightCoverage`)
- Added custom data layer (`attachData`, `dataOf`)
- Added zoom/pan with reset view, hover/selection animations
- Added province-based district shading (`DistrictColorMode.byProvince`)
- Added disabled districts, province selection, and `SelectionMode` enum
- Default map level is now `district` with real names applied automatically
- Expanded example app with search/heatmap demo

## 0.1.0

- Initial release with province/district maps, tap/hover, markers, and color overrides
