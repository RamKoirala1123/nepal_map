/// Arbitrary data attached to a district for dashboards, analytics, or heatmaps.
///
/// ```dart
/// DistrictData(
///   districtId: 'district_24',
///   value: DistrictStats(population: 1744240, sales: 120000),
/// );
/// ```
class DistrictData<T> {
  const DistrictData({
    required this.districtId,
    required this.value,
    this.label,
  });

  final String districtId;
  final T value;

  /// Optional short label shown in tooltips or legends.
  final String? label;
}
