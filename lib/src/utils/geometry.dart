import 'dart:ui';

/// Ray-casting point-in-polygon test. Used as a fast pre-filter / fallback
/// for hit-testing; the painter primarily relies on `Path.contains` but this
/// is kept for callers who only have raw point lists (e.g. tests).
bool pointInPolygon(Offset point, List<Offset> polygon) {
  bool inside = false;
  final n = polygon.length;
  for (int i = 0, j = n - 1; i < n; j = i++) {
    final pi = polygon[i];
    final pj = polygon[j];
    final intersects = ((pi.dy > point.dy) != (pj.dy > point.dy)) &&
        (point.dx <
            (pj.dx - pi.dx) * (point.dy - pi.dy) / (pj.dy - pi.dy) + pi.dx);
    if (intersects) inside = !inside;
  }
  return inside;
}

/// Builds a closed [Path] from a polygon's vertex list.
Path pathFromPoints(List<Offset> points) {
  final path = Path();
  if (points.isEmpty) return path;
  path.moveTo(points.first.dx, points.first.dy);
  for (final p in points.skip(1)) {
    path.lineTo(p.dx, p.dy);
  }
  path.close();
  return path;
}

/// The "fit contain" scale + centering offset used to draw the fixed-size
/// map artwork into an arbitrary [size]. Shared by the painter (to
/// transform the canvas) and the widget (to invert pointer coordinates for
/// hit-testing), so they can never drift out of sync.
class MapFitTransform {
  const MapFitTransform(this.scale, this.dx, this.dy);
  final double scale;
  final double dx;
  final double dy;

  /// Converts a point in the widget's local coordinate space into
  /// map-artwork coordinate space (i.e. the inverse of the canvas
  /// translate+scale applied during painting).
  Offset toMapSpace(Offset localPoint) {
    return Offset(
      (localPoint.dx - dx) / scale,
      (localPoint.dy - dy) / scale,
    );
  }
}

MapFitTransform computeFitTransform(
  Size size,
  double artworkWidth,
  double artworkHeight,
) {
  final sx = size.width / artworkWidth;
  final sy = size.height / artworkHeight;
  final scale = sx < sy ? sx : sy;
  final dx = (size.width - artworkWidth * scale) / 2;
  final dy = (size.height - artworkHeight * scale) / 2;
  return MapFitTransform(scale, dx, dy);
}
