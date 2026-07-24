import 'dart:ui';

/// One of Nepal's 7 federal provinces.
///
/// Unlike [NepalDistrict], province geometry is *not* stored as static
/// data — it's computed at runtime as the union of its member districts'
/// polygons (see `NepalMapController._provincePath`). This means if you
/// correct a district's `provinceId`, the province outline updates
/// automatically with no regeneration step.
class NepalProvince {
  const NepalProvince({
    required this.id,
    required this.name,
    required this.labelAnchor,
    this.nameNe,
  });

  /// Stable identifier, e.g. `bagmati`.
  final String id;

  /// Display name in English, e.g. `Bagmati Province`.
  final String name;

  /// Display name in Nepali.
  final String? nameNe;

  /// A point (in map-local coordinates) suitable for placing a text label
  /// for this province, taken from the source artwork's own label position.
  final Offset labelAnchor;

  @override
  bool operator ==(Object other) => other is NepalProvince && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'NepalProvince($id, $name)';
}
