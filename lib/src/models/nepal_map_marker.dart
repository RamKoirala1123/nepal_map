import 'dart:ui';
import 'package:flutter/material.dart';

/// A pin/anchor placed on the map, typically used to show "we're present
/// here" business locations.
///
/// You normally don't need to compute a raw `position` yourself — build a
/// marker anchored to a district or province's centroid using
/// [NepalMapMarker.onDistrict] / [NepalMapMarker.onProvince], and the
/// controller will resolve the actual point for you.
class NepalMapMarker {
  const NepalMapMarker({
    required this.id,
    this.districtId,
    this.provinceId,
    this.position,
    this.label,
    this.color,
    this.icon = Icons.location_on,
    this.size = 22,
    this.data,
  }) : assert(
          districtId != null || provinceId != null || position != null,
          'Provide districtId, provinceId, or an explicit position.',
        );

  /// Anchor this marker to a district by id (placed at the district's
  /// polygon centroid).
  factory NepalMapMarker.onDistrict(
    String districtId, {
    required String id,
    String? label,
    Color? color,
    IconData icon = Icons.location_on,
    double size = 22,
    Object? data,
  }) =>
      NepalMapMarker(
        id: id,
        districtId: districtId,
        label: label,
        color: color,
        icon: icon,
        size: size,
        data: data,
      );

  /// Anchor this marker to a province by id (placed at the province
  /// label anchor point).
  factory NepalMapMarker.onProvince(
    String provinceId, {
    required String id,
    String? label,
    Color? color,
    IconData icon = Icons.location_on,
    double size = 22,
    Object? data,
  }) =>
      NepalMapMarker(
        id: id,
        provinceId: provinceId,
        label: label,
        color: color,
        icon: icon,
        size: size,
        data: data,
      );

  final String id;
  final String? districtId;
  final String? provinceId;

  /// Explicit map-local coordinate. Only used if [districtId] and
  /// [provinceId] are both null.
  final Offset? position;

  final String? label;
  final Color? color;
  final IconData icon;
  final double size;

  /// Arbitrary payload you can stash on the marker (e.g. a branch object)
  /// and read back in `onMarkerTap`.
  final Object? data;
}
