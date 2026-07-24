## 0.1.0

- Initial release.
- Province (7) and district (77) level rendering, geometry extracted from
  source SVG artwork.
- Tap selection, hover tooltips, markers/pins, per-region and global color
  customization via `NepalMapStyle`.
- Runtime province outlines computed as the union of member districts, so
  correcting `provinceId` via `NepalMapController.applyNameOverrides`
  automatically fixes province shapes too.
- District names ship as placeholders (`District 1`..`District 77`);
  `provinceId` assignment is a best-effort heuristic. See README
  "Correcting district names".
