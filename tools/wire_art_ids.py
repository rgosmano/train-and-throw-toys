"""Write uploaded Codex art ids (art/uploaded_assets.json) into src/shared/Config.luau.
Textures -> Config.WorldArt, banner ribbons -> Config.UIBanners, lucky paw -> Config.UIIcons.LuckyPaw,
header stripes / meter frame -> Config.UIArt. Only Approved assets are used.
"""
import json, os, re
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
L = json.load(open(os.path.join(ROOT, "art", "uploaded_assets.json")))
def aid(key):
    v = L.get(key)
    return f"rbxassetid://{v['assetId']}" if v and v.get("assetId") and v.get("moderation") == "Approved" else ""
p = os.path.join(ROOT, "src", "shared", "Config.luau")
s = open(p, encoding="utf-8").read()
playmat = [aid(f"textures/playmat_{x}") for x in "abc"]
letters = [aid(f"textures/block_{x}") for x in "ABCDEFGH"]
def lua_list(xs):
    xs = [x for x in xs if x]
    return "{ " + ", ".join(f'"{x}"' for x in xs) + " }" if xs else "{}"
s = re.sub(r"playmat = \{[^}]*\},", f"playmat = {lua_list(playmat)},", s, count=1)
s = re.sub(r"blockLetters = \{[^}]*\},", f"blockLetters = {lua_list(letters)},", s, count=1)
s = re.sub(r'felt = "[^"]*",', f'felt = "{aid("textures/felt")}",', s, count=1)
s = re.sub(r'crayon = "[^"]*",', f'crayon = "{aid("textures/crayon")}",', s, count=1)
banners = [aid(f"ui/banner_{x}") for x in ("lucky", "superlucky", "insane", "legendary")]
s = re.sub(r"Config\.UIBanners = \{[^}]*\}", "Config.UIBanners = { " + ", ".join(f'"{b}"' for b in banners) + " }", s, count=1)
s = re.sub(r'LuckyPaw = "[^"]*"', f'LuckyPaw = "{aid("ui/lucky_paw")}"', s, count=1)
if "Config.UIArt" not in s:
    s = s.replace("\nreturn Config", '\nConfig.UIArt = { headerStripes = "", meterFrame = "" }\n\nreturn Config')
s = re.sub(r'headerStripes = "[^"]*"', f'headerStripes = "{aid("ui/header_stripes")}"', s, count=1)
s = re.sub(r'meterFrame = "[^"]*"', f'meterFrame = "{aid("ui/meter_frame")}"', s, count=1)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("playmat", sum(1 for x in playmat if x), "letters", sum(1 for x in letters if x), "banners", sum(1 for b in banners if b),
      "paw", bool(aid("ui/lucky_paw")), "stripes", bool(aid("ui/header_stripes")), "meter", bool(aid("ui/meter_frame")))
