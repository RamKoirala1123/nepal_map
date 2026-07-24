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
/// Supports district/province rendering, tap & hover, zoom/pan, heatmaps,
/// search focus, markers, and full styling via [NepalMapController].
class NepalMap extends StatefulWidget {
  const NepalMap({
    super.key,
    this.controller,
    this.level,
    this.style = const NepalMapStyle(),
    this.showLabels = false,
    this.showMarkers = true,
    this.showHoverTooltip = true,
    this.enableZoomPan = true,
    this.enableSelection = true,
    this.minScale = 0.6,
    this.maxScale = 6.0,
    this.onTap,
    this.onHover,
    this.onMarkerTap,
    this.tooltipBuilder,
  });

  final NepalMapController? controller;
  final MapLevel? level;
  final NepalMapStyle style;
  final bool showLabels;
  final bool showMarkers;
  final bool showHoverTooltip;
  final bool enableZoomPan;
  final bool enableSelection;
  final double minScale;
  final double maxScale;

  final void Function(String regionId, MapLevel level)? onTap;
  final void Function(String? regionId)? onHover;
  final void Function(NepalMapMarker marker)? onMarkerTap;

  /// Override the default hover tooltip. Receives region id and display name.
  final Widget Function(BuildContext context, String regionId, String label)?
      tooltipBuilder;

  @override
  State<NepalMap> createState() => _NepalMapState();
}

class _NepalMapState extends State<NepalMap> with TickerProviderStateMixin {
  late NepalMapController _controller;
  bool _ownsController = false;
  Offset? _hoverLocalPos;
  late TransformationController _transformController;
  late AnimationController _hoverAnim;
  late AnimationController _selectAnim;
  Rect? _lastFocusBounds;
  Size? _lastViewport;

  @override
  void initState() {
    super.initState();
    _transformController = TransformationController();
    _hoverAnim = AnimationController(
      vsync: this,
      duration: widget.style.hoverAnimationDuration,
    );
    _selectAnim = AnimationController(
      vsync: this,
      duration: widget.style.animationDuration,
    );
    if (widget.controller != null) {
      _controller = widget.controller!;
    } else {
      _controller = NepalMapController();
      _ownsController = true;
    }
    if (widget.level != null) _controller.level = widget.level!;
    _controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    _selectAnim.forward(from: 0);
    final focus = _controller.pendingFocusBounds;
    if (focus != null &&
        _lastViewport != null &&
        focus != _lastFocusBounds) {
      _lastFocusBounds = focus;
      _animateToBounds(focus, _lastViewport!);
    }
  }

  void _animateToBounds(Rect mapBounds, Size viewport) {
    final fit = computeFitTransform(
      viewport,
      kNepalMapWidth,
      kNepalMapHeight,
    );
    final tl = fit.toLocalSpace(mapBounds.topLeft);
    final br = fit.toLocalSpace(mapBounds.bottomRight);
    final localRect = Rect.fromPoints(tl, br);
    if (localRect.isEmpty) return;

    const pad = 32.0;
    final scaleX = (viewport.width - pad * 2) / localRect.width;
    final scaleY = (viewport.height - pad * 2) / localRect.height;
    final zoom = scaleX < scaleY ? scaleX : scaleY;
    final scale = zoom.clamp(widget.minScale, widget.maxScale);

    final cx = localRect.center.dx;
    final cy = localRect.center.dy;

    _transformController.value = Matrix4.identity()
      ..translate(viewport.width / 2, viewport.height / 2)
      ..scale(scale)
      ..translate(-cx, -cy);
  }

