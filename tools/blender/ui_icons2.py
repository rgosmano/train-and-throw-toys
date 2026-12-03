"""Draw the second HUD icon set. Run with Python, Pillow, and NumPy."""

from contextlib import contextmanager
from functools import lru_cache
from math import ceil, cos, hypot, pi, sin
from pathlib import Path
import re

import numpy as np
from PIL import Image, ImageChops, ImageColor, ImageDraw, ImageFont


OUT = Path(__file__).resolve().parents[2] / "art/exports/ui"
SCALE = 4
SIZE = 256 * SCALE
INK = "#260512"
GOLD = ("#fff375", "#ffca0f", "#f69c04")
STEEL = ("#e7f8ff", "#acc9de", "#7296af")
RED = ("#ffb695", "#ff5945", "#dd3432")
GREEN = ("#c5f948", "#80d811", "#46ae0c")


@lru_cache(maxsize=None)
def path_points(path):
    """Flatten the single closed or open contour used by each hand-drawn detail."""
    tokens = iter(re.findall(r"[MLQCZ]|-?\d+(?:\.\d+)?", path))
    points = []
    for op in tokens:
        if op == "Z":
            points.append(points[0])
            continue
        count = {"M": 1, "L": 1, "Q": 2, "C": 3}[op]
        control = [(float(next(tokens)), float(next(tokens))) for _ in range(count)]
        if count == 1:
            points.append(control[0])
            continue
        chain = [points[-1], *control]
        steps = max(6, ceil(sum(hypot(b[0]-a[0], b[1]-a[1])
                                for a, b in zip(chain, chain[1:])) / 3))
        for i in range(1, steps + 1):
            t = i / steps
            curve = chain
            while len(curve) > 1:
                curve = [((1-t)*a[0]+t*b[0], (1-t)*a[1]+t*b[1])
                         for a, b in zip(curve, curve[1:])]
            points.append(curve[0])
    return points


def ellipse(x, y, rx, ry, angle=0):
    a = angle * pi / 180
    result = []
    for i in range(121):
        t = i*pi/60
        u, v = rx*cos(t), ry*sin(t)
        result.append((x+u*cos(a)-v*sin(a), y+u*sin(a)+v*cos(a)))
    return result


def rounded(vertices, fraction=.17):
    """Ease both corners of every gear tooth and star point."""
    out = []
    for i, p in enumerate(vertices):
        prev, nxt = vertices[i-1], vertices[(i+1) % len(vertices)]
        a, b = [tuple(p[j]*(1-fraction)+q[j]*fraction for j in (0, 1))
                for q in (prev, nxt)]
        for t in np.linspace(0, 1, 9):
            out.append(tuple((1-t)**2*a[j]+2*t*(1-t)*p[j]+t*t*b[j] for j in (0, 1)))
    return out


def gradient(colors, w, h):
    stops = np.array([ImageColor.getrgb(c) for c in colors])
    t = (.32*np.linspace(0, 1, w)[None, :] + .68*np.linspace(0, 1, h)[:, None])
    rgb = [np.interp(t, np.linspace(0, 1, len(stops)), channel) for channel in stops.T]
    return Image.fromarray(np.stack(rgb, axis=-1).astype("uint8")).convert("RGBA")


