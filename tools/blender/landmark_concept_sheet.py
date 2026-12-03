"""Assemble and validate the eleven Job K renders using Pillow."""
import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art/concepts/landmarks"
config = (ROOT / "src/shared/Config.luau").read_text(encoding="utf8")
zones = config.split("Config.Zones = {")[1].split("\n}")[0]
names = re.findall(r'name = "([^"]+)"', zones)
assert len(names) == 11

tile, margin, gap, caption = 416, 32, 20, 57
width = 2 * margin + 4 * tile + 3 * gap
height = 2 * margin + 3 * (tile + caption) + 2 * gap
sheet = Image.new("RGB", (width, height), "#f6f5f0")
draw = ImageDraw.Draw(sheet)
font_path = Path("C:/Windows/Fonts/segoeuib.ttf")
font = ImageFont.truetype(str(font_path), 25) if font_path.exists() else ImageFont.load_default(size=25)

for n, name in enumerate(names):
    row, col = divmod(n, 4)
    x = margin + (tile + gap) * col
    if row == 2:
        x += (tile + gap) // 2
    y = margin + row * (tile + caption + gap)
    file = OUT / f"{n+1}_{name.replace(' ', '')}.png"
    with Image.open(file) as image:
        assert image.size == (1024, 1024) and image.format == "PNG", file
        sheet.paste(image.convert("RGB").resize((tile, tile), Image.Resampling.LANCZOS), (x, y))
    draw.text((x+tile//2, y+tile+caption//2), name, font=font, fill="#263a3a", anchor="mm")

sheet.save(OUT / "landmarks_contact.png")
print(f"Verified {len(names)} square 1024px PNGs. Contact sheet {width} x {height}.")
