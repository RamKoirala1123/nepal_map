import 'dart:ui';
import 'package:flutter/foundation.dart';
import '../data/nepal_geo_data.dart';
import '../enums.dart';
import '../models/nepal_district.dart';
import '../models/nepal_province.dart';
import '../models/nepal_map_marker.dart';
import '../utils/geometry.dart';

/// Central state holder for a [NepalMap]: which regions exist, which are
/// selected/hovered, marker pins, and per-region color overrides.
///
/// Create one, optionally pass it to `NepalMap(controller: ...)`, and drive
/// the map imperatively (e.g. from a search box or a "our branches" list)
/// in addition to letting the user tap regions directly.
class NepalMapController extends ChangeNotifier {
  NepalMapController({
    MapLevel level = MapLevel.province,
    bool multiSelect = false,
    List<String> initialSelection = const [],
    List<NepalMapMarker> markers = const [],
  })  : _level = level,
        _multiSelect = multiSelect,
        _markers = List.of(markers) {
    _districtsById = {
      for (final d in kNepalDistricts) d.id: d,
    };
    _selected.addAll(initialSelection);
  }

  // ---- Static geo data (with any user overrides layered on top) --------
  late Map<String, NepalDistrict> _districtsById;
  final List<NepalProvince> provinces = List.unmodifiable(kNepalProvinces);

  List<NepalDistrict> get districts => List.unmodifiable(_districtsById.values);

  NepalDistrict? district(String id) => _districtsById[id];

  NepalProvince? province(String id) {
    for (final p in provinces) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<NepalDistrict> districtsInProvince(String provinceId) =>
      _districtsById.values.where((d) => d.provinceId == provinceId).toList();

  // ---- Level -------------------------------------------------------------
  MapLevel _level;
  MapLevel get level => _level;
  set level(MapLevel value) {
    if (_level == value) return;
    _level = value;
    notifyListeners();
  }

  // ---- Selection -----------------------------------------------------------
  final bool _multiSelect;
  final Set<String> _selected = {};
  Set<String> get selectedIds => Set.unmodifiable(_selected);

  bool isSelected(String id) => _selected.contains(id);

  /// Select a region by id (a district id in [MapLevel.district], or a
  /// province id in [MapLevel.province]). Respects `multiSelect`.
  void select(String id) {
    if (_multiSelect) {
      if (!_selected.add(id)) {
        _selected.remove(id);
      }
    } else {
      _selected
        ..clear()
        ..add(id);
    }
    notifyListeners();
  }

  void selectAll(Iterable<String> ids) {
    _selected
      ..clear()
      ..addAll(ids);
    notifyListeners();
  }

  void clearSelection() {
    if (_selected.isEmpty) return;
    _selected.clear();
    notifyListeners();
  }

  // ---- Hover (desktop / web / stylus) ------------------------------------
  String? _hoveredId;
  String? get hoveredId => _hoveredId;
  set hoveredId(String? value) {
    if (_hoveredId == value) return;
    _hoveredId = value;
    notifyListeners();
  }

  // ---- Per-region color overrides ----------------------------------------
  final Map<String, Color> _colorOverrides = {};
  Color? colorOf(String id) => _colorOverrides[id];

  void setRegionColor(String id, Color color) {
    _colorOverrides[id] = color;
    notifyListeners();
  }

  void setRegionColors(Map<String, Color> colors) {
    _colorOverrides.addAll(colors);
    notifyListeners();
  }

  void clearRegionColor(String id) {
    if (_colorOverrides.remove(id) != null) notifyListeners();
  }

  void clearAllRegionColors() {
    if (_colorOverrides.isEmpty) return;
    _colorOverrides.clear();
    notifyListeners();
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

  /// Resolves a marker's map-local draw position, following
  /// district/province anchoring if `position` wasn't given explicitly.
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

  // ---- Name / province overrides -----------------------------------------
  /// Correct the placeholder names (and optionally province assignment)
  /// shipped with the bundled geometry. See README "Correcting district
  /// names" — you can supply a partial map; unmentioned districts keep
  /// their current name/province.
  ///
  /// ```dart
  /// controller.applyNameOverrides({
  ///   'district_1': 'Kathmandu',
  ///   'district_2': 'Lalitpur',
  /// }, provinceOverrides: {
  ///   'district_1': 'bagmati',
  /// });
  /// ```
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
        provinceId: provinceOverrides?[id],
      );
    });
    _districtPathCache.clear();
    _provincePathCache.clear();
    notifyListeners();
  }

  // ---- Cached geometry (Path objects are expensive to rebuild every
  // frame, so we memoize them and only invalidate on data changes) --------
  final Map<String, Path> _districtPathCache = {};
  final Map<String, Path> _provincePathCache = {};

  Path districtPath(String id) {
    return _districtPathCache.putIfAbsent(id, () {
      final d = _districtsById[id];
      if (d == null) return Path();
      return pathFromPoints(d.points);
    });
  }

  /// The province outline, computed as the union of all its member
  /// districts' polygons via `Path.combine(PathOperation.union, ...)`.
  /// Cached until name/province overrides invalidate it.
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

  @override
  void dispose() {
    _districtPathCache.clear();
    _provincePathCache.clear();
    super.dispose();
  }
}
