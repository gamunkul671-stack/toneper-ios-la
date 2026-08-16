import json, sys
path = sys.argv[1]
needle = sys.argv[2]
data = json.load(open(path, encoding='utf-8'))
for t in data.get('tree', data if isinstance(data, list) else []):
    p = t.get('path', '')
    if needle.lower() in p.lower():
        print(p)
