"""Mirror src/ into the open Roblox Studio place through StudioMCP (no Rojo, no pasting in chat).

  python tools/studio/sync.py            # sync every file whose checksum differs
  python tools/studio/sync.py --all      # force every file
  python tools/studio/sync.py run <file.luau> [Edit|Server|Client]   # execute a Luau file in Studio

Mapping:
  src/shared/X.luau              -> ReplicatedStorage.Shared.X            (ModuleScript)
  src/server/init.server.luau    -> ServerScriptService.Server            (Script)
  src/server/Services/X.luau     -> ServerScriptService.Server.Services.X (ModuleScript)
  src/client/init.client.luau    -> StarterPlayer.StarterPlayerScripts.Client (LocalScript)
  src/client/Controllers/X.luau  -> ...Client.Controllers.X               (ModuleScript)
Each file is verified by byte length + Adler-32 computed inside Studio.
"""
import os, sys, zlib, json, re
sys.path.insert(0, os.path.dirname(__file__))
import mcpcall

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "src")

ADLER = r"""
local function adler(s)
  local a, b = 1, 0
  for i = 1, #s do a = (a + string.byte(s, i)) % 65521; b = (b + a) % 65521 end
  return b * 65536 + a
end
"""

def studio_id(c):
    data = json.loads(c.call("list_roblox_studios", {}))
    return data["studios"][0]["id"]

def targets():
    out = []
    for rel, cls, path in [
        ("shared", "ModuleScript", ["ReplicatedStorage", "Shared"]),
        ("server/Services", "ModuleScript", ["ServerScriptService", "Server", "Services"]),
        ("client/Controllers", "ModuleScript", ["StarterPlayer", "StarterPlayerScripts", "Client", "Controllers"]),
    ]:
        d = os.path.join(SRC, rel)
        if os.path.isdir(d):
            for f in sorted(os.listdir(d)):
                if f.endswith(".luau"):
                    out.append((os.path.join(d, f), cls, path + [f[:-5]]))
    out.insert(0, (os.path.join(SRC, "client", "init.client.luau"), "LocalScript",
                   ["StarterPlayer", "StarterPlayerScripts", "Client"]))
    out.insert(0, (os.path.join(SRC, "server", "init.server.luau"), "Script", ["ServerScriptService", "Server"]))
    return [t for t in out if os.path.exists(t[0])]

def longstr(s):
    n = 0
    while ("]" + "=" * n + "]") in s:
        n += 1
    return "[" + "=" * n + "[\n" + s + "]" + "=" * n + "]"   # leading newline is dropped by Lua

def luau_path(path, cls_last):
    # find-or-create each segment; services first, then Folders (or the script itself for the last)
    lines = [f'local node = game:GetService("{path[0]}")']
    for i, seg in enumerate(path[1:], 1):
        last = i == len(path) - 1
        lines.append(f'do local ch = node:FindFirstChild("{seg}")')
        if last:
            lines.append(f'  if ch and ch.ClassName ~= "{cls_last}" then ch:Destroy(); ch = nil end')
            lines.append(f'  if not ch then ch = Instance.new("{cls_last}"); ch.Name = "{seg}"; ch.Parent = node end')
        else:
            lines.append(f'  if not ch then ch = Instance.new("Folder"); ch.Name = "{seg}"; ch.Parent = node end')
        lines.append('  node = ch end')
    return "\n".join(lines)

def checksum(b):
    return len(b), zlib.adler32(b) & 0xFFFFFFFF

def remote_sums(c, sid, items):
    code = ADLER + "local r = {}\n"
    for f, cls, path in items:
        expr = 'game:GetService("%s")' % path[0] + "".join(':FindFirstChild("%s")' % s if True else "" for s in [])
        chain = 'game:GetService("%s")' % path[0]
        for s in path[1:]:
            chain = f'({chain} and {chain}:FindFirstChild("{s}"))'
        code += f'do local x = {chain}; r["{"/".join(path)}"] = x and (#x.Source .. ":" .. adler(x.Source)) or "none" end\n'
    code += 'return game:GetService("HttpService"):JSONEncode(r)'
    out = c.call("execute_luau", {"code": code, "datamodel_type": "Edit", "studio_id": sid})
    m = re.search(r"\{.*\}", out, re.S)
    return json.loads(m.group(0)) if m else {}

def sync(force=False):
    c = mcpcall.Client()
    try:
        sid = studio_id(c)
        items = targets()
        sums = {} if force else remote_sums(c, sid, items)
        changed = 0
        for f, cls, path in items:
            b = open(f, "rb").read().replace(b"\r\n", b"\n")
            ln, ad = checksum(b)
            key = "/".join(path)
            if sums.get(key) == f"{ln}:{ad}":
                continue
            src = b.decode("utf-8")
            code = luau_path(path, cls) + "\nnode.Source = " + longstr(src) + "\n" + ADLER + \
                "return #node.Source .. ':' .. adler(node.Source)"
            out = c.call("execute_luau", {"code": code, "datamodel_type": "Edit", "studio_id": sid}, timeout=240)
            ok = f"{ln}:{ad}" in out
            changed += 1
            print(("OK   " if ok else "FAIL ") + key + ("" if ok else "  -> " + out[:300]))
        print(f"{changed} file(s) synced, {len(items) - changed} unchanged")
    finally:
        c.close()

def run(file, dm="Edit"):
    c = mcpcall.Client()
    try:
        sid = studio_id(c)
        code = open(file, encoding="utf-8").read()
        # "--@include other.luau" lines pull in a module file (as a local block), since run sends one chunk
        import re as _re
        def _inc(mo):
            path = os.path.join(os.path.dirname(file), mo.group(2))
            body = open(path, encoding="utf-8").read()
            return "local " + mo.group(1) + " = (function()" + chr(10) + body + chr(10) + "end)()"
        code = _re.sub(r"^--@include (\w+) = (\S+)\s*$", _inc, code, flags=_re.M)
        print(c.call("execute_luau", {"code": code, "datamodel_type": dm, "studio_id": sid}, timeout=600))
    finally:
        c.close()

if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "run":
        run(sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else "Edit")
    else:
        sync("--all" in sys.argv)