class Canvas:
    def __init__(self):
        self.image = Image.new("RGBA", (SIZE, SIZE))
        self.clip = None

    def coords(self, shape, dx=0, dy=0):
        pts = path_points(shape) if isinstance(shape, str) else shape
        return [(round((x+dx)*SCALE), round((y+dy)*SCALE)) for x, y in pts]

    def mask(self, pts):
        mask = Image.new("L", self.image.size)
        ImageDraw.Draw(mask).polygon(pts, fill=255)
        return mask

    def paint(self, mask, fill):
        if self.clip is not None:
            mask = ImageChops.multiply(mask, self.clip)
        box = mask.getbbox()
        if box:
            w, h = box[2]-box[0], box[3]-box[1]
            color = gradient(fill, w, h) if isinstance(fill, tuple) else fill
            self.image.paste(color, box, mask.crop(box))

    def line(self, shape, color, width, closed=False):
        pts = self.coords(shape)
        if closed and pts[-1] != pts[0]:
            pts.append(pts[0])
        mask = Image.new("L", self.image.size)
        d = ImageDraw.Draw(mask)
        width = round(width*SCALE)
        d.line(pts, fill=255, width=width, joint="curve")
        r = width/2
        for x, y in pts if len(pts) < 20 else [pts[0], pts[-1]]:
            d.ellipse((x-r, y-r, x+r, y+r), fill=255)
        self.paint(mask, color)

    def shape(self, shape, fill, stroke=None, width=8):
        self.paint(self.mask(self.coords(shape)), fill)
        if stroke:
            self.line(shape, stroke, width, closed=True)

    @contextmanager
    def inside(self, shape):
        old = self.clip
        mask = self.mask(self.coords(shape))
        self.clip = mask if old is None else ImageChops.multiply(old, mask)
        try:
            yield
        finally:
            self.clip = old

    def badge(self, shape, face, side, dx=4, dy=8, width=10):
        pts = path_points(shape) if isinstance(shape, str) else shape
        for t in (1, .5, 0):
            shifted = [(x+dx*t, y+dy*t) for x, y in pts]
            self.shape(shifted, INK, INK, width*1.30)
        for t in (1, .5):
            self.shape([(x+dx*t, y+dy*t) for x, y in pts], side)
        self.shape(pts, face)

    def dot(self, x, y, rx, ry, color, angle=0):
        self.shape(ellipse(x, y, rx, ry, angle), color)


def sparkle_shape(x, y, w, h):
    base = path_points("M 0 -1 Q 0.18 -0.18 1 0 Q 0.18 0.18 0 1 Q -0.18 0.18 -1 0 Q -0.18 -0.18 0 -1 Z")
    return [(x+u*w, y+v*h) for u, v in base]


def settings(c):
    teeth = []
    for i in range(8):
        for delta, r in ((-22.5,79),(-15,79),(-11,105),(7,105),(12,79)):
            a = (i*45+delta-95)*pi/180
            teeth.append((126+r*cos(a), 123+.96*r*sin(a)))
    cog = rounded(teeth, .17)
    c.badge(cog, ("#e5f4ff","#a7bfd7","#7499b6"), "#53718a", 4, 7)
    with c.inside(cog):
        c.shape("M 32 144 Q 83 61 193 54 L 177 45 Q 67 48 29 121 Z", "#d6e8f5")
    c.shape(ellipse(126,123,39,38), "#567994", "#4c657d", 5)
    c.line("M 91 142 C 100 166 140 177 160 145", "#d3e9f7", 4)
    hole = ellipse(128,125,28,27)
    c.line(hole, INK, 9, True)
    c.image.paste((0,0,0,0), mask=c.mask(c.coords(hole)))
    c.line("M 55 91 Q 57 84 65 80", "#ffffff", 7)
    c.line("M 106 41 Q 106 36 109 34 L 120 33", "#f8fdff", 5)
    c.line("M 58 159 Q 60 171 71 178", "#b8d2e4", 4)


