"""Match district_N ids to real district names via centroid -> lat/lng mapping."""
import re
import math

# Approximate geographic centers of Nepal's 77 districts (lat, lng).
# Source: Wikipedia / OpenStreetMap administrative centers.
KNOWN = {
    'Achham': (29.0500, 81.3000),
    'Arghakhanchi': (27.9500, 83.2000),
    'Baglung': (28.2667, 83.5833),
    'Baitadi': (29.5333, 80.5667),
    'Bajhang': (29.5667, 81.2500),
    'Bajura': (29.4500, 81.6667),
    'Banke': (28.0500, 81.6167),
    'Bara': (27.0833, 85.0500),
    'Bardiya': (28.2333, 81.3500),
    'Bhaktapur': (27.6722, 85.4278),
    'Bhojpur': (27.1667, 87.0500),
    'Chitwan': (27.5292, 84.3542),
    'Dadeldhura': (29.3000, 80.5833),
    'Dailekh': (28.8833, 81.7167),
    'Dang': (28.0333, 82.3000),
    'Darchula': (29.8333, 80.5333),
    'Dhading': (27.9500, 84.9000),
    'Dhankuta': (26.9833, 87.3500),
    'Dhanusha': (26.8167, 85.9167),
    'Dolakha': (27.6667, 86.0333),
    'Dolpa': (28.9167, 82.8333),
    'Doti': (29.2667, 80.9333),
    'Gorkha': (28.0000, 84.6333),
    'Gulmi': (28.0500, 83.2500),
    'Humla': (29.9833, 81.8333),
    'Ilam': (26.9167, 87.9167),
    'Jajarkot': (28.7167, 82.1833),
    'Jhapa': (26.6333, 87.8833),
    'Jumla': (29.2333, 82.1833),
    'Kailali': (28.6833, 80.6167),
    'Kalikot': (29.1500, 81.7333),
    'Kanchanpur': (28.9667, 80.1833),
    'Kapilvastu': (27.5167, 83.0500),
    'Kaski': (28.2097, 83.9853),
    'Kathmandu': (27.7172, 85.3240),
    'Kavrepalanchok': (27.6167, 85.5500),
    'Khotang': (27.2000, 86.8000),
    'Lalitpur': (27.6667, 85.3167),
    'Lamjung': (28.1833, 84.3667),
    'Mahottari': (26.6667, 85.8000),
    'Makwanpur': (27.4333, 85.0333),
    'Manang': (28.6667, 84.0167),
    'Morang': (26.4500, 87.2833),
    'Mugu': (29.5500, 82.3500),
    'Mustang': (28.8333, 83.8667),
    'Myagdi': (28.3500, 83.4667),
    'Nawalparasi East': (27.6500, 84.0500),
    'Nawalparasi West': (27.7167, 83.6833),
    'Nuwakot': (27.9167, 85.1667),
    'Okhaldhunga': (27.3167, 86.5500),
    'Palpa': (27.8667, 83.5500),
    'Panchthar': (27.1333, 87.8167),
    'Parasi': (27.5000, 83.6833),
    'Parbat': (28.2333, 83.6667),
    'Parsa': (27.1000, 84.8667),
    'Pyuthan': (28.1000, 82.8667),
    'Ramechhap': (27.3333, 86.0833),
    'Rasuwa': (28.0500, 85.3167),
    'Rautahat': (26.8500, 85.2833),
    'Rolpa': (28.1333, 82.6333),
    'Rukum East': (28.6333, 82.4833),
    'Rukum West': (28.7500, 82.4167),
    'Rupandehi': (27.5333, 83.4167),
    'Salyan': (28.3667, 82.1667),
    'Sankhuwasabha': (27.4167, 87.3167),
    'Saptari': (26.6167, 86.7500),
    'Sarlahi': (26.9833, 85.5500),
    'Sindhuli': (27.2000, 85.9667),
    'Sindhupalchok': (27.7833, 85.7000),
    'Siraha': (26.6500, 86.2000),
    'Solukhumbu': (27.5333, 86.6000),
    'Sunsari': (26.6500, 87.3000),
    'Surkhet': (28.6000, 81.6333),
    'Syangja': (28.0000, 83.8333),
    'Tanahun': (27.9333, 84.2500),
    'Taplejung': (27.3500, 87.6667),
    'Terhathum': (27.1167, 87.6000),
    'Udayapur': (26.8167, 86.6333),
}

# Nepal bounding box for SVG -> lat/lng conversion
MIN_LAT, MAX_LAT = 26.35, 30.45
MIN_LNG, MAX_LNG = 80.05, 88.20
SVG_W, SVG_H = 1086.36, 543.89


def svg_to_latlng(x, y):
    lng = MIN_LNG + (x / SVG_W) * (MAX_LNG - MIN_LNG)
    lat = MAX_LAT - (y / SVG_H) * (MAX_LAT - MIN_LAT)
    return lat, lng


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def parse_districts(path):
    text = open(path, encoding='utf-8').read()
    start = text.index('const List<NepalDistrict> kNepalDistricts')
    text = text[start:]
    districts = []
    pattern = re.compile(
        r"id:\s*'([^']+)'.*?name:\s*'([^']*)'.*?provinceId:\s*'([^']+)'.*?points:\s*\[(.*?)\]\)",
        re.DOTALL,
    )
    for id_, name, province, pts_block in pattern.findall(text):
        pts = re.findall(r'Offset\(([\d.]+),\s*([\d.]+)\)', pts_block)
        if not pts:
            continue
        cx = sum(float(x) for x, y in pts) / len(pts)
        cy = sum(float(y) for x, y in pts) / len(pts)
        lat, lng = svg_to_latlng(cx, cy)
        districts.append({
            'id': id_,
            'name': name,
            'provinceId': province,
            'centroid': (cx, cy),
            'lat': lat,
            'lng': lng,
        })
    return districts


def match_districts(districts):
    remaining = dict(KNOWN)
    mapping = {}
    for d in sorted(districts, key=lambda x: x['id']):
        best_name = None
        best_dist = float('inf')
        for name, (lat, lng) in remaining.items():
            ddist = dist((d['lat'], d['lng']), (lat, lng))
            if ddist < best_dist:
                best_dist = ddist
                best_name = name
        if best_name:
            mapping[d['id']] = best_name
            del remaining[best_name]
    return mapping


if __name__ == '__main__':
    path = r'c:\Personal\nepal_map\lib\src\data\nepal_geo_data.dart'
    districts = parse_districts(path)
    print(f'Parsed {len(districts)} districts')
    mapping = match_districts(districts)
    print('Mapping keys sample:', list(mapping.keys())[:5])
    for did in sorted(mapping, key=lambda x: int(re.search(r'district_(\d+)', x).group(1))):
        d = next(x for x in districts if x['id'] == did)
        print(f"{did}: {mapping[did]} ({d['provinceId']}) lat={d['lat']:.3f} lng={d['lng']:.3f}")
    if remaining := set(KNOWN) - set(mapping.values()):
        print('Unmatched known:', remaining)
