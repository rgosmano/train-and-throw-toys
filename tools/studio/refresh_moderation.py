"""Re-check moderation state of every ledger entry that isn't Approved yet (asset:read)."""
import json, os, sys
sys.path.insert(0, os.path.dirname(__file__))
import mcpcall
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
P = os.path.join(ROOT, "art", "uploaded_assets.json")
L = json.load(open(P))
c = mcpcall.Client()
try:
    sid = json.loads(c.call("list_roblox_studios", {}))["studios"][0]["id"]
    for k, v in L.items():
        if v.get("assetId") and v.get("moderation") != "Approved":
            out = c.call("open_cloud_invoke", {"studio_id": sid, "method": "GET", "endpoint": f"/assets/v1/assets/{v['assetId']}", "scopes": ["asset:read"]})
            i = out.find("{")
            d = json.loads(out[i:]) if i >= 0 else {}
            st = (d.get("moderationResult") or {}).get("moderationState")
            if st:
                v["moderation"] = st
            print(k, v.get("moderation"))
finally:
    c.close()
json.dump(L, open(P, "w"), indent=1, sort_keys=True)