def admin(c):
    # Hammer behind the spanner, with the hammer face and curved claw visible.
    c.shape("M 63 82 L 79 68 L 200 181 Q 211 191 204 201 L 193 212 Q 187 217 178 208 Z", STEEL, INK, 9)
    c.shape("M 133 151 L 148 136 Q 151 133 156 138 L 207 184 Q 215 192 208 201 L 198 212 Q 191 219 184 213 L 134 163 Q 128 157 133 151 Z", RED, INK, 8)
    c.line("M 148 149 L 193 191", "#ffb09a", 5)
    hammer = "M 22 77 Q 17 73 22 66 L 45 40 Q 49 35 55 40 L 62 46 Q 88 26 113 39 Q 127 46 130 65 Q 117 54 103 57 Q 94 58 87 72 L 78 83 Q 72 87 65 82 L 57 75 L 45 90 Q 40 95 34 90 Z"
    c.shape(hammer, STEEL, INK, 9)
    c.line("M 28 67 L 47 46", "#ffffff", 6)
    c.line("M 53 55 L 64 65", "#6c879f", 4)
    wrench = "M 203 29 Q 185 23 167 35 Q 148 48 150 70 L 151 80 L 43 179 Q 31 191 42 203 L 50 212 Q 58 221 68 212 L 176 104 Q 199 109 217 92 Q 233 76 226 52 L 204 73 L 185 68 L 181 51 Z"
    c.shape(wrench, STEEL, INK, 9)
    c.line("M 159 66 Q 156 49 173 39", "#ffffff", 6)
    c.line("M 128 121 L 164 86", "#e5f6ff", 5)
    c.shape("M 36 184 L 94 130 Q 99 125 105 131 L 122 148 Q 125 152 119 158 L 65 215 Q 56 223 47 215 L 35 202 Q 27 193 36 184 Z", RED, INK, 8)
    c.line("M 40 189 L 94 139", "#ffc2ab", 5)
    c.dot(54,199,4.5,4.5,"#a82a30")


def padlock(c, opened):
    if opened:
        arch = "M 87 127 L 87 71 C 87 22 137 12 158 41 Q 163 48 163 55"
    else:
        arch = "M 87 129 L 87 83 C 87 26 173 26 173 83 L 173 127"
    c.line(arch, INK, 31)
    c.line(arch, "#ae7227", 21)
    c.line(arch, "#ffd56a", 15)
    c.line("M 84 88 L 84 74 Q 84 51 100 38" if opened else
           "M 84 97 L 84 84 Q 84 60 104 51", "#fff7cf", 6)
    body = "M 55 118 Q 55 108 67 107 L 182 100 Q 197 99 199 114 L 202 185 Q 204 205 187 211 L 75 221 Q 59 221 57 204 Z"
    c.badge(body, GOLD, "#c6720d", 4, 6)
    with c.inside(body):
        c.shape("M 48 144 L 120 100 L 144 99 L 50 174 Z", "#ffe34b")
        c.shape("M 183 96 Q 194 108 193 123 L 196 181 Q 197 198 182 202 L 60 214 L 62 225 L 207 216 L 209 98 Z", "#ee9504")
    c.line("M 65 132 L 65 122 Q 65 116 74 116 L 95 114", "#fffadd", 7)
    c.dot(65,143,3,4.5,"#fff5ca",8)
    if opened:
        c.dot(174,105,9,2.6,"#a95913",-3)
    key = "M 116 151 C 116 134 141 132 143 148 Q 144 157 136 162 L 142 178 Q 143 182 137 183 L 121 184 Q 116 184 117 179 L 122 164 Q 115 160 116 151 Z"
    c.shape(key, "#592836")
    c.line("M 118 185 L 140 184", "#ffe679", 3)


def heart(c):
    body = "M 125 74 C 108 29 64 28 43 55 C 6 100 48 157 117 206 Q 127 214 136 206 C 179 177 230 127 226 83 C 222 33 167 22 139 51 Q 130 60 125 74 Z"
    c.badge(body, ("#ff9baf","#ff526e","#ed284c"), "#b92046", 3, 8)
    with c.inside(body):
        c.shape("M 211 48 C 238 108 179 167 119 207 L 135 220 Q 263 136 235 58 Z", "#df2347")
        c.shape("M 126 78 Q 137 31 174 38 Q 147 43 134 80 Q 128 96 126 78 Z", "#e83a58")
    c.shape("M 49 74 C 52 58 69 49 84 52 Q 92 55 86 60 C 74 64 67 68 60 78 Q 50 89 49 74 Z", "#fff2ed")
    c.dot(48,93,4,6,"#fff5ef",20)
    c.shape(sparkle_shape(66,97,7,10),"#fff5ef")


