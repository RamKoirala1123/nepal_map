import 'package:flutter/widgets.dart';

/// Default province palette — subtle grey shades for district-mode maps.
const Map<String, Color> kDefaultProvinceColors = {
  'koshi': Color(0xFFB8BCC4),
  'madhesh': Color(0xFFADB2BC),
  'bagmati': Color(0xFFC2C6CE),
  'gandaki': Color(0xFFA8ADB8),
  'lumbini': Color(0xFFB0B5BF),
  'karnali': Color(0xFF9DA3AE),
  'sudurpashchim': Color(0xFFA5ABB6),
};

/// All the visual knobs for [NepalMap]. Every field has a sensible greyscale
/// default matching the "greyish, separated by province borders" look, but
/// every color is overridable.
@immutable
class NepalMapStyle {
  const NepalMapStyle({
    this.defaultFillColor = const Color(0xFFB8BCC4),
    this.hoverFillColor = const Color(0xFF9AA0AC),
    this.selectedFillColor = const Color(0xFF4C6FFF),
    this.disabledFillColor = const Color(0xFFD1D5DB),
    this.borderColor = const Color(0xFFFFFFFF),
    this.provinceBorderColor = const Color(0xFF6B7280),
    this.selectedBorderColor = const Color(0xFFFFFFFF),
    this.borderWidth = 0.8,
    this.selectedBorderWidth = 1.6,
    this.provinceBorderWidth = 1.4,
    this.interProvinceBorderWidth = 2.0,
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
    this.heatmapLowColor = const Color(0xFFE5E7EB),
    this.heatmapHighColor = const Color(0xFF1D4ED8),
    this.provinceColors = kDefaultProvinceColors,
    this.animationDuration = const Duration(milliseconds: 180),
    this.hoverAnimationDuration = const Duration(milliseconds: 120),
  });

  final Color defaultFillColor;
  final Color hoverFillColor;
  final Color selectedFillColor;
  final Color disabledFillColor;
  final Color borderColor;
  final Color provinceBorderColor;
  final Color selectedBorderColor;
  final double borderWidth;
  final double selectedBorderWidth;
  final double provinceBorderWidth;

  /// Extra stroke width for borders shared by districts in different provinces.
  final double interProvinceBorderWidth;

  final TextStyle labelTextStyle;
  final TextStyle hoverLabelTextStyle;
  final Color hoverLabelBackground;
  final Color markerColor;
  final Color heatmapLowColor;
  final Color heatmapHighColor;

  /// Base fill per province when [DistrictColorMode.byProvince] is active.
  final Map<String, Color> provinceColors;
  final Duration animationDuration;
  final Duration hoverAnimationDuration;

  NepalMapStyle copyWith({
    Color? defaultFillColor,
    Color? hoverFillColor,
    Color? selectedFillColor,
    Color? disabledFillColor,
    Color? borderColor,
    Color? provinceBorderColor,
    Color? selectedBorderColor,
    double? borderWidth,
    double? selectedBorderWidth,
    double? provinceBorderWidth,
    double? interProvinceBorderWidth,
    TextStyle? labelTextStyle,
    TextStyle? hoverLabelTextStyle,
    Color? hoverLabelBackground,
    Color? markerColor,
    Color? heatmapLowColor,
    Color? heatmapHighColor,
    Map<String, Color>? provinceColors,
    Duration? animationDuration,
    Duration? hoverAnimationDuration,
  }) {
    return NepalMapStyle(
      defaultFillColor: defaultFillColor ?? this.defaultFillColor,
      hoverFillColor: hoverFillColor ?? this.hoverFillColor,
      selectedFillColor: selectedFillColor ?? this.selectedFillColor,
      disabledFillColor: disabledFillColor ?? this.disabledFillColor,
      borderColor: borderColor ?? this.borderColor,
      provinceBorderColor: provinceBorderColor ?? this.provinceBorderColor,
      selectedBorderColor: selectedBorderColor ?? this.selectedBorderColor,
      borderWidth: borderWidth ?? this.borderWidth,
      selectedBorderWidth: selectedBorderWidth ?? this.selectedBorderWidth,
      provinceBorderWidth: provinceBorderWidth ?? this.provinceBorderWidth,
      interProvinceBorderWidth:
          interProvinceBorderWidth ?? this.interProvinceBorderWidth,
      labelTextStyle: labelTextStyle ?? this.labelTextStyle,
      hoverLabelTextStyle: hoverLabelTextStyle ?? this.hoverLabelTextStyle,
      hoverLabelBackground: hoverLabelBackground ?? this.hoverLabelBackground,
      markerColor: markerColor ?? this.markerColor,
      heatmapLowColor: heatmapLowColor ?? this.heatmapLowColor,
      heatmapHighColor: heatmapHighColor ?? this.heatmapHighColor,
      provinceColors: provinceColors ?? this.provinceColors,
      animationDuration: animationDuration ?? this.animationDuration,
      hoverAnimationDuration: hoverAnimationDuration ?? this.hoverAnimationDuration,
    );
  }
}