  @override
  void didUpdateWidget(covariant NepalMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != null && widget.controller != oldWidget.controller) {
      oldWidget.controller?.removeListener(_onControllerChanged);
      if (_ownsController) _controller.dispose();
      _controller = widget.controller!;
      _ownsController = false;
      _controller.addListener(_onControllerChanged);
    }
    if (widget.level != null) _controller.level = widget.level!;
    _hoverAnim.duration = widget.style.hoverAnimationDuration;
    _selectAnim.duration = widget.style.animationDuration;
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    if (_ownsController) _controller.dispose();
    _transformController.dispose();
    _hoverAnim.dispose();
    _selectAnim.dispose();
    super.dispose();
  }

  Offset _toMapPoint(Offset localPoint, Size size) {
    final fit = computeFitTransform(size, kNepalMapWidth, kNepalMapHeight);
    Offset p = localPoint;
    if (widget.enableZoomPan) {
      final inverted = Matrix4.inverted(_transformController.value);
      p = MatrixUtils.transformPoint(inverted, localPoint);
    }
    return fit.toMapSpace(p);
  }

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
        if (_controller.isDisabled(d.id)) continue;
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
    final fit = computeFitTransform(size, kNepalMapWidth, kNepalMapHeight);
    final mapPoint = _toMapPoint(details.localPosition, size);
    final hit = _hitTest(mapPoint, fit.scale);
    if (hit.marker != null) {
      widget.onMarkerTap?.call(hit.marker!);
      return;
    }
    if (hit.regionId != null) {
      if (widget.enableSelection) {
        _controller.select(hit.regionId!, source: SelectionSource.tap);
      }
      widget.onTap?.call(hit.regionId!, _controller.level);
    }
  }

  void _handleHover(PointerHoverEvent event, Size size) {
    final fit = computeFitTransform(size, kNepalMapWidth, kNepalMapHeight);
    final mapPoint = _toMapPoint(event.localPosition, size);
    final hit = _hitTest(mapPoint, fit.scale);
    setState(() => _hoverLocalPos = event.localPosition);
    if (_controller.hoveredId != hit.regionId) {
      _controller.hoveredId = hit.regionId;
      if (hit.regionId != null) {
        _hoverAnim.forward(from: 0);
      } else {
        _hoverAnim.reverse();
      }
      widget.onHover?.call(hit.regionId);
    }
  }

  void _handleExit(PointerExitEvent event) {
    setState(() => _hoverLocalPos = null);
    if (_controller.hoveredId != null) {
      _controller.hoveredId = null;
      _hoverAnim.reverse();
      widget.onHover?.call(null);
    }
  }

  void _resetView() {
    _transformController.value = Matrix4.identity();
    _lastFocusBounds = null;
  }

  String? _regionLabel(String? id) {
    if (id == null) return null;
    if (_controller.level == MapLevel.district) {
      return _controller.district(id)?.name;
    }
    return _controller.province(id)?.name;
  }

  Widget _buildMapContent(Size size) {
    return AnimatedBuilder(
      animation: Listenable.merge([_controller, _hoverAnim, _selectAnim]),
      builder: (context, _) {
        final hoveredId = _controller.hoveredId;
        final label = _regionLabel(hoveredId);
        return Semantics(
          label: 'Interactive map of Nepal',
          hint: 'Tap a region to select it. Use pinch or scroll to zoom.',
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
                        hoverT: _hoverAnim.value,
                        selectionT: _selectAnim.value,
                      ),
                    ),
                  ),
                  if (widget.showHoverTooltip &&
                      label != null &&
                      hoveredId != null &&
                      _hoverLocalPos != null)
                    Positioned(
                      left: _hoverLocalPos!.dx + 12,
                      top: _hoverLocalPos!.dy - 12,
                      child: IgnorePointer(
                        child: widget.tooltipBuilder?.call(
                              context,
                              hoveredId,
                              label,
                            ) ??
                            _HoverTooltip(text: label, style: widget.style),
                      ),
                    ),
                  if (widget.enableZoomPan)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: _ZoomControls(onReset: _resetView),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(
          constraints.maxWidth.isFinite ? constraints.maxWidth : kNepalMapWidth,
          constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : kNepalMapHeight,
        );
        _lastViewport = size;

        Widget map = SizedBox(
          width: size.width,
          height: size.height,
          child: _buildMapContent(size),
        );

        if (widget.enableZoomPan) {
          map = InteractiveViewer(
            transformationController: _transformController,
            minScale: widget.minScale,
            maxScale: widget.maxScale,
            boundaryMargin: const EdgeInsets.all(48),
            clipBehavior: Clip.none,
            child: map,
          );
        }

        return map;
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
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: style.hoverLabelBackground,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(text, style: style.hoverLabelTextStyle),
      ),
    );
  }
}

class _ZoomControls extends StatelessWidget {
  const _ZoomControls({required this.onReset});
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 2,
      borderRadius: BorderRadius.circular(8),
      color: Colors.white.withValues(alpha: 0.92),
      child: IconButton(
        tooltip: 'Reset map view',
        icon: const Icon(Icons.fit_screen, size: 20),
        onPressed: onReset,
      ),
    );
  }
}
