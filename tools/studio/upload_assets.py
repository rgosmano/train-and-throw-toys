"""Upload the textured Codex models + chosen footsteps through Open Cloud (via the local StudioMCP client).

  python tools/studio/upload_assets.py --only Bunny     # one test upload
  python tools/studio/upload_assets.py                  # everything not yet in the ledger

Resumable and idempotent: every created asset is written to art/uploaded_assets.json the moment the upload
returns, and anything already in that ledger (even if still under moderation) is never uploaded again.
"""
import json, os, sys, time
sys.path.insert(0, os.path.dirname(__file__))
import mcpcall

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
LEDGER = os.path.join(ROOT, "art", "uploaded_assets.json")
USER_ID = "11971893706"

FOOTSTEPS = {"stepPaws": "paws_2", "stepHooves": "hooves_2", "stepHeavy": "heavy_1", "stepWaddle": "waddle_1", "stepWings": "wings_2"}

def jobs():
    out = []
    tex = os.path.join(ROOT, "art", "exports_tex")
    for sub in ("animals", "toys", "gym", "buildings"):
        d = os.path.join(tex, sub)
        for f in sorted(os.listdir(d)):
            if f.endswith(".glb"):
                out.append((f"{sub}/{f[:-4]}", "Model", os.path.join(d, f), f"TTTA {sub[:-1]} {f[:-4]}"))
    props = os.path.join(tex, "props")
    if os.path.isdir(props):
        for f in sorted(os.listdir(props)):
            if f.endswith(".glb"):
                out.append((f"props/{f[:-4]}", "Model", os.path.join(props, f), f"TTTA prop {f[:-4]}"))
    for sub in ("ui", "textures"):
        d = os.path.join(ROOT, "art", "exports", sub)
        if os.path.isdir(d):
            for f in sorted(os.listdir(d)):
                if f.endswith(".png"):
                    out.append((f"{sub}/{f[:-4]}", "Image", os.path.join(d, f), f"TTTA {sub} {f[:-4]}"))
    for key, take in FOOTSTEPS.items():
        out.append((f"audio/{key}", "Audio", os.path.join(ROOT, "art", "audio", "footsteps", "final", take + ".ogg"), f"TTTA footsteps {take}"))
    return out

def load():
    return json.load(open(LEDGER)) if os.path.exists(LEDGER) else {}

def save(ledger):
    json.dump(ledger, open(LEDGER, "w"), indent=1, sort_keys=True)

def parse(out):
    i = out.find("{")
    try:
        return json.loads(out[i:]) if i >= 0 else {}
    except Exception:
        return {}

def main():
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else None
    ledger = load()
    c = mcpcall.Client()
    raw_call = c.call
    state = {"sid": None}

    def call(tool, args, timeout=180):
        # re-find the Studio instance if it was reopened/republished mid-run (its id changes)
        if tool != "list_roblox_studios":
            args = dict(args, studio_id=state["sid"])
        out = raw_call(tool, args, timeout)
        if "not connected" in out and tool != "list_roblox_studios":
            state["sid"] = json.loads(raw_call("list_roblox_studios", {}))["studios"][0]["id"]
            args["studio_id"] = state["sid"]
            out = raw_call(tool, args, timeout)
        return out
    c.call = call
    try:
        sid = state["sid"] = json.loads(c.call("list_roblox_studios", {}))["studios"][0]["id"]
        for key, kind, path, name in jobs():
            if only and not key.endswith("/" + only):
                continue
            if key in ledger and ledger[key].get("assetId"):
                continue
            if key in ledger and ledger[key].get("operation"):
                op = ledger[key]["operation"]  # created earlier but never finished polling: poll, never re-upload
            else:
                req = {"assetType": kind, "displayName": name[:50], "description": "Train & Throw Toys for Animals asset",
                       "creationContext": {"creator": {"userId": USER_ID}}}
                out = c.call("open_cloud_invoke", {"studio_id": sid, "method": "POST", "endpoint": "/assets/v1/assets",
                                                   "body": json.dumps({"request": req}),
                                                   "files": [{"name": "fileContent", "path": path}],
                                                   "scopes": ["asset:read", "asset:write"]}, timeout=300)
                data = parse(out)
                op = data.get("operationId") or (data.get("path", "").split("/")[-1] if data.get("path") else None)
                if not op:
                    print("FAIL", key, out[:400])
                    if "not been granted" in out or "upload" in out.lower() and "director" in out.lower():
                        break
                    continue
                ledger[key] = {"operation": op, "file": os.path.relpath(path, ROOT)}
                save(ledger)
            for _ in range(60):
                st = parse(c.call("open_cloud_invoke", {"studio_id": sid, "method": "GET", "endpoint": f"/assets/v1/operations/{op}", "scopes": ["asset:read"]}))
                if st.get("done"):
                    resp = st.get("response", {})
                    ledger[key].update({"assetId": resp.get("assetId"), "moderation": (resp.get("moderationResult") or {}).get("moderationState")})
                    save(ledger)
                    break
                time.sleep(3)
            print(("OK   " if ledger[key].get("assetId") else "WAIT ") + key, ledger[key].get("assetId"), ledger[key].get("moderation"))
    finally:
        c.close()

if __name__ == "__main__":
    main()
