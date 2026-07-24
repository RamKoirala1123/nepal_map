/// Which layer of regions the map renders and hit-tests against.
enum MapLevel {
  /// 7 provinces, each rendered as the geometric union of its districts.
  province,

  /// All 77 districts rendered individually.
  district,
}

/// What triggered a selection change, passed back in some callbacks so you
/// can distinguish a user tap from a programmatic `controller.select(...)`.
enum SelectionSource { tap, programmatic }
