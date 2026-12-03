"""Insert uploaded Codex models into Studio as clean, correctly assembled templates.

  python tools/studio/install_assets.py [--only Bunny] [--force]

For each approved Model in art/uploaded_assets.json:
  * insert it (insert_asset) into ServerStorage.ImportTmp
  * place every MeshPart at its exact position from the source GLB (node translation + mesh bbox centre),
    identity rotation (the importer keeps each mesh in its native glTF axes), so the importer's random
    position/yaw is undone
  * tag each part with a "Pivot" attribute (the joint position from the GLB node = Codex manifest pivot)
  * drop the package link (local template copy) and file it under:
      animals   -> ReplicatedStorage.AnimalMeshes.<Id>
      toys      -> ReplicatedStorage.ToyMeshes.<Id>
      gym       -> ReplicatedStorage.GymMeshes.<Station_Tier>  (clients swap tiers locally)
      buildings -> ServerStorage.Props.Buildings.<Name>
"""
import json, os, struct, sys
sys.path.insert(0, os.path.dirname(__file__))
import mcpcall

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
LEDGER = os.path.join(ROOT, "art", "uploaded_assets.json")
DEST = {"animals": ("ReplicatedStorage", "AnimalMeshes"), "toys": ("ReplicatedStorage", "ToyMeshes"),
        "gym": ("ReplicatedStorage", "GymMeshes"), "buildings": ("ServerStorage", "Props/Buildings"),
        "props": ("ServerStorage", "Props/Props")}

def quat_rot(q, v):
    x, y, z, w = q
    # v' = v + 2w(q×v) + 2 q×(q×v)
    cx = (y * v[2] - z * v[1], z * v[0] - x * v[2], x * v[1] - y * v[0])
    cc = (y * cx[2] - z * cx[1], z * cx[0] - x * cx[2], x * cx[1] - y * cx[0])
    return [v[i] + 2 * w * cx[i] + 2 * cc[i] for i in range(3)]

def glb_parts(path):
    """name -> (centre, pivot) in model space, walking the node hierarchy (translations/rotations/scales)."""
    b = open(path, "rb").read()
    ln = struct.unpack_from("<I", b, 12)[0]
    g = json.loads(b[20:20 + ln])
    nodes = g["nodes"]
    out = {}

    def walk(i, parentT, parentR, parentS):
        n = nodes[i]
        t = n.get("translation", [0, 0, 0])
        r = n.get("rotation", [0, 0, 0, 1])
        s = n.get("scale", [1, 1, 1])
        wt = [parentT[k] + v for k, v in enumerate(quat_rot(parentR, [t[j] * parentS[j] for j in range(3)]))]
        # compose rotations (parent * local)
        x1, y1, z1, w1 = parentR
        x2, y2, z2, w2 = r
        wr = [w1 * x2 + x1 * w2 + y1 * z2 - z1 * y2, w1 * y2 - x1 * z2 + y1 * w2 + z1 * x2,
              w1 * z2 + x1 * y2 - y1 * x2 + z1 * w2, w1 * w2 - x1 * x2 - y1 * y2 - z1 * z2]
        ws = [parentS[j] * s[j] for j in range(3)]
        if "mesh" in n:
            mn, mx = [1e9] * 3, [-1e9] * 3
            for prim in g["meshes"][n["mesh"]]["primitives"]:
                acc = g["accessors"][prim["attributes"]["POSITION"]]
                mn = [min(mn[j], acc["min"][j]) for j in range(3)]
                mx = [max(mx[j], acc["max"][j]) for j in range(3)]
            c = [(mn[j] + mx[j]) / 2 * ws[j] for j in range(3)]
            centre = [wt[j] + v for j, v in enumerate(quat_rot(wr, c))]
            out[n.get("name", f"node{i}")] = {"c": [round(v, 5) for v in centre], "p": [round(v, 5) for v in wt]}
        for ch in n.get("children", []):
            walk(ch, wt, wr, ws)

    for i in g["scenes"][g.get("scene", 0)]["nodes"]:
        walk(i, [0, 0, 0], [0, 0, 0, 1], [1, 1, 1])
    return out