def star(c):
    points = []
    for i in range(10):
        a = (-96+i*36)*pi/180
        r = 109 if i%2 == 0 else 55
        points.append((127+r*cos(a),126+r*sin(a)))
    face = rounded(points,.20)
    c.badge(face, GOLD, "#d68105", 3, 7)
    with c.inside(face):
        c.shape("M 129 116 L 116 14 L 150 82 Z", "#ffdf41")
        c.shape("M 129 116 L 183 210 L 174 160 L 220 101 Z", "#ffb308")
        c.shape("M 129 116 L 62 217 L 82 146 L 29 107 Z", "#ffcf20")
    c.line("M 97 80 L 113 48", "#fff9c4", 9)
    c.dot(92,91,4,5,"#fffae0",18)


def friends(c):
    def buddy(x,y,s,face,side,blush):
        def move(shape):
            return [(x+u*s,y+v*s) for u,v in path_points(shape)]
        shoulders = move("M -54 79 C -51 48 -28 35 0 35 C 31 35 51 52 55 78 Q 56 86 47 88 Q 2 99 -47 89 Q -55 87 -54 79 Z")
        c.badge(shoulders, face, side, 2, 4, 8)
        with c.inside(shoulders):
            c.shape(move("M 41 51 Q 54 78 30 83 Q -8 92 -53 83 L -53 100 L 61 99 L 62 51 Z"),face[-1])
        c.line(move("M -44 69 Q -41 60 -34 57"), "#fff1ff", 4*s)
        head = move("M -44 -9 C -43 -37 -20 -48 4 -46 C 32 -45 46 -28 46 -3 C 47 23 30 43 4 44 C -25 46 -49 27 -44 -9 Z")
        c.badge(head, face, side, 1, 3, 8)
        with c.inside(head):
            c.shape(move("M 35 -30 C 55 13 24 46 -18 37 Q -32 33 -42 24 L -38 48 L 56 56 L 56 -31 Z"),face[-1])
        c.line(move("M -32 -17 Q -29 -29 -17 -32"), "#fff2ff", 6*s)
        c.dot(x-34*s,y-7*s,2.3*s,3.4*s,"#fff1ff",16)
        for u in (-14,15):
            c.dot(x+u*s,y+4*s,3.8*s,5.4*s,INK)
        c.line(move("M -5 15 Q 1 21 8 14"), "#6c2857", 3*s)
        for u in (-25,26):
            c.dot(x+u*s,y+14*s,5*s,2.8*s,blush)
    buddy(161,80,.99,("#ffb9d8","#ff7bb1","#f25894"),"#c5427c","#ffcfdb")
    buddy(91,116,1.08,("#e0c5ff","#b489f1","#9460d4"),"#7846ae","#f2aacc")


def flag(c):
    # Columns follow the droop of the cloth so the checks wrap with the flag.
    def pt(u,v):
        return (64+162*u+16*v, 46+98*v-14*sin(2*pi*u)+3*u-10*u*v)
    def stripe(a,b,v,steps=24):
        return [pt(a+(b-a)*i/steps,v) for i in range(steps+1)]
    cloth = stripe(0,1,0)+stripe(1,0,1)
    c.line([(59,37),(85,219)], INK, 21)
    c.line([(59,37),(85,219)], "#af7951", 12)
    c.line([(57,37),(82,215)], "#ffce81", 5)
    c.shape(cloth, ("#fffef6","#f5f2f3","#cad2e1"))
    for row in range(3):
        for col in range(5):
            if (row+col)%2 == 0:
                cell = stripe(col/5,(col+1)/5,row/3)+stripe((col+1)/5,col/5,(row+1)/3)
                c.shape(cell, ("#514254","#382937","#2b1c29"))
    with c.inside(cloth):
        c.line(stripe(.02,.32,.055), "#d6d0d9", 3)
    c.line(cloth, INK, 8, True)
    c.shape(ellipse(58,34,10,11,-10), GOLD, INK, 6)
    c.dot(55,30,3,2,"#fff6c4",-35)


