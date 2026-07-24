import 'dart:ui';
import 'package:flutter/foundation.dart';
import '../data/nepal_district_metadata.dart';
import '../data/nepal_geo_data.dart';
import '../enums.dart';
import '../models/district_data.dart';
import '../models/district_metadata.dart';
import '../models/nepal_district.dart';
import '../models/nepal_province.dart';
import '../models/nepal_map_marker.dart';
import '../models/nepal_map_style.dart';
import '../utils/color_utils.dart';
import '../utils/geometry.dart';

/// Central state holder for a [NepalMap]: selection, hover, colors, markers,
/// heatmaps, search, and custom district data.
class NepalMapController extends ChangeNotifier {
  NepalMapController({
    MapLevel level = MapLevel.district,
    SelectionMode selectionMode = SelectionMode.single,
    bool multiSelect = false,
    List<String> initialSelection = const [],
    List<NepalMapMarker> markers = const [],
    bool applyBundledMetadata = true,
    DistrictColorMode districtColorMode = DistrictColorMode.byProvince,
  })  : _level = level,
        _selectionMode = multiSelect ? SelectionMode.multiple : selectionMode,
        _districtColorMode = districtColorMode,
        _markers = List.of(markers) {
    _districtsById = {
      for (final d in kNepalDistricts) d.id: d,
    };
    _metadataById = Map.of(kNepalDistrictMetadataById);
    if (applyBundledMetadata) _applyBundledMetadata();
    _selected.addAll(initialSelection);
  }

  late Map<String, NepalDistrict> _districtsById;
  late Map<String, DistrictMetadata> _metadataById;
  final List<NepalProvince> provinces = List.unmodifiable(kNepalProvinces);

  List<NepalDistrict> get districts => List.unmodifiable(_districtsById.values);

  /// All bundled [DistrictMetadata] entries keyed by district id.
  Map<String, DistrictMetadata> get metadataById =>
      Map.unmodifiable(_metadataById);

  DistrictMetadata? metadata(String id) => _metadataById[id];

  DistrictMetadata? metadataBySlug(String slug) {
    for (final m in _metadataById.values) {
      if (m.slug == slug) return m;
    }
    return null;
  }

  NepalDistrict? district(String id) => _districtsById[id];

  /// Resolve a district by slug (`kathmandu`) or id (`district_24`).
  NepalDistrict? findDistrict(String slugOrId) {
    if (_districtsById.containsKey(slugOrId)) {
      return _districtsById[slugOrId];
    }
    final meta = metadataBySlug(slugOrId);
    return meta != null ? _districtsById[meta.id] : null;
  }

