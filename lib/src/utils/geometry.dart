import 'dart:ui';

/// Ray-casting point-in-polygon test.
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

/// Fit-contain transform for drawing map artwork into [size].
class MapFitTransform {
  const MapFitTransform(this.scale, this.dx, this.dy);
  final double scale;
  final double dx;
  final double dy;

  Offset toMapSpace(Offset localPoint) {
    return Offset(
      (localPoint.dx - dx) / scale,
      (localPoint.dy - dy) / scale,
    );
  }

  Offset toLocalSpace(Offset mapPoint) {
    return Offset(
      mapPoint.dx * scale + dx,
      mapPoint.dy * scale + dy,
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