def sparkles(c):
    def gem(x,y,w,h,face,side):
        form = sparkle_shape(x,y,w,h)
        c.badge(form, face, side, 2, 4, 8)
        with c.inside(form):
            c.shape([(x,y),(x+w,y),(x+.22*w,y+.22*h),(x,y+h)], side)
            c.shape([(x,y),(x,y-h),(x-.23*w,y-.21*h),(x-w,y)], "#fff4b0")
    gem(111,145,70,88,GOLD,"#e8990a")
    gem(180,66,36,48,("#fffef4","#fffdef","#ffe8af"),"#f6c155")
    gem(193,178,22,30,GOLD,"#eaa320")
    c.line("M 87 137 Q 97 133 102 123", "#ffffee", 5)


def crate(c):
    # One continuous outside contour keeps all three projected faces connected.
    hull = "M 27 75 Q 27 69 33 66 L 119 32 Q 126 29 133 32 L 222 58 Q 230 61 230 68 L 224 176 Q 223 182 217 185 L 135 222 Q 129 225 122 222 L 36 190 Q 30 188 30 181 Z"
    c.shape(hull, "#a05c31")
    c.shape("M 28 71 L 126 32 L 230 63 L 130 107 Z", ("#ffdb89","#f3ac56","#d98a42"))
    c.shape("M 29 72 L 131 106 L 131 223 L 32 186 Z", ("#f5b96f","#da8c48","#bc7138"))
    c.shape("M 131 106 L 229 63 L 222 182 L 131 223 Z", ("#d18a4d","#b97038","#9d542b"))
    for pts in ([(66,57),(170,89)],[(91,45),(197,77)]):
        c.line(pts,"#bd793e",3)
    c.line([(30,107),(131,142),(228,101)],"#99572f",4)
    c.line([(31,147),(131,183),(225,141)],"#99572f",4)
    c.line([(29,72),(131,106),(229,64)],"#704128",6)
    c.line([(131,106),(131,220)],"#72412b",5)
    c.line([(48,83),(112,105)],"#ffd39a",3)
    c.line([(141,108),(210,78)],"#f3b275",3)
    c.shape("M 40 159 L 112 110 L 124 114 L 124 130 L 47 182 L 39 178 Z", ("#ffcf81","#f3a95c","#dc8c44"),"#a36134",4)
    c.line([(46,159),(114,114)],"#ffd590",3)
    c.shape("M 144 172 L 211 88 L 218 83 L 216 107 L 147 196 L 142 197 Z",("#e8a25d","#d68a45","#b56a38"),"#985829",3)
    c.line("M 43 114 Q 55 115 61 121 Q 67 126 77 126", "#b16b3b", 2.5)
    c.line("M 78 181 Q 90 182 102 190", "#ad6335", 2.5)
    def plate(points,rivet):
        c.shape(points, STEEL, "#60485a", 3.5)
        x,y = rivet
        c.dot(x,y,3.4,3.4,"#627588")
        c.dot(x-1,y-1,1.4,1.2,"#e4f6ff")
    plate([(27,71),(43,64),(61,69),(44,76),(45,100),(29,94)],(37,84))
    plate([(204,56),(223,60),(230,64),(228,86),(213,93),(214,72),(199,67)],(221,76))
    plate([(110,100),(126,93),(148,99),(163,92),(162,111),(132,125),(112,118)],(132,112))
    plate([(31,165),(47,172),(48,181),(58,185),(59,199),(32,189)],(39,182))
    plate([(111,199),(131,206),(149,198),(149,215),(131,224),(111,216)],(131,215))
    plate([(205,173),(223,165),(223,182),(203,191)],(215,179))
    c.line(hull, INK, 9, True)
    c.line([(58,63),(87,51)],"#fff0be",4)
    c.line([(118,102),(126,99)],"#f9fbef",3)


