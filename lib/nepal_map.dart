/// An interactive, customizable map of Nepal for Flutter.
///
/// Render province-level or district-level maps, handle taps/hover, drop
/// business-location pins, recolor regions, and drive everything from a
/// [NepalMapController].
library nepal_map;

export 'src/enums.dart';
export 'src/models/nepal_district.dart';
export 'src/models/nepal_province.dart';
export 'src/models/nepal_map_marker.dart';
export 'src/models/nepal_map_style.dart';
export 'src/controller/nepal_map_controller.dart';
export 'src/widgets/nepal_map.dart';
export 'src/data/nepal_geo_data.dart' show kNepalMapWidth, kNepalMapHeight;
