import 'package:flutter/material.dart';
import '../controller/nepal_map_controller.dart';
import '../data/nepal_geo_data.dart';
import '../enums.dart';
import '../models/nepal_map_style.dart';
import '../utils/geometry.dart';

/// Paints districts or provinces, hover/selection states, borders, labels, markers.
class NepalMapPainter extends CustomPainter {
  NepalMapPainter({
    required this.controller,
    required this.style,
    required this.showLabels,
    required this.showMarkers,
    this.selectionT = 1.0,
    this.hoverT = 1.0,
  }) : super(repaint: controller);

  final NepalMapController controller;
  final NepalMapStyle style;
  final bool showLabels;
  final bool showMarkers;

  /// Animated blend for selection (`0` = resting, `1` = fully selected).
  final double selectionT;

  /// Animated blend for hover (`0` = resting, `1` = fully hovered).
  final double hoverT;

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
      ..color = style.provinceBorderColor;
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
    if (controller.isDisabled(id)) return style.disabledFillColor;

    final override = controller.colorOf(id);
    if (override != null && controller.isHeatmapActive) return override;
    if (override != null && !controller.isSelected(id) && controller.hoveredId != id) {
      return override;
    }

    final base = controller.baseFillColor(id, style);
    var color = base;

    if (controller.isSelected(id)) {
      color = Color.lerp(base, style.selectedFillColor, selectionT) ?? base;
    } else if (controller.hoveredId == id) {
      color = Color.lerp(base, style.hoverFillColor, hoverT) ?? base;
    } else if (override != null) {
      color = override;
    }

    return color;
  }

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

      final shadow = Paint()..color = const Color(0x40000000);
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
        oldDelegate.showMarkers != showMarkers ||
        oldDelegate.selectionT != selectionT ||
        oldDelegate.hoverT != hoverT;
  }
}
