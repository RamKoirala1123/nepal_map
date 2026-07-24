"""Generate lib/src/data/nepal_district_metadata.dart from geo centroids + census data."""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
from match_district_names import parse_districts, match_districts, KNOWN  # noqa: E402

# 2021 Nepal census — population (approx.) and area km² (approx.)
CENSUS = {
    'Achham': (257053, 1680),
    'Arghakhanchi': (197632, 1193),
    'Baglung': (268613, 1784),
    'Baitadi': (254272, 1519),
    'Bajhang': (134364, 3229),
    'Bajura': (134068, 2188),
    'Banke': (491313, 2337),
    'Bara': (706612, 1190),
    'Bardiya': (426576, 2025),
    'Bhaktapur': (304651, 119),
    'Bhojpur': (157923, 1507),
    'Chitwan': (579984, 2218),
    'Dadeldhura': (142094, 1502),
    'Dailekh': (261770, 1505),
    'Dang': (552583, 2955),
    'Darchula': (133274, 2344),
    'Dhading': (325710, 1926),
    'Dhankuta': (163050, 892),
    'Dhanusha': (754777, 1180),
    'Dolakha': (186557, 2128),
    'Dolpa': (36975, 7889),
    'Doti': (207066, 2025),
    'Gorkha': (271061, 3610),
    'Gulmi': (280160, 1149),
    'Humla': (50858, 5655),
    'Ilam': (290254, 1703),
    'Jajarkot': (173029, 2230),
    'Jhapa': (812650, 1606),
    'Jumla': (108921, 2539),
    'Kailali': (904007, 3023),
    'Kalikot': (136948, 1741),
    'Kanchanpur': (451248, 1610),
    'Kapilvastu': (642977, 1738),
    'Kaski': (492098, 2017),
    'Kathmandu': (1744240, 395),
    'Kavrepalanchok': (381937, 1396),
    'Khotang': (206470, 1591),
    'Lalitpur': (396694, 385),
    'Lamjung': (167724, 1692),
    'Mahottari': (706994, 1006),
    'Makwanpur': (424427, 2426),
    'Manang': (5796, 2246),
    'Morang': (965370, 1855),
    'Mugu': (55386, 3535),
    'Mustang': (14452, 3573),
    'Myagdi': (113712, 2297),
    'Nawalparasi East': (166364, 1043),
    'Nawalparasi West': (385840, 1047),
    'Nuwakot': (277471, 1121),
    'Okhaldhunga': (147978, 1074),
    'Palpa': (261180, 1373),
    'Panchthar': (202798, 1241),
    'Parasi': (321058, 634),
    'Parbat': (146590, 494),
    'Parsa': (601017, 1353),
    'Pyuthan': (227102, 1309),
    'Ramechhap': (170377, 1546),
    'Rasuwa': (43300, 1544),
    'Rautahat': (686722, 1126),
    'Rolpa': (221137, 1879),
    'Rukum East': (53159, 1161),
    'Rukum West': (154272, 1213),
    'Rupandehi': (1126255, 1360),
    'Salyan': (213500, 1462),
    'Sankhuwasabha': (159203, 3488),
    'Saptari': (639284, 1363),
    'Sarlahi': (782470, 1061),
    'Sindhuli': (296192, 2491),
    'Sindhupalchok': (287798, 2542),
    'Siraha': (637328, 794),
    'Solukhumbu': (105886, 3312),
    'Sunsari': (798105, 1257),
    'Surkhet': (350053, 2451),
    'Syangja': (289148, 1164),
    'Tanahun': (323288, 1546),
    'Taplejung': (127461, 3646),
    'Terhathum': (101577, 679),
    'Udayapur': (317532, 2063),
}

NEPALI = {
    'Jhapa': 'झापा', 'Ilam': 'इलाम', 'Panchthar': 'पाँचथर', 'Taplejung': 'ताप्लेजुङ',
    'Morang': 'मोरङ', 'Sunsari': 'सुनसरी', 'Dhankuta': 'धनकुटा', 'Terhathum': 'तेह्रथुम',
    'Sankhuwasabha': 'संखुवासभा', 'Bhojpur': 'भोजपुर', 'Khotang': 'खोटाङ',
    'Okhaldhunga': 'ओखलढुङ्गा', 'Solukhumbu': 'सोलुखुम्बु', 'Udayapur': 'उदयपुर',
    'Saptari': 'सप्तरी', 'Siraha': 'सिराहा', 'Dhanusha': 'धनुषा', 'Mahottari': 'महोत्तरी',
    'Sarlahi': 'सर्लाही', 'Rautahat': 'रौतहट', 'Bara': 'बारा', 'Parsa': 'पर्सा',
    'Kathmandu': 'काठमाडौं', 'Lalitpur': 'ललितपुर', 'Bhaktapur': 'भक्तपुर',
    'Kavrepalanchok': 'काभ्रेपलाञ्चोक', 'Nuwakot': 'नुवाकोट', 'Dhading': 'धादिङ',
    'Rasuwa': 'रसुवा', 'Sindhupalchok': 'सिन्धुपाल्चोक', 'Makwanpur': 'मकवानपुर',
    'Chitwan': 'चितवन', 'Dolakha': 'दोलखा', 'Ramechhap': 'रामेछाप', 'Sindhuli': 'सिन्धुली',
    'Gorkha': 'गोरखा', 'Manang': 'मनाङ', 'Mustang': 'मुस्ताङ', 'Myagdi': 'म्याग्दी',
    'Kaski': 'कास्की', 'Lamjung': 'लमजुङ', 'Tanahun': 'तनहुँ', 'Syangja': 'स्याङ्जा',
    'Parbat': 'पर्वत', 'Baglung': 'बागलुङ', 'Nawalparasi East': 'नवलपरासी (बर्दघाट सुस्ता पूर्व)',
    'Nawalparasi West': 'नवलपरासी (बर्दघाट सुस्ता पश्चिम)', 'Parasi': 'परासी',
    'Gulmi': 'गुल्मी', 'Palpa': 'पाल्पा', 'Rupandehi': 'रुपन्देही', 'Kapilvastu': 'कपिलवस्तु',
    'Arghakhanchi': 'अर्घाखाँची', 'Pyuthan': 'प्यूठान', 'Rolpa': 'रोल्पा', 'Rukum East': 'रुकुम (पूर्व)',
    'Rukum West': 'रुकुम (पश्चिम)', 'Salyan': 'सल्यान', 'Dang': 'दाङ', 'Banke': 'बाँके',
    'Bardiya': 'बर्दिया', 'Surkhet': 'सुर्खेत', 'Dailekh': 'दैलेख', 'Jajarkot': 'जाजरकोट',
    'Dolpa': 'डोल्पा', 'Jumla': 'जुम्ला', 'Kalikot': 'कालिकोट', 'Mugu': 'मुगु',
    'Humla': 'हुम्ला', 'Bajura': 'बाजुरा', 'Bajhang': 'बझाङ', 'Achham': 'अछाम',
    'Doti': 'डोटी', 'Kailali': 'कैलाली', 'Kanchanpur': 'कञ्चनपुर', 'Dadeldhura': 'डडेलधुरा',
    'Baitadi': 'बैतडी', 'Darchula': 'दार्चुला',
}

