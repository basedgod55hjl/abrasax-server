import json, urllib.request

url = "https://packages.unity.com/com.unity.entities"
req = urllib.request.Request(url, headers={"Accept": "application/json"})
with urllib.request.urlopen(req, timeout=60) as r:
    doc = json.loads(r.read())

print("dist-tags:", json.dumps(doc.get("dist-tags", {}), indent=2))
vers = doc.get("versions", {})
print("total versions:", len(vers))

def key(v):
    try:
        return tuple(int(x) for x in v.split("-")[0].split("."))
    except Exception:
        return (0,)

latest = sorted(vers.keys(), key=key)[-14:]
for v in latest:
    m = vers[v]
    print(f"{v:20s} unity={m.get('unity','?'):10s} unityRelease={m.get('unityRelease','-'):8s} license={m.get('license','?')}")
