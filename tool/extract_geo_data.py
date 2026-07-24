import os
import xml.etree.ElementTree as ET
import json, math
import numpy as np
from PIL import Image, ImageDraw
from skimage.measure import find_contours, approximate_polygon

ns = {'svg': 'http://www.w3.org/2000/svg'}
tree = ET.parse(os.path.join(os.path.dirname(__file__), 'source_map.svg'))
root = tree.getroot()
vb = [float(x) for x in root.get('viewBox').split()]
VB_W, VB_H = vb[2], vb[3]


def parse_points(pts_str):
    pts = []
    for pair in pts_str.strip().split(' '):
        pair = pair.strip()
        if not pair:
            continue
        x, y = pair.split(',')
        pts.append((float(x), float(y)))
    return pts


# ---- 1. Parse all 77 district polygons ----
raw_districts = []
gs = [c for c in root if c.tag.endswith('}g')]
idx = 0
for gi, g in enumerate(gs):
    for p in g.findall('.//svg:polygon', ns):
        pts = parse_points(p.get('points'))
        cx = sum(x for x, y in pts) / len(pts)
        cy = sum(y for x, y in pts) / len(pts)
        raw_districts.append({'idx': idx, 'points': pts, 'centroid': (cx, cy)})
        idx += 1

print('parsed districts:', len(raw_districts))


# ---- 2. Simplify district polygons (Douglas-Peucker) ----
def simplify(points, tolerance):
    arr = np.array(points)
    simplified = approximate_polygon(arr, tolerance=tolerance)
    # approximate_polygon keeps first==last for closed curves if input was closed; ensure closed
    return [tuple(pt) for pt in simplified]


for d in raw_districts:
    pts = d['points']
    closed = pts + [pts[0]]
    simp = simplify(closed, tolerance=1.2)
    if len(simp) > 2 and simp[0] == simp[-1]:
        simp = simp[:-1]
    d['simplified'] = simp

before = sum(len(d['points']) for d in raw_districts)
after = sum(len(d['simplified']) for d in raw_districts)
print(f'points before: {before}, after simplification: {after}')

# ---- 3. Province label anchor points (from the SVG's own <text> transforms) ----
provinces_meta = [
    ('sudurpashchim', 'Sudurpashchim Province', 'सुदूरपश्चिम प्रदेश', 7.0, 61.9389),
    ('karnali', 'Karnali Province', 'कर्णाली प्रदेश', 354.387, 69.2549),
    ('gandaki', 'Gandaki Province', 'गण्डकी प्रदेश', 594.452, 202.3052),
    ('bagmati', 'Bagmati Province', 'बागमती प्रदेश', 747.0422, 275.0079),
    ('koshi', 'Koshi Province', 'कोशी प्रदेश', 919.7632, 314.9897),
    ('madhesh', 'Madhesh Province', 'मधेश प्रदेश', 709.2206, 522.8611),
    ('lumbini', 'Lumbini Province', 'लुम्बिनी प्रदेश', 249.2809, 383.479),
]

# ---- 4. Assign each district to nearest province label (best-effort heuristic) ----
for d in raw_districts:
    cx, cy = d['centroid']
    best = min(provinces_meta, key=lambda pm: (pm[3] - cx) ** 2 + (pm[4] - cy) ** 2)
    d['province_id'] = best[0]

from collections import Counter
print('district-per-province counts:', Counter(d['province_id'] for d in raw_districts))

# ---- 5. Rasterize + union each province's district set into one outline via marching squares ----
SCALE = 3.0  # supersampling factor for smoother union boundary
W, H = int(VB_W * SCALE), int(VB_H * SCALE)

province_polygons = {}
for pid, _, _, _, _ in provinces_meta:
    mask_img = Image.new('L', (W, H), 0)
    draw = ImageDraw.Draw(mask_img)
    for d in raw_districts:
        if d['province_id'] != pid:
            continue
        pts = [(x * SCALE, y * SCALE) for x, y in d['points']]
        draw.polygon(pts, fill=255)
    mask = np.array(mask_img) > 0
    contours = find_contours(mask.astype(float), level=0.5)
    # keep contours with significant area (drop tiny noise loops), rank by area desc
    def poly_area(c):
        y = c[:, 0]; x = c[:, 1]
        return 0.5 * abs(np.dot(x, np.roll(y, 1)) - np.dot(y, np.roll(x, 1)))
    contours = sorted(contours, key=poly_area, reverse=True)
    total_area = sum(poly_area(c) for c in contours)
    kept = []
    for c in contours:
        if poly_area(c) < 0.002 * max(total_area, 1):
            continue
        simp = approximate_polygon(c, tolerance=1.5 * SCALE)
        # simp is in (row, col) = (y, x) raster space -> convert to (x, y) svg space
        poly = [(pt[1] / SCALE, pt[0] / SCALE) for pt in simp]
        if len(poly) > 2 and poly[0] == poly[-1]:
            poly = poly[:-1]
        kept.append(poly)
    province_polygons[pid] = kept
    print(pid, 'contour parts:', len(kept), 'points:', [len(k) for k in kept])

# ---- 6. Write intermediate JSON for the Dart generator ----
# NOTE: province polygon outlines are NOT shipped as static data. The Flutter
# package computes each province's outline at runtime as the geometric union
# (Path.combine(PathOperation.union, ...)) of its member district polygons.
# This means correcting `provinceId` on a district (best-effort / placeholder
# below) automatically fixes the province shape too, with no regeneration step.
out = {
    'viewBox': {'w': VB_W, 'h': VB_H},
    'provinces': [
        {'id': pid, 'name': name, 'nameNe': name_ne, 'labelX': lx, 'labelY': ly}
        for pid, name, name_ne, lx, ly in provinces_meta
    ],
    'districts': [
        {
            'id': f'district_{d["idx"] + 1}',
            'name': f'District {d["idx"] + 1}',
            'provinceId': d['province_id'],
            'points': d['simplified'],
        }
        for d in raw_districts
    ],
}

with open(os.path.join(os.path.dirname(__file__), 'nepal_geo_data.json'), 'w', encoding='utf-8') as f:
    json.dump(out, f, ensure_ascii=False)

print('Wrote nepal_geo_data.json')
print('file size bytes:', len(json.dumps(out)))