PROVINCE_CORRECTIONS = {
    'Ilam': 'koshi', 'Dhading': 'bagmati', 'Nawalparasi East': 'lumbini',
    'Nawalparasi West': 'lumbini', 'Parasi': 'lumbini', 'Rupandehi': 'lumbini',
    'Banke': 'lumbini', 'Surkhet': 'karnali', 'Jajarkot': 'karnali', 'Achham': 'sudurpashchim',
    'Bajhang': 'sudurpashchim', 'Dadeldhura': 'sudurpashchim',
}


def slug(name: str) -> str:
    return re.sub(r'[^a-z0-9]+', '_', name.lower()).strip('_')


def main():
    geo_path = os.path.join(os.path.dirname(__file__), '..', 'lib', 'src', 'data', 'nepal_geo_data.dart')
    districts = parse_districts(geo_path)
    names = match_districts(districts)
    by_id = {d['id']: d for d in districts}

    entries = []
    for did in sorted(names, key=lambda x: int(re.search(r'district_(\d+)', x).group(1))):
        name = names[did]
        pop, area = CENSUS.get(name, (0, 0))
        lat, lng = KNOWN.get(name, (by_id[did]['lat'], by_id[did]['lng']))
        prov = PROVINCE_CORRECTIONS.get(name, by_id[did]['provinceId'])
        entries.append({
            'id': did,
            'slug': slug(name),
            'name': name,
            'nameNe': NEPALI.get(name),
            'provinceId': prov,
            'headquarters': name if name not in ('Kathmandu', 'Lalitpur', 'Bhaktapur') else name,
            'areaKm2': area,
            'population': pop,
            'latitude': lat,
            'longitude': lng,
        })

    out_path = os.path.join(os.path.dirname(__file__), '..', 'lib', 'src', 'data', 'nepal_district_metadata.dart')
    lines = [
        '// GENERATED FILE - DO NOT EDIT BY HAND.',
        '// Generated by tool/generate_metadata.py',
        '',
        "import '../models/district_metadata.dart';",
        '',
        '/// Built-in metadata for all 77 districts of Nepal.',
        'const List<DistrictMetadata> kNepalDistrictMetadata = [',
    ]
    for e in entries:
        ne = f"'{e['nameNe']}'" if e['nameNe'] else 'null'
        lines.append(
            f"  DistrictMetadata("
            f"id: '{e['id']}', slug: '{e['slug']}', name: '{e['name']}', nameNe: {ne}, "
            f"provinceId: '{e['provinceId']}', headquarters: '{e['headquarters']}', "
            f"areaKm2: {e['areaKm2']}, population: {e['population']}, "
            f"latitude: {e['latitude']}, longitude: {e['longitude']}),"
        )
    lines.append('];')
    lines.append('')
    lines.append('/// Lookup metadata by district id.')
    lines.append('final Map<String, DistrictMetadata> kNepalDistrictMetadataById = {')
    lines.append("  for (final m in kNepalDistrictMetadata) m.id: m,")
    lines.append('};')
    lines.append('')
    lines.append('/// Lookup metadata by URL-friendly slug, e.g. `kathmandu`.')
    lines.append('final Map<String, DistrictMetadata> kNepalDistrictMetadataBySlug = {')
    lines.append("  for (final m in kNepalDistrictMetadata) m.slug: m,")
    lines.append('};')
    lines.append('')

    with open(out_path, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines))
    print(f'Wrote {out_path} ({len(entries)} districts)')

    # Also write name overrides JSON for geo regeneration
    overrides = {e['id']: e['name'] for e in entries}
    prov_overrides = {e['id']: e['provinceId'] for e in entries}
    json_path = os.path.join(os.path.dirname(__file__), 'district_overrides.json')
    with open(json_path, 'w', encoding='utf-8') as f:
        json.dump({'names': overrides, 'provinces': prov_overrides}, f, indent=2, ensure_ascii=False)
    print(f'Wrote {json_path}')


if __name__ == '__main__':
    main()