LUAU = r'''
local HttpService = game:GetService("HttpService")
local info = HttpService:JSONDecode([==[%s]==])
local tmp = game.ServerStorage:FindFirstChild("ImportTmp")
local src = tmp and tmp:FindFirstChild(info.tmpName)
if not src then return "missing inserted model " .. info.tmpName end
local svc = game:GetService(info.service)
local parent = svc
for seg in string.gmatch(info.folder, "[^/]+") do
  local f = parent:FindFirstChild(seg) or Instance.new("Folder")
  f.Name = seg
  f.Parent = parent
  parent = f
end
local old = parent:FindFirstChild(info.name)
if old then old:Destroy() end
local m = Instance.new("Model")
m.Name = info.name
m:SetAttribute("AssetId", info.assetId)
local placed, missing = 0, {}
for _, d in src:GetDescendants() do
  if d:IsA("MeshPart") then
    -- glowing models import with a PBR SurfaceAppearance (+ emissive map) whose TexturePack upload fails in
    -- Team Create ("Referenced Asset 3 is NOT found"); use the plain colour texture like every other model
    local sa = d:FindFirstChildOfClass("SurfaceAppearance")
    if sa then
      if sa.ColorMap ~= "" then d.TextureID = sa.ColorMap end
      sa:Destroy()
    end
    local key = d.Name
    local pd = info.parts[key]
    if not pd then
      -- importer may rename to the mesh data name; match loosely
      for k, v in info.parts do if string.find(key, k, 1, true) or string.find(k, key, 1, true) then key, pd = k, v break end end
    end
    if pd then
      d.Name = key
      -- the importer stores each mesh turned 180 deg about Y; undo it so faces point forward (-Z)
      d.CFrame = CFrame.new(pd.c[1], pd.c[2], pd.c[3]) * CFrame.Angles(0, math.pi, 0)
      d:SetAttribute("Pivot", Vector3.new(pd.p[1], pd.p[2], pd.p[3]))
      d.Anchored = true
      d.CanCollide = false
      d.Parent = m
      placed += 1
    else
      table.insert(missing, d.Name)
    end
  end
end
src:Destroy()
m.Parent = parent
return string.format("%%s placed=%%d expected=%%d missing=%%s", info.name, placed, info.count, table.concat(missing, ","))
'''

def main():
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else None
    force = "--force" in sys.argv
    ledger = json.load(open(LEDGER))
    c = mcpcall.Client()
    try:
        sid = json.loads(c.call("list_roblox_studios", {}))["studios"][0]["id"]
        have = c.call("execute_luau", {"studio_id": sid, "datamodel_type": "Edit", "code": r'''
local t = {}
for _, path in { {game.ReplicatedStorage, "AnimalMeshes"}, {game.ReplicatedStorage, "ToyMeshes"} } do
  local f = path[1]:FindFirstChild(path[2]); if f then for _, m in f:GetChildren() do t[#t+1] = m.Name end end end
local p = game.ServerStorage:FindFirstChild("Props")
if p then for _, f in p:GetChildren() do for _, m in f:GetChildren() do t[#t+1] = m.Name end end end
return table.concat(t, ",")'''})
        have = set(have.replace('"', "").split(","))
        for key, rec in sorted(ledger.items()):
            sub, name = key.split("/", 1)
            if sub not in DEST or not rec.get("assetId") or rec.get("moderation") != "Approved":
                continue
            if only and name != only:
                continue
            if name in have and not force:
                continue
            parts = glb_parts(os.path.join(ROOT, rec["file"]))
            tmpName = "Tmp_" + name
            r = c.call("insert_asset", {"studio_id": sid, "assetId": str(rec["assetId"]), "assetType": "Model",
                                        "assetName": tmpName, "parentPath": "game.ServerStorage.ImportTmp"})
            if '"success"' not in r:
                # ImportTmp may not exist yet
                c.call("execute_luau", {"studio_id": sid, "datamodel_type": "Edit", "code":
                    'local f = game.ServerStorage:FindFirstChild("ImportTmp") or Instance.new("Folder"); f.Name = "ImportTmp"; f.Parent = game.ServerStorage'})
                r = c.call("insert_asset", {"studio_id": sid, "assetId": str(rec["assetId"]), "assetType": "Model",
                                            "assetName": tmpName, "parentPath": "game.ServerStorage.ImportTmp"})
            service, folder = DEST[sub]
            info = {"tmpName": tmpName, "service": service, "folder": folder, "name": name, "assetId": str(rec["assetId"]),
                    "parts": parts, "count": len(parts)}
            print(c.call("execute_luau", {"studio_id": sid, "datamodel_type": "Edit", "code": LUAU % json.dumps(info)}))
    finally:
        c.close()

if __name__ == "__main__":
    main()
