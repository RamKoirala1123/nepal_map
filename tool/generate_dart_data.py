"""Regenerates lib/src/data/nepal_geo_data.dart from tool/nepal_geo_data.json.

Run this after tuning `extract_geo_data.py` (e.g. changing the simplification
tolerance). It does NOT need to be run after using
`NepalMapController.applyNameOverrides` at runtime -- that's a normal Dart
API call in your app, not a build step.

Usage:
    python3 tool/extract_geo_data.py     # SVG -> nepal_geo_data.json
    python3 tool/generate_dart_data.py   # nepal_geo_data.json -> lib/src/data/nepal_geo_data.dart
"""
import json
import os

HERE = os.path.dirname(__file__)
JSON_PATH = os.path.join(HERE, 'nepal_geo_data.json')
OUT_PATH = os.path.join(HERE, '..', 'lib', 'src', 'data', 'nepal_geo_data.dart')


def fmt_points(points):
    parts = [f'Offset({x:.2f},{y:.2f})' for x, y in points]
    return '[' + ','.join(parts) + ']'


def main():
    with open(JSON_PATH, encoding='utf-8') as f:
        d = json.load(f)

    lines = [
        "// GENERATED FILE - DO NOT EDIT BY HAND.",
        "// Generated from the source SVG by tool/extract_geo_data.py +",
        "// tool/generate_dart_data.py. Do not hand-edit; re-run the tools instead.",
        "//",
        "// District names below are PLACEHOLDERS ('District 1', 'District 2', ...)",
        "// and `provinceId` assignments are a BEST-EFFORT heuristic (nearest-label",
        "// distance) because the source artwork does not carry real district names.",
        "// Override real names/provinces via NepalMapController.applyNameOverrides()",
        "// in your app - no need to touch this file. See README.md",
        "// 'Correcting district names' for details.",
        "",
        "import 'dart:ui';",
        "import '../models/nepal_province.dart';",
        "import '../models/nepal_district.dart';",
        "",
        f"const double kNepalMapWidth = {d['viewBox']['w']:.2f};",
        f"const double kNepalMapHeight = {d['viewBox']['h']:.2f};",
        "",
        "const List<NepalProvince> kNepalProvinces = [",
    ]

    for p in d['provinces']:
        lines.append(
            f"  NepalProvince(id: '{p['id']}', name: '{p['name']}', "
            f"nameNe: '{p['nameNe']}', labelAnchor: "
            f"Offset({p['labelX']:.2f}, {p['labelY']:.2f})),"
        )
    lines.append("];")
    lines.append("")
    lines.append("const List<NepalDistrict> kNepalDistricts = [")

    for dist in d['districts']:
        pts = fmt_points(dist['points'])
        lines.append(
            f"  NepalDistrict(id: '{dist['id']}', name: '{dist['name']}', "
            f"provinceId: '{dist['provinceId']}', points: {pts}),"
        )
    lines.append("];")
    lines.append("")

    with open(OUT_PATH, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines))

    print(f'Wrote {OUT_PATH} ({len(lines)} lines)')


if __name__ == '__main__':
    main()
