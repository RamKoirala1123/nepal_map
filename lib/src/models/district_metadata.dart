/// Census and geographic metadata for a Nepal district.
class DistrictMetadata {
  const DistrictMetadata({
    required this.id,
    required this.slug,
    required this.name,
    required this.provinceId,
    required this.headquarters,
    required this.areaKm2,
    required this.population,
    required this.latitude,
    required this.longitude,
    this.nameNe,
  });

  /// Bundled geometry id, e.g. `district_24`.
  final String id;

  /// URL/database-friendly slug, e.g. `kathmandu`.
  final String slug;

  final String name;
  final String? nameNe;
  final String provinceId;

  /// District headquarters / main town.
  final String headquarters;

  /// Area in square kilometres (2021 administrative data, approximate).
  final double areaKm2;

  /// Population (2021 Nepal census, approximate).
  final int population;

  /// Geographic centre latitude (WGS84).
  final double latitude;

  /// Geographic centre longitude (WGS84).
  final double longitude;

  /// Population density per km².
  double get density => areaKm2 > 0 ? population / areaKm2 : 0;

  @override
  String toString() => 'DistrictMetadata($slug, $name, $provinceId)';
}
