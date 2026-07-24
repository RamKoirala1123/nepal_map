import 'dart:ui';
import 'package:flutter/material.dart';

/// Interpolate between [low] and [high] using [t] in `0..1`.
Color lerpHeatmapColor(Color low, Color high, double t) {
  return Color.lerp(low, high, t.clamp(0.0, 1.0)) ?? low;
}

/// Maps a numeric [value] in `[min, max]` to a heatmap color.
Color heatmapColorFor({
  required double value,
  required double min,
  required double max,
  Color low = const Color(0xFFE5E7EB),
  Color high = const Color(0xFF1D4ED8),
}) {
  if (max <= min) return low;
  final t = (value - min) / (max - min);
  return lerpHeatmapColor(low, high, t);
}

/// Normalizes [values] to `0..1` for choropleth coloring.
Map<String, double> normalizeValues(Map<String, double> values) {
  if (values.isEmpty) return {};
  final min = values.values.reduce((a, b) => a < b ? a : b);
  final max = values.values.reduce((a, b) => a > b ? a : b);
  if (max <= min) {
    return {for (final e in values.entries) e.key: 0.5};
  }
  return {
    for (final e in values.entries)
      e.key: (e.value - min) / (max - min),
  };
}
