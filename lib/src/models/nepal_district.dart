import 'dart:ui';

/// A single administrative district polygon on the Nepal map.
///
/// Geometry (`points`) comes from the bundled source artwork and is
/// geographically accurate. `name` and `provinceId`, however, are
/// **best-effort placeholders** — see the package README section
/// "Correcting district names" for how to override them safely.
class NepalDistrict {
  const NepalDistrict({
    required this.id,
    required this.name,
    required this.provinceId,
    required this.points,
    this.nameNe,
  });

  /// Stable identifier, e.g. `district_1`. Never changes between package
  /// versions, so it's safe to use as a map/database key.
  final String id;

  /// Display name in English. Defaults to a placeholder like `District 1`
  /// unless overridden (see [NepalDistrict.copyWith] / name overrides).
  final String name;

  /// Optional Nepali display name.
  final String? nameNe;

  /// The [NepalProvince.id] this district belongs to.
  final String provinceId;

  /// Polygon outline in the map's local coordinate space
  /// (`0..kNepalMapWidth`, `0..kNepalMapHeight`).
  final List<Offset> points;

  NepalDistrict copyWith({
    String? name,
    String? nameNe,
    String? provinceId,
  }) {
    return NepalDistrict(
      id: id,
      name: name ?? this.name,
      nameNe: nameNe ?? this.nameNe,
      provinceId: provinceId ?? this.provinceId,
      points: points,
    );
  }

  /// Centroid of the polygon (simple average of vertices). Good enough for
  /// label placement and marker anchoring; not a true area-weighted centroid.
  Offset get centroid {
    double x = 0, y = 0;
    for (final p in points) {
      x += p.dx;
      y += p.dy;
    }
    return Offset(x / points.length, y / points.length);
  }

  Rect get bounds {
    double minX = double.infinity, minY = double.infinity;
    double maxX = -double.infinity, maxY = -double.infinity;
    for (final p in points) {
      if (p.dx < minX) minX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy > maxY) maxY = p.dy;
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  @override
  bool operator ==(Object other) => other is NepalDistrict && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'NepalDistrict($id, $name, province: $provinceId)';
}