  NepalProvince? province(String id) {
    for (final p in provinces) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<NepalDistrict> districtsInProvince(String provinceId) =>
      _districtsById.values.where((d) => d.provinceId == provinceId).toList();

  // ---- Level / rendering mode ----------------------------------------------
  MapLevel _level;
  MapLevel get level => _level;
  set level(MapLevel value) {
    if (_level == value) return;
    _level = value;
    notifyListeners();
  }

  DistrictColorMode _districtColorMode;
  DistrictColorMode get districtColorMode => _districtColorMode;
  set districtColorMode(DistrictColorMode value) {
    if (_districtColorMode == value) return;
    _districtColorMode = value;
    notifyListeners();
  }

  // ---- Selection -----------------------------------------------------------
  SelectionMode _selectionMode;
  SelectionMode get selectionMode => _selectionMode;

  /// Convenience alias — `true` when [selectionMode] is [SelectionMode.multiple].
  bool get multiSelect => _selectionMode == SelectionMode.multiple;

  set selectionMode(SelectionMode value) {
    if (_selectionMode == value) return;
    _selectionMode = value;
    notifyListeners();
  }

  final Set<String> _selected = {};
  Set<String> get selectedIds => Set.unmodifiable(_selected);

  bool isSelected(String id) => _selected.contains(id);

  void select(String id, {SelectionSource source = SelectionSource.programmatic}) {
    if (_disabled.contains(id)) return;
    if (_selectionMode == SelectionMode.multiple) {
      if (!_selected.add(id)) _selected.remove(id);
    } else {
      _selected
        ..clear()
        ..add(id);
    }
    _lastSelectionSource = source;
    notifyListeners();
  }

  SelectionSource? _lastSelectionSource;
  SelectionSource? get lastSelectionSource => _lastSelectionSource;

  void selectAll(Iterable<String> ids) {
    _selected
      ..clear()
      ..addAll(ids.where((id) => !_disabled.contains(id)));
    _lastSelectionSource = SelectionSource.programmatic;
    notifyListeners();
  }

  void selectProvince(String provinceId) {
    selectAll(districtsInProvince(provinceId).map((d) => d.id));
  }

  void clearSelection() {
    if (_selected.isEmpty) return;
    _selected.clear();
    notifyListeners();
  }

  // ---- Disabled regions ----------------------------------------------------
  final Set<String> _disabled = {};
  Set<String> get disabledIds => Set.unmodifiable(_disabled);

  bool isDisabled(String id) => _disabled.contains(id);

  void setDisabled(Iterable<String> ids, {bool disabled = true}) {
    if (disabled) {
      _disabled.addAll(ids);
      _selected.removeAll(ids);
    } else {
      _disabled.removeAll(ids);
    }
    notifyListeners();
  }

  // ---- Hover ---------------------------------------------------------------
  String? _hoveredId;
  String? get hoveredId => _hoveredId;
  set hoveredId(String? value) {
    if (_hoveredId == value) return;
    _hoveredId = value;
    notifyListeners();
  }

  // ---- Per-region color overrides / heatmap --------------------------------
  final Map<String, Color> _colorOverrides = {};
  bool _heatmapActive = false;

  Color? colorOf(String id) => _colorOverrides[id];
  bool get isHeatmapActive => _heatmapActive;

  void setRegionColor(String id, Color color) {
    _heatmapActive = false;
    _colorOverrides[id] = color;
    notifyListeners();
  }

  void setRegionColors(Map<String, Color> colors) {
    _heatmapActive = false;
    _colorOverrides.addAll(colors);
    notifyListeners();
  }

  void clearRegionColor(String id) {
    if (_colorOverrides.remove(id) != null) notifyListeners();
  }

  void clearAllRegionColors() {
    if (_colorOverrides.isEmpty && !_heatmapActive) return;
    _colorOverrides.clear();
    _heatmapActive = false;
    notifyListeners();
  }

  /// Color districts by numeric values (population, sales, scores, etc.).
  void applyHeatmap(
    Map<String, double> values, {
    Color? low,
    Color? high,
    double? min,
    double? max,
  }) {
    if (values.isEmpty) {
      clearAllRegionColors();
      return;
    }
    final lo = low ?? const Color(0xFFE5E7EB);
    final hi = high ?? const Color(0xFF1D4ED8);
    final vMin = min ?? values.values.reduce((a, b) => a < b ? a : b);
    final vMax = max ?? values.values.reduce((a, b) => a > b ? a : b);
    _colorOverrides
      ..clear()
      ..addEntries(values.entries.map((e) {
        final color = heatmapColorFor(
          value: e.value,
          min: vMin,
          max: vMax,
          low: lo,
          high: hi,
        );
        return MapEntry(e.key, color);
      }));
    _heatmapActive = true;
    notifyListeners();
  }

  /// Highlight districts where a business operates / delivers / has branches.
  void highlightCoverage(
    Iterable<String> districtIds, {
    Color? color,
    Color fallback = const Color(0xFF34D399),
  }) {
    final c = color ?? fallback;
    setRegionColors({for (final id in districtIds) id: c});
    selectAll(districtIds);
  }

  // ---- Custom district data layer ------------------------------------------
  final Map<String, Object?> _districtData = {};

  void attachData(String districtId, Object? data) {
    _districtData[districtId] = data;
    notifyListeners();
  }

  void attachDataList<T>(Iterable<DistrictData<T>> items) {
    for (final item in items) {
      _districtData[item.districtId] = item.value;
    }
    notifyListeners();
  }

  T? dataOf<T>(String districtId) {
    final v = _districtData[districtId];
    return v is T ? v : null;
  }

  void clearDistrictData([String? districtId]) {
    if (districtId == null) {
      if (_districtData.isEmpty) return;
      _districtData.clear();
    } else {
      if (_districtData.remove(districtId) == null) return;
    }
    notifyListeners();
  }

  // ---- Search --------------------------------------------------------------
  /// Case-insensitive search across English name, Nepali name, slug, and id.
  List<NepalDistrict> searchDistricts(String query, {int limit = 20}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final results = <NepalDistrict>[];
    for (final d in _districtsById.values) {
      final meta = _metadataById[d.id];
      final haystack = [
        d.id,
        d.name,
        d.nameNe,
        meta?.slug,
        meta?.headquarters,
      ].whereType<String>().join(' ').toLowerCase();
      if (haystack.contains(q)) {
        results.add(d);
        if (results.length >= limit) break;
      }
    }
    return results;
  }

  Rect? _pendingFocusBounds;
  Rect? get pendingFocusBounds => _pendingFocusBounds;

  /// Select a district and request the map widget to animate the camera to it.
  Rect focusOn(String districtId) {
    select(districtId, source: SelectionSource.search);
    _pendingFocusBounds = districtBounds(districtId);
    notifyListeners();
    return _pendingFocusBounds!;
  }

  /// Select all districts in a province and focus the camera on it.
  Rect focusOnProvince(String provinceId) {
    selectProvince(provinceId);
    _pendingFocusBounds = provinceBounds(provinceId);
    notifyListeners();
    return _pendingFocusBounds!;
  }

  void clearFocusRequest() {
    if (_pendingFocusBounds == null) return;
    _pendingFocusBounds = null;
  }

  Rect districtBounds(String id) {
    return districtPath(id).getBounds();
  }

  Rect provinceBounds(String id) {
    return provincePath(id).getBounds();
  }

  // ---- Markers -------------------------------------------------------------
  final List<NepalMapMarker> _markers;
  List<NepalMapMarker> get markers => List.unmodifiable(_markers);

  void addMarker(NepalMapMarker marker) {
    _markers.add(marker);
    notifyListeners();
  }

  void removeMarker(String id) {
    _markers.removeWhere((m) => m.id == id);
    notifyListeners();
  }

  void setMarkers(List<NepalMapMarker> markers) {
    _markers
      ..clear()
      ..addAll(markers);
    notifyListeners();
  }

  Offset markerPosition(NepalMapMarker marker) {
    if (marker.position != null) return marker.position!;
    if (marker.districtId != null) {
      final d = _districtsById[marker.districtId];
      if (d != null) return d.centroid;
    }
    if (marker.provinceId != null) {
      final p = province(marker.provinceId!);
      if (p != null) return p.labelAnchor;
    }
    return Offset.zero;
  }

  // ---- Name / province overrides -------------------------------------------
  void applyNameOverrides(
    Map<String, String> names, {
    Map<String, String>? nameNeOverrides,
    Map<String, String>? provinceOverrides,
  }) {
    names.forEach((id, name) {
      final d = _districtsById[id];
      if (d == null) return;
      _districtsById[id] = d.copyWith(
        name: name,
        nameNe: nameNeOverrides?[id],
        provinceId: provinceOverrides?[id] ?? d.provinceId,
      );
    });
    provinceOverrides?.forEach((id, provinceId) {
      final d = _districtsById[id];
      if (d == null) return;
      _districtsById[id] = d.copyWith(provinceId: provinceId);
    });
    _districtPathCache.clear();
    _provincePathCache.clear();
    notifyListeners();
  }

  void _applyBundledMetadata() {
    final names = <String, String>{};
    final nameNe = <String, String>{};
    final provinces = <String, String>{};
    for (final m in _metadataById.values) {
      names[m.id] = m.name;
      if (m.nameNe != null) nameNe[m.id] = m.nameNe!;
      provinces[m.id] = m.provinceId;
    }
    applyNameOverrides(names, nameNeOverrides: nameNe, provinceOverrides: provinces);
  }

  // ---- Cached geometry -----------------------------------------------------
  final Map<String, Path> _districtPathCache = {};
  final Map<String, Path> _provincePathCache = {};

  Path districtPath(String id) {
    return _districtPathCache.putIfAbsent(id, () {
      final d = _districtsById[id];
      if (d == null) return Path();
      return pathFromPoints(d.points);
    });
  }

  Path provincePath(String id) {
    return _provincePathCache.putIfAbsent(id, () {
      final members = districtsInProvince(id);
      if (members.isEmpty) return Path();
      Path union = pathFromPoints(members.first.points);
      for (final d in members.skip(1)) {
        union = Path.combine(
          PathOperation.union,
          union,
          pathFromPoints(d.points),
        );
      }
      return union;
    });
  }

  /// Base fill before hover/selection overrides.
  Color baseFillColor(String id, NepalMapStyle style) {
    if (_colorOverrides.containsKey(id)) return _colorOverrides[id]!;
    if (_level == MapLevel.district &&
        _districtColorMode == DistrictColorMode.byProvince) {
      final d = _districtsById[id];
      if (d != null) {
        return style.provinceColors[d.provinceId] ?? style.defaultFillColor;
      }
    }
    return style.defaultFillColor;
  }

  @override
  void dispose() {
    _districtPathCache.clear();
    _provincePathCache.clear();
    super.dispose();
  }
}
