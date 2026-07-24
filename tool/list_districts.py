import re
path = r'c:\Personal\nepal_map\lib\src\data\nepal_geo_data.dart'
text = open(path, encoding='utf-8').read()
for m in re.finditer(r"NepalDistrict\(id: '([^']+)', name: '([^']*)', provinceId: '([^']+)'", text):
    print(m.group(1), m.group(2), m.group(3))