def check(c):
    form = "M 28 131 Q 23 125 29 119 L 50 99 Q 56 94 62 101 L 97 137 L 175 47 Q 181 40 188 45 L 215 66 Q 222 71 216 79 L 110 205 Q 101 215 93 207 Z"
    c.badge(form,GREEN,"#33890e",4,8)
    with c.inside(form):
        c.shape("M 29 124 L 99 194 L 220 57 L 228 72 L 102 223 L 20 138 Z","#67be0f")
    c.line("M 113 135 L 168 71", "#f2ffc8", 8)
    c.line("M 175 63 L 181 56", "#fbffde", 6)
    c.line("M 36 124 L 51 109", "#dcfc8b", 5)


def trophy(c):
    # Open handles continue behind the broad bowl. Their centres stay transparent.
    for handle in ("M 80 65 C 60 60 29 51 31 72 C 32 100 48 126 87 130",
                   "M 173 59 C 193 53 217 43 217 61 C 218 91 202 115 169 125"):
        c.line(handle, INK, 24)
        c.line(handle, "#c5780a", 15)
        c.line(handle, "#ffce26", 10)
    c.line("M 38 68 Q 40 63 51 65", "#fff6a9", 4)
    stem = "M 112 144 L 145 143 Q 136 165 144 180 Q 150 186 163 190 L 161 198 L 100 201 L 98 193 Q 111 187 116 178 Q 121 163 112 144 Z"
    c.shape(stem,GOLD,INK,8)
    bowl = "M 67 50 Q 66 43 75 42 L 172 36 Q 182 35 182 44 C 185 93 178 141 144 154 Q 125 162 108 151 C 80 133 73 99 67 50 Z"
    c.badge(bowl,GOLD,"#c8810d",2,5,9)
    with c.inside(bowl):
        c.shape("M 165 39 Q 178 124 130 154 Q 188 156 188 37 Z","#eda009")
    lip = "M 66 42 Q 65 36 72 35 L 178 28 Q 185 28 186 34 L 187 44 Q 187 50 181 51 L 72 58 Q 65 59 65 53 Z"
    c.shape(lip,GOLD,INK,7)
    c.line("M 74 41 L 140 37","#fff6a4",4)
    c.line("M 85 69 Q 86 87 92 98","#fff9cc",8)
    c.dot(97,108,3.7,5,"#fff9cc",-27)
    c.shape("M 89 192 Q 89 187 96 186 L 163 182 Q 171 182 172 188 L 179 204 L 181 215 Q 182 220 175 221 L 89 227 Q 82 228 81 221 L 80 212 Z",("#ab6251","#874334","#61302c"),INK,8)
    c.shape("M 103 201 L 155 197 Q 158 197 158 201 L 158 210 L 103 214 Z",GOLD,"#60332b",3)
    c.line([(96,192),(145,189)],"#dea082",3)


def party(c):
    cone = "M 39 209 L 61 107 Q 64 93 76 96 L 153 150 Q 162 159 147 166 L 51 219 Q 35 228 39 209 Z"
    c.badge(cone, GOLD,"#c77912",2,5,8)
    with c.inside(cone):
        c.shape("M 36 179 Q 62 200 98 202 L 116 185 Q 79 183 43 156 Z", RED)
        c.shape("M 50 134 Q 81 166 131 175 L 151 159 Q 95 150 57 115 Z",("#ff8e8d","#ff645e","#df3449"))
        c.line("M 47 194 L 60 142", "#fff0bf", 4)
    mouth = ellipse(112,123,53,19,38)
    c.shape(mouth,("#911e4e","#b7375b","#e85c66"),INK,7)
    c.line("M 78 100 Q 89 104 102 114","#ffb691",5)
    def ribbon(shape, color, width):
        c.line(shape, INK,width+6)
        c.line(shape,color,width)
    ribbon("M 117 104 Q 133 90 126 72 Q 119 59 127 51 Q 136 40 132 29","#ffba21",10)
    ribbon("M 142 115 Q 154 95 172 98 Q 190 103 191 84","#ff6688",9)
    ribbon("M 157 76 Q 155 63 169 57 Q 183 52 181 38","#75d5ef",7)
    for shape,color in (
        ([(79,57),(91,53),(98,66),(86,71)],"#ff777c"),
        ([(196,107),(209,109),(206,119),(193,117)],"#8ad8ee"),
        ([(165,134),(178,129),(184,139),(171,144)],"#ab85ee")):
        c.shape(rounded(shape,.12),color,INK,4)
    c.shape(sparkle_shape(205,53,13,18),GOLD,INK,4)
    c.dot(108,38,4.5,4.5,INK)
    c.dot(108,38,2.6,2.6,"#ffb934")


