import 'package:flutter/widgets.dart';

/// All the visual knobs for [NepalMap]. Every field has a sensible greyscale
/// default matching the "greyish, separated by province borders" look, but
/// every color is overridable.
@immutable
class NepalMapStyle {
  const NepalMapStyle({
    this.defaultFillColor = const Color(0xFFB8BCC4),
    this.hoverFillColor = const Color(0xFF9AA0AC),
    this.selectedFillColor = const Color(0xFF4C6FFF),
    this.borderColor = const Color(0xFF6B7280),
    this.selectedBorderColor = const Color(0xFFFFFFFF),
    this.borderWidth = 0.8,
    this.selectedBorderWidth = 1.6,
    this.provinceBorderWidth = 1.4,
    this.labelTextStyle = const TextStyle(
      fontSize: 11,
      color: Color(0xFF1F2937),
      fontWeight: FontWeight.w600,
    ),
    this.hoverLabelTextStyle = const TextStyle(
      fontSize: 12,
      color: Color(0xFFFFFFFF),
      fontWeight: FontWeight.w600,
    ),
    this.hoverLabelBackground = const Color(0xE6111827),
    this.markerColor = const Color(0xFFEF4444),
    this.animationDuration = const Duration(milliseconds: 150),
  });

  /// Fill color for a region with no explicit override, in its resting
  /// (non-hovered, non-selected) state.
  final Color defaultFillColor;

  /// Fill color while the pointer hovers a region (desktop/web).
  final Color hoverFillColor;

  /// Fill color for a selected / highlighted region.
  final Color selectedFillColor;

  /// Border stroke color between regions.
  final Color borderColor;

  /// Border stroke color for a selected region's outline.
  final Color selectedBorderColor;

  final double borderWidth;
  final double selectedBorderWidth;

  /// Stroke width used for province outlines in [MapLevel.province] mode.
  final double provinceBorderWidth;

  /// Text style for always-on labels (if enabled).
  final TextStyle labelTextStyle;

  /// Text style for the hover tooltip label.
  final TextStyle hoverLabelTextStyle;

  final Color hoverLabelBackground;

  /// Default marker/pin color if a [NepalMapMarker] doesn't specify one.
  final Color markerColor;

  /// Duration used for fill-color transitions on hover/select.
  final Duration animationDuration;

  NepalMapStyle copyWith({
    Color? defaultFillColor,
    Color? hoverFillColor,
    Color? selectedFillColor,
    Color? borderColor,
    Color? selectedBorderColor,
    double? borderWidth,
    double? selectedBorderWidth,
    double? provinceBorderWidth,
    TextStyle? labelTextStyle,
    TextStyle? hoverLabelTextStyle,
    Color? hoverLabelBackground,
    Color? markerColor,
    Duration? animationDuration,
  }) {
    return NepalMapStyle(
      defaultFillColor: defaultFillColor ?? this.defaultFillColor,
      hoverFillColor: hoverFillColor ?? this.hoverFillColor,
      selectedFillColor: selectedFillColor ?? this.selectedFillColor,
      borderColor: borderColor ?? this.borderColor,
      selectedBorderColor: selectedBorderColor ?? this.selectedBorderColor,
      borderWidth: borderWidth ?? this.borderWidth,
      selectedBorderWidth: selectedBorderWidth ?? this.selectedBorderWidth,
      provinceBorderWidth: provinceBorderWidth ?? this.provinceBorderWidth,
      labelTextStyle: labelTextStyle ?? this.labelTextStyle,
      hoverLabelTextStyle: hoverLabelTextStyle ?? this.hoverLabelTextStyle,
      hoverLabelBackground: hoverLabelBackground ?? this.hoverLabelBackground,
      markerColor: markerColor ?? this.markerColor,
      animationDuration: animationDuration ?? this.animationDuration,
    );
  }
}
