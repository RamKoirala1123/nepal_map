/// Which layer of regions the map renders and hit-tests against.
enum MapLevel {
  /// 7 provinces, each rendered as the geometric union of its districts.
  province,

  /// All 77 districts rendered individually.
  district,
}

/// What triggered a selection change.
enum SelectionSource { tap, programmatic, search }

/// How multiple regions can be selected.
enum SelectionMode {
  /// Only one region at a time.
  single,

  /// Tap toggles regions in/out of the selection set.
  multiple,
}

/// Visual grouping strategy when rendering districts.
enum DistrictColorMode {
  /// Flat default fill for every district.
  flat,

  /// Subtle per-province shades (recommended default).
  byProvince,
}