def chevron(c):
    form = "M 29 84 Q 23 79 29 72 L 47 49 Q 52 43 58 48 L 125 101 L 190 47 Q 196 42 202 48 L 222 72 Q 226 79 220 84 L 135 163 Q 126 172 117 164 Z"
    c.badge(form, GOLD,"#ce7d04",2,9)
    with c.inside(form):
        c.shape("M 25 75 L 122 151 Q 126 155 131 151 L 225 69 L 230 83 L 128 177 L 21 88 Z","#f0a004")
    c.line("M 39 74 L 50 60 Q 52 57 55 60 L 86 84","#fff8bd",7)
    c.dot(95,92,4,3,"#fffae3",38)


ICONS = {
    "Settings": settings, "Admin": admin, "Lock": lambda c: padlock(c, False),
    "Unlock": lambda c: padlock(c, True), "Heart": heart, "Star": star,
    "Friends": friends, "RaceFlag": flag, "Sparkle": sparkles, "Crate": crate,
    "Check": check, "Trophy": trophy, "Party": party, "Chevron": chevron,
}


def export(name, draw):
    canvas = Canvas()
    draw(canvas)
    image = canvas.image
    # Use the same camera for the two padlock states so the body stays registered.
    if name in ("Lock", "Unlock"):
        image = image.crop((48*SCALE, 9*SCALE, 214*SCALE, 234*SCALE))
        factor = 230*SCALE / image.height
    else:
        image = image.crop(image.getbbox())
        factor = 230*SCALE / max(image.size)
    size = tuple(round(v*factor/SCALE) for v in image.size)
    image = image.resize(size, Image.Resampling.LANCZOS)
    result = Image.new("RGBA",(256,256))
    result.paste(image, ((256-image.width)//2,(256-image.height)//2))
    result.save(OUT / f"{name}.png", optimize=True)
    return result


def contact_sheet(icons):
    tile_w, tile_h = 180, 218
    sheet = Image.new("RGB",(tile_w*7, tile_h*2),"#e9e5e1")
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf",17)
    except OSError:
        font = ImageFont.load_default(size=17)
    for i,(name,icon) in enumerate(icons.items()):
        x,y = (i%7)*tile_w, (i//7)*tile_h
        d.rounded_rectangle((x+4,y+4,x+tile_w-5,y+tile_h-5),radius=10,fill="#faf8f4")
        def preview(px,py,size):
            im = icon.resize((size,size),Image.Resampling.LANCZOS)
            sheet.paste(im,(px,py),im)
        preview(x+23,y+9,134)
        for offset,color in ((42,"#e5e3df"),(94,"#39303d")):
            d.rounded_rectangle((x+offset,y+145,x+offset+44,y+189),radius=6,fill=color)
            preview(x+offset+2,y+147,40)
        d.text((x+tile_w//2,y+201),name,font=font,anchor="mm",fill=INK)
    sheet.save(OUT/"icons2_contact.png",optimize=True)


if __name__ == "__main__":
    contact_sheet({name:export(name,draw) for name,draw in ICONS.items()})
