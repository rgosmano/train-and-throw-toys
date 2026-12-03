"""Build the 14 tintable Toy Box tiles. Run with Python, NumPy, SciPy and Pillow."""

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage


SIZE = 512
OUT = Path(__file__).resolve().parents[2] / "art" / "exports" / "textures"
Y, X = np.indices((SIZE, SIZE), dtype=float)
TAU = 2 * np.pi


def soften(layer, radius):
    return ndimage.gaussian_filter(layer.astype(float), radius, mode="wrap")


def noise(rng, sigma):
    field = soften(rng.standard_normal((SIZE, SIZE)), sigma)
    return (field - field.mean()) / field.std()


def smoothstep(start, end, value):
    t = np.clip((value - start) / (end - start), 0, 1)
    return t * t * (3 - 2 * t)


def periodic_distance(mask):
    field = ndimage.distance_transform_edt(np.tile(mask, (3, 3)))
    return field[SIZE:2 * SIZE, SIZE:2 * SIZE]


def relief(distance, bevel):
    """Distance is positive inside the stamp and negative outside it."""
    return smoothstep(-0.5, bevel, distance)


def shade(height):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 0.5
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 0.5
    return 33 * (dx * 0.65 + dy * 0.85) / np.sqrt(1 + dx**2 + dy**2)


def cast(mask, offset, blur):
    """Shadow cast from the relief toward the lower right."""
    return np.roll(soften(mask, blur), (offset, round(offset * .68)), (0, 1))


def image_from(values):
    return Image.fromarray(np.uint8(np.clip(values, 0, 255).round()))


def signed(mask):
    mask = np.asarray(mask, dtype=bool)
    return ndimage.distance_transform_edt(mask) - ndimage.distance_transform_edt(~mask)


def cubic(start, ctrl1, ctrl2, end, steps=24):
    t = np.linspace(0, 1, steps)[:, None]
    return ((1-t)**3 * start + 3*(1-t)**2*t * ctrl1
            + 3*(1-t)*t**2 * ctrl2 + t**3 * end)


def bezier(start, segments):
    result = [np.array(start)]
    for a, b, c in segments:
        result.extend(cubic(result[-1], np.array(a), np.array(b), np.array(c))[1:])
    return np.array(result)


def stroke(canvas, points, width, rounded=True):
    points = [tuple(np.round(p).astype(int)) for p in points]
    draw = ImageDraw.Draw(canvas)
    draw.line(points, width=width, fill=255, joint="curve")
    if rounded:
        r = (width - 1) / 2
        for x, y in (points[0], points[-1]):
            draw.ellipse((x-r, y-r, x+r, y+r), fill=255)


def puzzle_distance():
    # A cut crosses each UV boundary. Repeat the same cut on both edges,
    # including the returning undercut under each mushroom-shaped foam tab.
    cut = Image.new("L", (SIZE, SIZE))
    knob = bezier((-39, 0), [
        ((-25, 0), (-16, -2), (-18, -9)),
        ((-31, -29), (-19, -42), (0, -42)),
        ((19, -42), (31, -29), (18, -9)),
        ((16, -2), (25, 0), (39, 0)),
    ])
    for vertical in (False, True):
        chain = [(0, 0)]
        for center, sign in [(100, 1), (256, -1), (412, 1)]:
            chain.extend([(center+x, sign*y*(1 if vertical else -1)) for x, y in knob])
        chain.append((SIZE, 0))
        chain = np.array(chain)
        for edge in (0, SIZE):
            points = chain + (0, edge)
            stroke(cut, points[:, ::-1] if vertical else points, 1, False)
    return periodic_distance(np.asarray(cut) == 0)


