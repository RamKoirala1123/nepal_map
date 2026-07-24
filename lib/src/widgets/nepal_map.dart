import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../controller/nepal_map_controller.dart';
import '../data/nepal_geo_data.dart';
import '../enums.dart';
import '../models/nepal_district.dart';
import '../models/nepal_map_marker.dart';
import '../models/nepal_map_style.dart';
import '../painter/nepal_map_painter.dart';
import '../utils/geometry.dart';

/// An interactive, customizable map of Nepal.
///
/// ```dart
/// NepalMap(
///   controller: myController, // optional, or one is created for you
///   level: MapLevel.province,
///   onTap: (id, level) => print('tapped $id'),
///   onHover: (id) => print('hovering $id'),
/// )
/// ```
///
/// Use [NepalMapController] to drive selection, hover, per-region colors,
/// markers, and district-name corrections imperatively.
class NepalMap extends StatefulWidget {
  const NepalMap({
    super.key,
    this.controller,
    this.level,
    this.style = const NepalMapStyle(),
    this.showLabels = false,
    this.showMarkers = true,
    this.showHoverTooltip = true,
    this.onTap,
    this.onHover,
    this.onMarkerTap,
    this.enableSelection = true,
  });

  /// Optional external controller. If omitted, the widget creates and owns
  /// one internally.
  final NepalMapController? controller;

  /// Which region layer to render. If null, uses `controller.level`
  /// (defaults to [MapLevel.province]).
  final MapLevel? level;

  final NepalMapStyle style;

  /// Draw each region's name directly on the map.
  final bool showLabels;

  /// Draw pins from `controller.markers`.
  final bool showMarkers;

  /// Show a floating name tooltip near the pointer on hover
  /// (desktop/web/stylus only — there is no hover on touch).
  final bool showHoverTooltip;

  /// Called when a region is tapped, with its id and the active level.
  final void Function(String regionId, MapLevel level)? onTap;

  /// Called as the pointer moves over regions (desktop/web). Called with
  /// `null` when the pointer leaves the map.
  final void Function(String? regionId)? onHover;

  /// Called when a marker/pin is tapped.
  final void Function(NepalMapMarker marker)? onMarkerTap;

  /// If true (default), tapping a region also updates `controller.selectedIds`
  /// and repaints it in `selectedFillColor`. Set false if you want to
  /// handle taps entirely yourself (e.g. show a bottom sheet without
  /// visually "selecting" the region).
  final bool enableSelection;

  @override
  State<NepalMap> createState() => _NepalMapState();
}

class _NepalMapState extends State<NepalMap> {
  late NepalMapController _controller;
  bool _ownsController = false;
  Offset? _hoverLocalPos;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
    } else {
      _controller = NepalMapController();
      _ownsController = true;
    }
    if (widget.level != null) {
      _controller.level = widget.level!;
    }
  }

  @override
  void didUpdateWidget(covariant NepalMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != null && widget.controller != oldWidget.controller) {
      if (_ownsController) _controller.dispose();
      _controller = widget.controller!;
      _ownsController = false;
    }
    if (widget.level != null) {
      _controller.level = widget.level!;
    }
  }

  @override
  void dispose() {
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  /// Returns the id of the marker at [mapPoint], if any, within its tap
  /// radius; otherwise the id of the district/province polygon containing
  /// [mapPoint], if any.
  ({String? regionId, NepalMapMarker? marker}) _hitTest(
    Offset mapPoint,
    double scale,
  ) {
    for (final m in _controller.markers.reversed) {
      final pos = _controller.markerPosition(m);
      final r = (m.size / 2 / scale) + 4 / scale;
      if ((pos - mapPoint).distance <= r) {
        return (regionId: null, marker: m);
      }
    }
    if (_controller.level == MapLevel.district) {
      for (final NepalDistrict d in _controller.districts) {
        if (_controller.districtPath(d.id).contains(mapPoint)) {
          return (regionId: d.id, marker: null);
        }
      }
    } else {
      for (final p in _controller.provinces) {
        if (_controller.provincePath(p.id).contains(mapPoint)) {
          return (regionId: p.id, marker: null);
        }
      }
    }
    return (regionId: null, marker: null);
  }

  void _handleTapUp(TapUpDetails details, Size size) {
    final t = computeFitTransform(size, kNepalMapWidth, kNepalMapHeight);
    final mapPoint = t.toMapSpace(details.localPosition);
    final hit = _hitTest(mapPoint, t.scale);
    if (hit.marker != null) {
      widget.onMarkerTap?.call(hit.marker!);
      return;
    }
    if (hit.regionId != null) {
      if (widget.enableSelection) _controller.select(hit.regionId!);
      widget.onTap?.call(hit.regionId!, _controller.level);
    }
  }

  void _handleHover(PointerHoverEvent event, Size size) {
    final t = computeFitTransform(size, kNepalMapWidth, kNepalMapHeight);
    final mapPoint = t.toMapSpace(event.localPosition);
    final hit = _hitTest(mapPoint, t.scale);
    setState(() => _hoverLocalPos = event.localPosition);
    if (_controller.hoveredId != hit.regionId) {
      _controller.hoveredId = hit.regionId;
      widget.onHover?.call(hit.regionId);
    }
  }

  void _handleExit(PointerExitEvent event) {
    setState(() => _hoverLocalPos = null);
    if (_controller.hoveredId != null) {
      _controller.hoveredId = null;
      widget.onHover?.call(null);
    }
  }

  String? _hoveredLabel() {
    final id = _controller.hoveredId;
    if (id == null) return null;
    if (_controller.level == MapLevel.district) {
      return _controller.district(id)?.name;
    }
    return _controller.province(id)?.name;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(
              constraints.maxWidth.isFinite ? constraints.maxWidth : kNepalMapWidth,
              constraints.maxHeight.isFinite
                  ? constraints.maxHeight
                  : kNepalMapWidth * kNepalMapHeight / kNepalMapWidth,
            );
            final label = _hoveredLabel();
            return SizedBox(
              width: size.width,
              height: size.height,
              child: MouseRegion(
                onHover: (e) => _handleHover(e, size),
                onExit: _handleExit,
                child: GestureDetector(
                  onTapUp: (d) => _handleTapUp(d, size),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: NepalMapPainter(
                            controller: _controller,
                            style: widget.style,
                            showLabels: widget.showLabels,
                            showMarkers: widget.showMarkers,
                          ),
                        ),
                      ),
                      if (widget.showHoverTooltip &&
                          label != null &&
                          _hoverLocalPos != null)
                        Positioned(
                          left: _hoverLocalPos!.dx + 12,
                          top: _hoverLocalPos!.dy - 12,
                          child: IgnorePointer(
                            child:
                                _HoverTooltip(text: label, style: widget.style),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _HoverTooltip extends StatelessWidget {
  const _HoverTooltip({required this.text, required this.style});
  final String text;
  final NepalMapStyle style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: style.hoverLabelBackground,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(text, style: style.hoverLabelTextStyle),
    );
  }
}
