import 'package:flutter/material.dart';
import '../controller/nepal_map_controller.dart';
import '../data/nepal_geo_data.dart';
import '../enums.dart';
import '../models/nepal_map_style.dart';
import '../utils/geometry.dart';

/// Paints districts or provinces (per `controller.level`), region fills for
/// default/hover/selected states, borders, optional always-on name labels,
/// and marker pins.
class NepalMapPainter extends CustomPainter {
  NepalMapPainter({
    required this.controller,
    required this.style,
    required this.showLabels,
    required this.showMarkers,
  }) : super(repaint: controller);

  final NepalMapController controller;
  final NepalMapStyle style;
  final bool showLabels;
  final bool showMarkers;

  @override
  void paint(Canvas canvas, Size size) {
    final t = computeFitTransform(size, kNepalMapWidth, kNepalMapHeight);
    canvas.save();
    canvas.translate(t.dx, t.dy);
    canvas.scale(t.scale, t.scale);

    if (controller.level == MapLevel.district) {
      _paintDistricts(canvas, t.scale);
    } else {
      _paintProvinces(canvas, t.scale);
    }

    if (showMarkers) _paintMarkers(canvas, t.scale);

    canvas.restore();
  }

  void _paintDistricts(Canvas canvas, double scale) {
    final fill = Paint()..style = PaintingStyle.fill;
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = style.borderWidth / scale
      ..color = style.borderColor;
    final selectedBorder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = style.selectedBorderWidth / scale
      ..color = style.selectedBorderColor;

    for (final d in controller.districts) {
      final path = controller.districtPath(d.id);
      fill.color = _fillColorFor(d.id);
      canvas.drawPath(path, fill);
      canvas.drawPath(
        path,
        controller.isSelected(d.id) ? selectedBorder : border,
      );
    }

    if (showLabels) {
      for (final d in controller.districts) {
        _drawLabel(canvas, d.centroid, d.name, style.labelTextStyle, scale);
      }
    }
  }

  void _paintProvinces(Canvas canvas, double scale) {
    final fill = Paint()..style = PaintingStyle.fill;
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = style.provinceBorderWidth / scale
      ..color = style.borderColor;
    final selectedBorder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = style.selectedBorderWidth / scale
      ..color = style.selectedBorderColor;

    for (final p in controller.provinces) {
      final path = controller.provincePath(p.id);
      fill.color = _fillColorFor(p.id);
      canvas.drawPath(path, fill);
      canvas.drawPath(
        path,
        controller.isSelected(p.id) ? selectedBorder : border,
      );
    }

    if (showLabels) {
      for (final p in controller.provinces) {
        _drawLabel(canvas, p.labelAnchor, p.name, style.labelTextStyle, scale);
      }
    }
  }

  Color _fillColorFor(String id) {
    final override = controller.colorOf(id);
    if (override != null) return override;
    if (controller.isSelected(id)) return style.selectedFillColor;
    if (controller.hoveredId == id) return style.hoverFillColor;
    return style.defaultFillColor;
  }

  /// Draws [text] centered at [at] (in map-local/canvas-scaled space) at a
  /// constant on-screen size, by locally un-doing the ambient canvas
  /// `scale` for just this text run.
  void _drawLabel(
    Canvas canvas,
    Offset at,
    String text,
    TextStyle ts,
    double scale,
  ) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: ts),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(1 / scale, 1 / scale);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  void _paintMarkers(Canvas canvas, double scale) {
    for (final m in controller.markers) {
      final pos = controller.markerPosition(m);
      final color = m.color ?? style.markerColor;
      final r = m.size / 2 / scale;

      // ignore: deprecated_member_use
      final shadow = Paint()..color = Colors.black.withOpacity(0.25);
      canvas.drawCircle(pos + Offset(0, r * 0.15), r * 1.05, shadow);

      final pin = Paint()..color = color;
      canvas.drawCircle(pos, r, pin);
      final ring = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 / scale;
      canvas.drawCircle(pos, r, ring);

      final iconPainter = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(m.icon.codePoint),
          style: TextStyle(
            fontSize: m.size * 0.55,
            fontFamily: m.icon.fontFamily,
            package: m.icon.fontPackage,
            color: Colors.white,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      // pos is translated while the canvas is still at the ambient map
      // scale; scaling by 1/scale afterwards makes everything drawn from
      // here on out 1:1 screen pixels, so iconPainter's own width/height
      // (already in screen px) need no further scale correction.
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.scale(1 / scale, 1 / scale);
      iconPainter.paint(
        canvas,
        Offset(-iconPainter.width / 2, -iconPainter.height / 2),
      );
      canvas.restore();

      if (m.label != null) {
        _drawLabel(
          canvas,
          pos - Offset(0, r + 8 / scale),
          m.label!,
          style.hoverLabelTextStyle.copyWith(color: Colors.black87),
          scale,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant NepalMapPainter oldDelegate) {
    return oldDelegate.style != style ||
        oldDelegate.showLabels != showLabels ||
        oldDelegate.showMarkers != showMarkers;
  }
}