def foam_stamp(kind):
    if kind == "a":
        return 109 - np.hypot(X-256, Y-256)
    canvas = Image.new("L", (SIZE, SIZE))
    if kind == "b":
        angle = np.arange(10) * np.pi / 5 - np.pi / 2
        radius = np.tile([132, 62], 5)
        points = list(zip(256+radius*np.cos(angle), 261+radius*np.sin(angle)))
        ImageDraw.Draw(canvas).polygon(points, fill=255)
        return signed(soften(np.array(canvas), 6) > 120)
    pad = bezier((166, 292), [
        ((173, 269), (199, 251), (216, 226)),
        ((235, 200), (271, 200), (291, 224)),
        ((306, 244), (339, 268), (348, 295)),
        ((361, 328), (342, 350), (318, 352)),
        ((294, 355), (276, 343), (256, 342)),
        ((235, 341), (215, 357), (193, 352)),
        ((166, 348), (154, 326), (166, 292)),
    ])
    ImageDraw.Draw(canvas).polygon([tuple(p) for p in pad], fill=255)
    toes = np.asarray(canvas).copy() > 0
    for x, y, a, b, tilt in [(166, 228, 24, 35, -31), (222, 182, 27, 40, -14),
                              (289, 181, 26, 40, 14), (344, 226, 24, 35, 31)]:
        t = np.deg2rad(tilt)
        dx, dy = X-x, Y-y
        toes |= ((dx*np.cos(t)+dy*np.sin(t))/a)**2 + ((dy*np.cos(t)-dx*np.sin(t))/b)**2 < 1
    return signed(toes)


def playmat(kind, cut_distance):
    rng = np.random.default_rng(110)
    stamp_distance = foam_stamp(kind)
    stamp = relief(stamp_distance, 10)
    join = 1 - smoothstep(0, 9, cut_distance)
    foam = 2.2*noise(rng, .65) + 1.3*noise(rng, 3.5) + noise(rng, 17)*.85
    foam -= np.maximum(noise(rng, 1.15)-1.35, 0)*5
    # An inset parallel outline is molded around the central raised icon.
    contour = np.exp(-((stamp_distance+9)/2.4)**2)
    height = 11*stamp - 5*join - 1.3*contour
    value = 217 + foam + 14*stamp - 23*join - 6*contour + shade(height)
    value -= 20*cast(stamp, 5, 3)*(1-stamp)
    if kind == "a":
        # A fine molded scoring line reinforces the circular silhouette.
        value -= 4*np.exp(-((stamp_distance-17)/1.9)**2)
    return image_from(value)


def glyph(letter):
    """Original rounded, slab-ended toy lettering on a common construction grid."""
    image = Image.new("L", (SIZE, SIZE))
    def line(*points):
        stroke(image, points, 46)
    def curve(start, segments):
        stroke(image, bezier(start, segments), 46)
    if letter == "A":
        line((162,365),(243,148),(267,148),(350,365))
        line((196,290),(317,290))
    elif letter == "B":
        line((183,148),(183,365))
        curve((183,148), [((219,148),(241,148),(260,148)),
              ((343,148),(351,245),(260,251)),((366,252),(356,365),(265,365)),
              ((245,365),(211,365),(183,365))])
        line((183,251),(257,251))
    elif letter == "C":
        curve((331,176), [((309,146),(278,140),(249,145)),
              ((144,155),(144,355),(247,366)),((286,371),(315,357),(334,333))])
    elif letter == "D":
        line((179,148),(179,365))
        curve((179,148), [((205,148),(219,148),(245,148)),
              ((369,148),(370,365),(245,365)),((218,365),(205,365),(179,365))])
    elif letter in ("E", "F"):
        line((190,365),(190,148),(329,148))
        line((191,250),(303,250))
        if letter == "E":
            line((190,365),(329,365))
    elif letter == "G":
        curve((331,174), [((312,148),(280,141),(249,145)),
              ((141,157),(145,352),(246,366)),((285,371),(314,358),(334,343))])
        line((334,343),(334,264),(274,264))
    elif letter == "H":
        line((175,148),(175,365))
        line((337,148),(337,365))
        line((175,255),(337,255))
    return signed(soften(np.asarray(image), 3.5) > 128)


def wood_block(letter=None):
    rng = np.random.default_rng(402)
    # Periodic growth lines bend on the flat sawn face. Direction reverses
    # on the side rails where separate lengths of wood meet at a miter.
    u, v = X/SIZE, Y/SIZE
    def grain(u, v):
        arc = .63*np.sin(TAU*u+.32) + .35*np.sin(TAU*(u+v)*2+.7)
        phase = TAU*(v*13 + arc + .06*np.sin(6*TAU*u))
        return (1.85*np.sin(phase) - 4.7*((1+np.cos(phase))/2)**7
                + 1.1*np.sin(2.28*np.sin(phase)+TAU*38*v+arc))
    qx, qy = np.abs(X-255.5)-201, np.abs(Y-255.5)-201
    frame_distance = 47 - np.hypot(np.maximum(qx,0),np.maximum(qy,0)) - np.minimum(np.maximum(qx,qy),0)
    border = relief(np.minimum(frame_distance, 32-frame_distance), 7)
    basegrain = grain(u, v)
    railgrain = np.where(np.abs(X-255.5) > np.abs(Y-255.5), grain(v,u), basegrain)
    value = 207 + basegrain*(1-border) + railgrain*border*.67
    value += noise(rng, .7)*1.45 + noise(rng, 9)*.9
    value += 21*border + shade(10*border) - 23*cast(border, 5, 3)*(1-border)
    # Narrow router groove just inside the raised rim.
    groove = np.exp(-((frame_distance-42)/2.0)**2)
    value -= 10*groove
    if letter:
        d = glyph(letter)
        top = relief(d, 9)
        value += 32*top + shade(15*top) - 34*cast(top, 7, 3.8)*(1-top)
        value -= 6*np.exp(-((d+3)/2.0)**2)
    return image_from(value)


def felt():
    rng = np.random.default_rng(715)
    fibers = Image.new("L", (SIZE, SIZE), 128)
    draw = ImageDraw.Draw(fibers)
    for _ in range(9100):
        x, y = rng.uniform(0, SIZE, 2)
        angle = rng.uniform(0,TAU)
        length = rng.uniform(3,15)
        dx, dy = length*np.cos(angle), length*np.sin(angle)
        bow = rng.uniform(-.18,.18)
        tone = int(rng.integers(65,192))
        pts = np.array([(x,y), (x+dx*.5-dy*bow, y+dy*.5+dx*bow), (x+dx,y+dy)])
        # Paint crossing fibers in the matching position on the opposite edge.
        xcopies = [0] + ([SIZE] if pts[:,0].min() < 1 else []) + ([-SIZE] if pts[:,0].max() >= SIZE-1 else [])
        ycopies = [0] + ([SIZE] if pts[:,1].min() < 1 else []) + ([-SIZE] if pts[:,1].max() >= SIZE-1 else [])
        for sx in xcopies:
            for sy in ycopies:
                draw.line([tuple(p) for p in pts+(sx,sy)], fill=tone, width=1)
    pile = np.asarray(fibers).astype(float)-128
    value = 220 + 3.3*noise(rng,4) + 2.1*noise(rng,15) + 3*noise(rng,.6)
    value += .22*soften(pile,.48) + .055*np.roll(pile,1,0)
    return image_from(value)


def crayon():
    rng = np.random.default_rng(830)
    # One broad slanted printed band followed by two fine rules on wax paper.
    t = (Y + X*.5 + 4*np.sin(TAU*2*X/SIZE)) % 128
    def band(start,end):
        return smoothstep(start-.7,start+.7,t)*(1-smoothstep(end-.7,end+.7,t))
    wide, rule, fine = band(17,50), band(58,64), band(72,75)
    tooth = 2*noise(rng,.58)+1.2*noise(rng,3)+.7*noise(rng,15)
    ink = wide+rule+fine
    return image_from(234 + tooth - 44*wide - 43*rule - 33*fine
                      + ink*np.maximum(noise(rng,.74)-.9,0)*4.5)


def main():
    OUT.mkdir(exist_ok=True, parents=True)
    cuts = puzzle_distance()
    for kind in "abc":
        playmat(kind, cuts).save(OUT / f"playmat_{kind}.png")
    for letter in "ABCDEFGH":
        wood_block(letter).save(OUT / f"block_{letter}.png")
    wood_block().save(OUT / "block_plain.png")
    felt().save(OUT / "felt.png")
    crayon().save(OUT / "crayon.png")


if __name__ == "__main__":
    main()
