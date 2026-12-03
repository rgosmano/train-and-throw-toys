"""Build the Train & Throw animal library. Run in Blender background mode with -P.

Optional arguments after -- select animal IDs for an art revision.
Geometry uses Blender +Y forward, +Z up. The GLB and manifest use -Z forward, +Y up.
"""
import json
import math
import sys
from pathlib import Path
from types import SimpleNamespace

import bmesh
import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import kitlib

ROOT = HERE.parents[1]
OUT = ROOT / "art/exports/animals"
BLENDS = ROOT / "art/blender/animals"

# ID, animation family, sculpt profile, nose-to-tail length, ears, tail, palette.
# Palette order is coat, shadow/mark, light fur, accent, eye/nose.
ROSTER = """
Bunny hopper rabbit 2.8 long bob DAAC85 A77756 FFF1D5 F6BAA2 322A32
Duckling bird duck 2.8 none feather FAD04F F2B337 FFF0A0 F99332 322A32
Piglet quad pig 3.3 fold curl F68D93 B95668 FFE0C3 E76C79 432C36
Lamb quad sheep 3.5 drop bob F6E8C6 815744 FFF6E3 B58A63 302833
Puppy quad pup 3.5 drop wag C67C47 955332 FFE8BF D9945D 312531
Kitten quad cat 3.1 point cat ECAA62 C27A41 FFEBCA F6B2A1 352A34
Goat quad hoof 4.3 leaf bud DDB789 846043 FFF0CF C79564 382D32
Pony quad horse 5.1 short mane C77A43 714435 FFE4AB E2A568 35282C
Hedgehog quad low 2.9 round nub CA9568 915132 FFE5BD B56D42 322833
GoldenRetriever quad dog 5.3 drop brush EDAD4C D48C35 FFE3A4 F3C268 382B2A
Squirrel quad squirrel 3.2 short plume CD7841 995432 FFDFAC E8A35D 342834
Raccoon quad pup 3.8 short rings 92919A 484858 F2E6CE BBB4AF 262839
Badger quad low 3.9 round nub 837F88 484958 F4E5CE AAA5A4 292A37
Owl bird owl 2.8 none feather A86945 75432F FFE4B0 F1AF42 312933
Fox quad fox 4.4 point brush DF8244 80442E FFE7BD EFAB69 352A30
Deer quad hoof 4.8 leaf bud BC794F 825336 FBE8C4 E1A977 392C30
Boar quad boar 5.0 fold cord 94654D 624539 FFE3B1 BD8270 342A31
Wolf quad dog 5.5 point brush 85909D 596579 E5DFD1 B9BCC2 29303B
Moose quad elk 6.6 leaf bud 896048 604137 FAE0AF D0AA77 382E30
BrownBear quad bear 6.6 round nub A76C4B 76503D E4B780 C28B5C 332930
Meerkat quad sentry 2.8 round taper DCAD75 876444 FFE9BA C29360 392D30
Warthog quad boar 3.9 fold flag B67C62 77513D F7DBA9 D8A080 382C2B
Gazelle quad slim 3.95 leaf bud DB9E62 6A5041 FFF0CC AF754A 362D33
Ostrich bird ostrich 3.9 none feather 565360 827C7C FFE9CB E5A8A3 292934
Zebra quad horse 5.1 short mane F4EADA 414353 FFF6E7 B4ADA1 252833
Hyena quad hyena 4.6 round flag C89955 70513C F5DBA3 ACC080 352D30
Giraffe quad giraffe 5.1 leaf flag E9AE56 B97541 FFE8B1 E4C38D 413033
Rhino quad heavy 6.6 leaf cord 9698AB 75798C F7E5C5 B9B7C6 353540
Cheetah quad slimcat 5.4 round rings E8B456 72523B FFE8B3 CA8F48 372C30
Lion quad catbig 6.0 round flag E2AF60 A8693D FFE5B5 C98848 3F3031
ArcticHare hopper rabbit 3.2 long bob EAE8EA 696E82 FFF7EC CFC9CD 303442
Penguin bird penguin 2.9 none feather 3F516F 34425B F9ECD7 EFA64C 232936
Seal crawler seal 3.7 none none B7BBC7 969CAE F8EDE2 D1D3DC 303443
SnowyOwl bird owl 3.1 none feather E7E6E8 848B9F FFF9EE EAB654 303544
ArcticFox quad fox 4.1 point brush E8E7E9 B7BECD FFF8EB D2D9E3 313746
Reindeer quad elk 5.6 leaf bud B28266 765744 F6E7C9 D7BE9D 44383A
Walrus crawler walrus 5.9 none none AF7E68 8B604F FFE6C1 D5AF84 443237
Husky quad dog 4.9 point plume 78869D 49596F FFF1DB B6BECD 2E3240
SnowLeopard quad catbig 5.8 round rings BCC2CD 6B7180 FFF3DC D9DADE 343444
PolarBear quad bear 7.2 round nub EAE3D1 C9BDA7 FFF6DF DED3BB 383943
Salamander crawler lizard 3.4 none taper 484455 302F3E FFDD8B FF883C 252634
EmberGecko crawler gecko 3.5 none taper D95542 A33E39 FFDD82 FF9342 342738
MagmaCrab crawler crab 2.6 none none E56A38 AC4033 FFDC8D FF9B3F 342A36
FireBat flyer bat 2.8 spear none 804263 553249 FAD9AC F67942 302536
LavaTortoise crawler turtle 4.3 none bud 645564 443945 FFE09A FF9240 2D2938
FlameFox quad fox 4.7 point flame DE6436 A84436 FFDE85 FF9C36 352735
ObsidianRam quad sheep 5.3 leaf bud 635B69 443D4C F4D5A4 C69459 302B38
CinderWolf quad dog 5.6 point brush 615D70 443F50 F1DABC F58140 2F2937
Phoenix flyer phoenix 6.0 none fire D95039 A73C37 FFDC72 FF9934 352B37
MagmaDragon flyer dragon 10.0 leaf taper 5D5466 413948 FFDD88 F98238 302936
"""

# Body width, length, depth, belly clearance, head width, head height, head lift.
PROFILES = {
    "rabbit": (1.12,1.45,1.05,.29,1.15,1.02,.34),
    "duck": (1.05,1.20,.86,.24,1.10,1.02,.46),
    "pig": (1.23,1.52,.98,.41,1.14,1.03,.20),
    "sheep": (1.26,1.56,1.07,.50,1.01,.94,.32),
    "pup": (1.01,1.44,.91,.47,1.18,1.03,.37),
    "cat": (.90,1.32,.83,.46,1.10,.97,.37),
    "hoof": (.89,1.65,.91,.74,.91,.96,.51),
    "horse": (1.02,1.68,.98,.80,.93,1.10,.65),
    "low": (1.23,1.60,.92,.22,.98,.80,.02),
    "dog": (1.07,1.75,1.00,.64,1.11,1.04,.44),
    "squirrel": (.91,1.10,1.02,.35,1.04,.96,.43),
    "owl": (1.14,.86,1.21,.20,1.25,1.00,.68),
    "fox": (.89,1.55,.86,.56,1.19,.92,.39),
    "boar": (1.22,1.75,1.03,.39,1.08,.94,.12),
    "elk": (1.05,1.83,1.02,.91,.94,1.04,.68),
    "bear": (1.40,1.92,1.18,.58,1.23,1.04,.33),
    "sentry": (.72,.72,1.27,.54,.88,.82,.80),
    "slim": (.74,1.72,.79,.93,.84,.85,.55),
    "ostrich": (1.22,1.54,1.03,1.04,.68,.67,1.28),
    "hyena": (.96,1.62,.99,.51,1.00,.97,.42),
    "giraffe": (1.0,1.76,.98,1.15,.84,.83,1.65),
    "heavy": (1.46,1.93,1.16,.48,1.20,.99,.10),
    "slimcat": (.83,1.78,.85,.75,.98,.88,.33),
    "catbig": (1.08,1.74,.99,.61,1.12,1.03,.35),
    "penguin": (1.05,.90,1.34,.22,1.02,.92,.77),
    "seal": (1.19,1.65,.86,.12,1.01,.86,.40),
    "walrus": (1.44,1.83,1.07,.13,1.22,.98,.43),
    "lizard": (.88,1.52,.58,.22,1.07,.66,.12),
    "gecko": (.82,1.22,.62,.25,1.17,.77,.18),
    "crab": (1.72,1.03,.69,.43,1.08,.55,.12),
    "bat": (.77,.66,.89,.24,.96,.83,.52),
    "turtle": (1.38,1.68,.85,.30,.78,.66,-.02),
    "phoenix": (1.04,1.28,1.16,.57,.92,.91,.69),
    "dragon": (1.27,1.96,1.05,.62,1.22,1.06,.68),
}

def read_spec(index, line):
    name, family, profile, length, ears, tail, *colors = line.split()
    rgb = [tuple(bytes.fromhex(value)) for value in colors]
    return SimpleNamespace(id=name, zone=index//10+1, family=family, profile=profile,
                           length=float(length), ears=ears, tail=tail, rgb=rgb)

def game(p):
    return [round(float(v), 5) for v in (p[0], p[2], -p[1])]

class Part:
    def __init__(self, name, pivot, main):
        self.name, self.pivot, self.main = name, Vector(pivot), main
        self.verts, self.faces, self.colors = [], [], []

    def rings(self, rings, colors):
        """Loft corresponding convex sections; allow a different colour on each band."""
        start = len(self.verts)
        n = len(rings[0])
        self.verts.extend(Vector(v) for ring in rings for v in ring)
        first = list(range(start,start+n))
        self.faces.append(first[::-1])
        self.colors.append(colors[0])
        for j, color in enumerate(colors):
            a = start+j*n
            for i in range(n):
                k = (i+1)%n
                self.faces.append((a+i,a+k,a+n+k,a+n+i))
                self.colors.append(color)
        self.faces.append([start+(len(rings)-1)*n+i for i in range(n)])
        self.colors.append(colors[-1])

    def block(self, center, size, color, bevel=.22):
        # Clipped corners and two sloping end bands give large flat planes at toy scale.
        x,y,z = center
        w,d,h = (s/2 for s in size)
        octagon = [(-.68,-1),(.68,-1),(1,-.68),(1,.68),(.68,1),(-.68,1),(-1,.68),(-1,-.68)]
        rings = [[(x+a*w*r,y+b*d*r,z+c*h) for a,b in octagon]
                 for c,r in [(-1,1-bevel),(-1+bevel*1.4,1),(1-bevel*1.4,1),(1,1-bevel)]]
        self.rings(rings,[color]*3)

    def sweep(self, points, radii, color, bands=None, sides=8):
        # Parallel-transport a section along a spine; radii are lateral and dorsoventral.
        pts = [Vector(p) for p in points]
        axis = Vector((1,0,0))
        rings = []
        for i,(p,(w,h)) in enumerate(zip(pts,radii)):
            t = (pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
            if abs(t.dot(axis)) > .98:
                axis = kitlib.frame_from(t)[0]
            axis = (axis-t*t.dot(axis)).normalized()
            up = t.cross(axis)
            rings.append([p+axis*(w*math.cos(2*math.pi*j/sides))+up*(h*math.sin(2*math.pi*j/sides))
                          for j in range(sides)])
        self.rings(rings,bands if bands is not None else [color]*(len(pts)-1))

    def badge(self, outline, thickness, color):
        pts = [Vector(p) for p in outline]
        self.rings([pts,[p+Vector(thickness) for p in pts]],[color])

    def orb(self, center, radii, color):
        bm = bmesh.new()
        kitlib.ell(bm,center,radii,useg=8,vseg=5)
        bm.verts.index_update()
        start = len(self.verts)
        self.verts.extend(v.co.copy() for v in bm.verts)
        for face in bm.faces:
            self.faces.append([start+v.index for v in face.verts])
            self.colors.append(color)
        bm.free()

class Animal:
    def __init__(self, spec):
        self.s = spec
        self.parts = {}
        w,d,h,leg,hw,hh,lift = PROFILES[spec.profile]
        self.w,self.d,self.h,self.leg,self.hw,self.hh = w,d,h,leg,hw,hh
        self.z = leg+h/2
        self.hy = d*(.17 if spec.profile in ("owl","penguin","bat","sentry") else .47)
        self.hz = self.z+lift
        self.hd = hw*(.88 if spec.profile in ("boar","bear","horse","heavy") else .79)
        self.body = self.part("Body",(0,0,self.z),0)
        self.head = self.part("Head",(0,self.hy-self.hd*.32,self.hz-hh*.28),1 if spec.id=="Lamb" else 0)

    def part(self,name,pivot,color):
        self.parts[name] = Part(name,pivot,color)
        return self.parts[name]

    def sculpt(self):
        s = self.s
        b,head = self.body,self.head
        if s.profile in ("seal","walrus","rabbit","squirrel","penguin","owl","duck","ostrich","bat","phoenix") or s.id=="Hedgehog":
            # Pear-shaped haunches, tapered pinniped hindquarters, or an egg-shaped breast.
            if s.profile in ("seal","walrus"):
                b.sweep([(0,-self.d*.55,self.z-.20),(0,-self.d*.33,self.z-.10),
                         (0,self.d*.17,self.z),(0,self.d*.43,self.z+.045)],
                        [(self.w*.19,self.h*.19),(self.w*.42,self.h*.39),
                         (self.w*.52,self.h*.53),(self.w*.33,self.h*.40)],0)
            else:
                b.orb((0,-.015,self.z),(self.w*.55,self.d*.57,self.h*.58),0)
        else:
            b.block((0,0,self.z),(self.w,self.d,self.h),0,.33)
            if s.profile=="hyena":
                for v in b.verts:
                    v.z+=.14*v.y
        head.block((0,self.hy,self.hz),(self.hw,self.hd,self.hh),head.main,.34)
        if s.profile in ("horse","elk","hoof","slim","giraffe","ostrich","dragon","bear"):
            b.sweep([(0,self.d*.24,self.z),(0,self.hy-.09,self.hz-.11)],
                    [(self.hw*.39,self.hw*.39),(self.hw*.32,self.hw*.30)],
                    3 if s.profile=="ostrich" else 0)
        self.face()
        self.ears()
        self.legs()
        self.tail()
        self.wings()
        self.markings()
        self.crown()

    def face(self):
        s,p = self.s,self.head
        w,d,h,y,z = self.hw,self.hd,self.hh,self.hy,self.hz
        bird = s.profile in ("duck","owl","ostrich","phoenix","penguin")
        for side in (-1,1):
            normal = Vector((side*.28,.96,0))
            eye = Vector((side*w*.290,y+d*.503,z+h*.11))
            def disc(center,width,height,depth,color):
                tangent = Vector((normal.y,-normal.x,0))
                rings = [[center+normal*offset+tangent*(width*scale*math.cos(i*math.tau/10))
                          +Vector((0,0,height*scale*math.sin(i*math.tau/10))) for i in range(10)]
                         for offset,scale in [(-.04,.78),(0,1),(depth,.83)]]
                p.rings(rings,[color,color])
            if s.profile=="owl" or s.id in ("Penguin","Meerkat","Husky","SnowLeopard"):
                color = 1 if s.id in ("Raccoon","Badger","Meerkat") else 2
                disc(eye,w*(.266 if s.profile=="owl" else .216),h*(.30 if s.profile=="owl" else .24),.022,color)
                eye += normal*.027
            if s.id in ("Badger","Raccoon","Cheetah"):
                eye += normal*.021
            disc(eye,w*.135,h*.166,.030,4)
            disc(eye+normal*.035+Vector((-w*.025,0,h*.057)),w*.036,h*.044,.008,2)
        mouth = y+d*.49
        if bird:
            width = .33 if s.profile=="duck" else .19
            p.sweep([(0,mouth-.09,z-.085),(0,mouth+.08,z-.10),(0,mouth+.30,z-.14)],
                    [(w*width,h*.115),(w*width,h*.12),(w*(width*.57 if s.profile=="duck" else .018),h*.025)],3)
        elif s.profile=="crab":
            p.block((0,mouth-.02,z-.16),(w*.72,.12,.14),2)
        elif s.profile in ("pig","boar","horse","heavy","elk","dragon","lizard","gecko","turtle"):
            sw = .66 if s.profile in ("pig","boar","lizard","gecko","dragon") else .73
            length = .57 if s.profile=="dragon" else (.38 if s.profile in ("elk","horse","heavy") else .22)
            color = 3 if s.profile in ("pig","boar") else (2 if s.profile=="horse" else 0)
            p.block((0,mouth+length*.28,z-h*.20),(w*sw,length+.16,h*.38),color,.25)
            for side in (-1,1):
                p.orb((side*w*.15,mouth+length*.78+.074,z-h*.17),(.041,.022,.048),4)
        else:
            muzzle = .12 if s.profile in ("cat","rabbit","squirrel","sentry") else .22
            for side in (-1,1):
                p.orb((side*w*.123,mouth+.023,z-h*.185),(w*.226,muzzle,h*.186),2 if s.id!="Walrus" else 3)
            p.sweep([(0,mouth+muzzle*.83,z-h*.076),(0,mouth+muzzle*.90,z-h*.118),
                     (0,mouth+muzzle*.87,z-h*.175)],[(w*.112,.058),(w*.100,.056),(w*.032,.036)],4)
            for k in (-1,1):
                p.sweep([(0,mouth+muzzle*.94,z-h*.17),(k*w*.048,mouth+muzzle*1.03,z-h*.216),
                         (k*w*.10,mouth+muzzle*1.04,z-h*.214),(k*w*.145,mouth+muzzle*.98,z-h*.184)],
                        [(.015,.014),(.015,.014),(.012,.012),(.005,.005)],4,sides=5)
        if s.id in ("Walrus","Boar","Warthog","FireBat"):
            for k in (-1,1):
                tusk = s.id in ("Boar","Warthog")
                x = k*w*(.31 if tusk else .21)
                base = (x,mouth+.13,z-h*.23)
                end = .22 if tusk else (-.55 if s.id=="Walrus" else -.16)
                p.sweep([base,(x+k*.052,mouth+.17,base[2]+end*.52),(x+k*(.1 if tusk else .03),mouth+.20,base[2]+end)],
                        [(.078,.078),(.059,.064),(.012,.014)],2)
        if s.id=="Rhino":
            for yy,zz,size in [(mouth+.23,z+.01,.46),(mouth-.01,z+.17,.22)]:
                p.sweep([(0,yy,zz),(0,yy+.035,zz+size*.43),(0,yy+.12,zz+size)],
                        [(size*.34,size*.36),(size*.22,size*.23),(.012,.012)],2)

    def ears(self):
        kind = self.s.ears
        if kind=="none":
            return
        w,y,z,h = self.hw,self.hy,self.hz,self.hh
        for k,label in [(-1,"L"),(1,"R")]:
            base = Vector((k*w*.34,y-.08,z+h*.34))
            color = 1 if kind=="drop" and self.s.id in ("Puppy","Lamb") else self.head.main
            p = self.part("Ear"+label,base,color)
            if kind=="round":
                c = base+Vector((k*.09,0,.09))
                p.orb(c,(w*.175,.115,h*.19),color)
                p.orb(c+Vector((0,.093,.015)),(w*.097,.04,h*.10),1)
                continue
            outlines = {
                "long": [(-.13,0),(-.115,.66),(-.05,.97),(.09,1.01),(.21,.82),(.16,.35),(.11,0)],
                "spear":[(-.14,0),(-.11,.38),(.10,.72),(.21,.35),(.15,.02)],
                "point":[(-.19,-.02),(-.09,.27),(.15,.49),(.21,.06),(.15,-.08)],
                "short":[(-.13,0),(-.11,.18),(.05,.33),(.17,.22),(.15,0)],
                "drop":[(-.09,.07),(.14,.13),(.34,-.18),(.35,-.48),(.21,-.60),(.07,-.49)],
                "fold":[(-.12,.02),(-.07,.21),(.13,.27),(.33,.05),(.28,-.11),(.09,-.06)],
                "leaf":[(-.1,0),(.02,.16),(.37,.24),(.34,.06),(.17,-.07)]}
            outline = outlines[kind]
            def face(scale, depth, zshift):
                return [base+Vector((k*(a*scale+.045*(1-scale)),depth,b*scale+zshift)) for a,b in outline]
            p.badge(face(1,-.08,0),(0,.17,0),color)
            if kind not in ("drop","fold"):
                p.badge(face(.61,.091,.06),(0,.012,0),1 if self.s.id=="ArcticHare" else 3)
            if self.s.id=="ArcticHare":
                p.badge([base+Vector((k*a,.089,b)) for a,b in [(-.079,.83),(-.05,.97),(.09,1.01),(.191,.84)]],
                        (0,.014,0),1)

    def legs(self):
        s = self.s
        two = s.family in ("bird","flyer") and s.profile!="dragon"
        hoof = s.profile in ("horse","elk","hoof","slim","giraffe","pig","boar","sheep")
        for k,side in [(-1,"L"),(1,"R")]:
            for front in ([True] if two else [True,False]):
                suffix = side if two else ("F" if front else "B")+side
                x = k*self.w*(.25 if two else .34)
                y = 0 if two else self.d*(.29 if front else -.29)
                top = self.leg+self.h*.27
                pivot = (x,y,top)
                p = self.part("Leg"+suffix,pivot,3 if two and s.profile!="bat" else 0)
                if s.profile in ("seal","walrus"):
                    end = (x+k*(.46 if front else .24),y-(.28 if front else .66),.085)
                    p.sweep([pivot,((x+end[0])/2,(y+end[1])/2,.18),end],
                            [(.17,.14),(.22,.10),(.18,.07)],0)
                elif s.profile=="crab":
                    for step in (0,.20):
                        p.sweep([(x,y-step,top),(x+k*.34,y-step+.07,top+.1),(x+k*.52,y-step-.04,.035)],
                                [(.10,.11),(.12,.11),(.027,.033)],0)
                    if front:
                        cx,cy,cz = x+k*.44,y+.31,top+.52
                        p.sweep([pivot,(cx,cy-.09,cz-.22),(cx,cy,cz)],[(.12,.12),(.12,.12),(.18,.18)],0)
                        p.block((cx,cy,cz),(.53,.32,.37),3)
                        for sign in (-1,1):
                            p.sweep([(cx+sign*.18,cy,cz+.08),(cx+sign*.23,cy,cz+.34),(cx+sign*.118,cy+.05,cz+.55)],
                                    [(.115,.12),(.105,.108),(.030,.035)],3)
                elif s.profile in ("lizard","gecko","turtle"):
                    end = (x+k*.24,y+.09,.065)
                    p.sweep([pivot,(x+k*.22,y-.10,.18),end],[(.13,.14),(.135,.115),(.09,.07)],0)
                    for toe in (-1,0,1):
                        p.block((end[0]+toe*.075,end[1]+.07-abs(toe)*.03,.065),(.09,.18,.105),2 if s.profile=="gecko" else 0)
                elif s.profile=="sentry" and front:
                    p.sweep([(x,y,top+.36),(x+k*.04,y+.15,top+.13),(x,y+.22,top+.09)],
                            [(.105,.12),(.10,.11),(.07,.08)],1)
                else:
                    rad = self.w*(.11 if two or s.profile in ("slim","giraffe") else .155)
                    if s.profile in ("bear","heavy","catbig"):
                        rad *= 1.16
                    bend = -.12 if not front else .02
                    legcol = (1 if s.id=="Lamb" else p.main)
                    p.sweep([pivot,(x,y+bend,top*.55),(x,y,.11)],
                            [(rad*1.12,rad*1.13),(rad,rad),(rad*.81,rad*.83)],legcol)
                    if s.profile=="rabbit" and not front:
                        p.orb((x,y+.03,top*.83),(rad*1.48,.36,.37),0)
                    foot = .49 if s.profile=="rabbit" and not front else rad*2.24
                    color = 1 if hoof else (3 if two and s.profile!="bat" else (2 if s.profile in ("rabbit","pup","fox","cat","catbig","dog") else legcol))
                    p.block((x,y+foot*.19,.09),(rad*(2.75 if two else 2.08),foot*(1.65 if two else 1),.18),color,.26)

    def tail(self):
        kind = self.s.tail
        if kind=="none":
            return
        root = Vector((0,-self.d*.42,self.z+.08))
        p = self.part("Tail",root,1 if kind=="mane" else 0)
        if kind in ("nub","bob","bud"):
            r = {"nub":.16,"bob":.24,"bud":.19}[kind]
            p.orb(root+Vector((0,-r*.68,.08)),(r,r*.90,r*1.08),2 if kind=="bob" else 0)
            if kind=="bob":
                p.main=2
            return
        # Backward distance, height above the joint, section radius.
        paths = {
            "plume":[(0,0,.15),(.35,.11,.24),(.56,.53,.32),(.52,.94,.34),(.23,1.12,.27),(.01,1.0,.13)],
            "brush":[(0,0,.15),(.32,.08,.23),(.66,.21,.32),(.94,.40,.25),(1.12,.62,.035)],
            "flame":[(0,0,.15),(.31,.12,.25),(.64,.33,.34),(.77,.55,.28),(.77,.91,.03)],
            "rings":[(0,0,.14),(.23,.03,.19),(.46,.09,.22),(.69,.17,.23),(.90,.25,.22),(1.11,.31,.19),(1.30,.36,.12),(1.38,.38,.05)],
            "cat":[(0,0,.11),(.24,.12,.12),(.34,.43,.115),(.35,.68,.105),(.19,.82,.08)],
            "curl":[(0,0,.065),(.16,.05,.066),(.22,.21,.062),(.12,.32,.055),(-.01,.25,.052),(.02,.17,.032)],
            "wag":[(0,0,.15),(.24,.16,.13),(.36,.38,.12),(.34,.58,.06)],
            "mane":[(0,0,.13),(.22,-.05,.20),(.35,-.30,.21),(.38,-.58,.14),(.43,-.74,.045)],
            "cord":[(0,0,.08),(.18,-.04,.06),(.24,-.23,.045),(.28,-.40,.036)],
            "flag":[(0,0,.08),(.25,.03,.074),(.52,.14,.056),(.72,.32,.11),(.84,.42,.103),(.95,.48,.025)],
            "taper":[(0,0,.21),(.30,-.03,.24),(.65,-.12,.18),(1.0,-.19,.11),(1.35,-.20,.022)],
            "feather":[(0,0,.19),(.27,.06,.22),(.50,.20,.135),(.60,.29,.025)],
            "fire":[(0,0,.16),(.34,.09,.20),(.77,.29,.22),(1.17,.52,.17),(1.48,.55,.05)]}
        path=paths[kind]
        colors=[p.main]*(len(path)-1)
        if kind=="rings":
            colors=[0,1,2,1,2,1,1]
        elif kind in ("brush","wag","cat","flame","fire"):
            colors[-1]=2
            if kind in ("flame","fire"):
                colors[-2]=3
        elif kind=="flag":
            colors[-2:]=[1,1]
        for plume in ((-1,0,1) if kind=="fire" else (0,)):
            p.sweep([root+Vector((plume*d*.37,-d*(1-.18*abs(plume)),h-.17*abs(plume)*d))
                     for d,h,r in path],[(r,r*(.64 if kind=="fire" else 1)) for d,h,r in path],p.main,colors)

    def wings(self):
        s=self.s
        if s.family not in ("bird","flyer"):
            return
        for k,side in [(-1,"L"),(1,"R")]:
            root=Vector((k*self.w*.40,self.d*.16,self.z+.22))
            color=2 if s.profile=="ostrich" else (1 if s.profile in ("bat","dragon") else 0)
            p=self.part("Wing"+side,root,color)
            if s.profile=="phoenix":
                for j in range(4):
                    base=root+Vector((k*.14,-j*.10,.12-j*.035))
                    elbow=base+Vector((k*(.34+j*.025),-.16,.29-.08*j))
                    end=base+Vector((k*(.86-.07*j),-.34-j*.105,.49-.16*j))
                    p.sweep([base,elbow,elbow.lerp(end,.6),end],
                            [(.14,.16),(.19,.19),(.14,.124),(.022,.033)],0,[0,3,2],sides=6)
            elif s.profile in ("dragon","bat"):
                span=1.36 if s.profile=="dragon" else 1.01
                def joint(x,y,z):
                    return root+Vector((k*x*span,y,z*(1.55 if s.profile=="dragon" else 1)))
                wrist=joint(.43,-.04,.69)
                tips=[joint(1.06,-.25,.32),joint(.97,-.45,-.13),joint(.68,-.62,-.25),joint(.35,-.68,-.29)]
                edge=[tips[0],joint(.98,-.32,.24),tips[1],joint(.81,-.46,.06),tips[2],joint(.50,-.48,-.01),tips[3],root]
                for a,b in zip(edge,edge[1:]):
                    p.badge([wrist,a,b],(0,.034,0),3)
                for tip in [root,*tips]:
                    p.sweep([wrist,tip],[(.068,.055),(.029,.026)],1,sides=6)
            else:
                length=.64 if s.profile=="duck" else .94
                p.sweep([root,root+Vector((k*.19,-.18,-.10)),root+Vector((k*.20,-length*.69,-.34)),
                         root+Vector((k*.12,-length,-.45))],
                        [(.13,.18),(.18,.30),(.13,.24),(.025,.052)],color)
                for i in range(3):
                    base=root+Vector((k*.22,-.11-i*.14,-.09-i*.035))
                    mark=1 if s.id=="SnowyOwl" else (3 if s.id=="Phoenix" else color)
                    p.sweep([base,base+Vector((k*.02,-.23,-.13)),base+Vector((0,-.37,-.21))],
                            [(.065,.085),(.075,.11),(.018,.03)],mark,sides=6)
                if s.id in ("SnowyOwl","Phoenix","Ostrich","Penguin"):
                    for j in range(3):
                        a=root+Vector((k*(.31-j*.015),-.23-j*.16,-.14-j*.04))
                        p.sweep([a,a+Vector((k*.05,-.14,-.12)),a+Vector((k*.018,-.32,-.26))],
                                [(.048,.11),(.054,.12),(.019,.035)],1 if s.id in ("SnowyOwl","Penguin") else (3 if s.id=="Phoenix" else 2),sides=6)

    def markings(self):
        s,b,p=self.s,self.body,self.head
        w,d,h,z=self.w,self.d,self.h,self.z
        if s.id in ("Owl","SnowyOwl","Penguin","Meerkat","Squirrel","Puppy","GoldenRetriever","Husky","Fox","FlameFox","ArcticFox","CinderWolf","Reindeer","Phoenix","MagmaDragon"):
            # Inset broad chest shield; just proud of the breast.
            b.sweep([(0,d*.44,z+h*.30),(0,d*.50,z+h*.12),(0,d*.49,z-h*.15),(0,d*.43,z-h*.39)],
                    [(w*.28,.07),(w*.33,.09),(w*.25,.072),(w*.07,.038)],3 if s.profile=="dragon" else 2)
        if s.id in ("Giraffe","Cheetah","Hyena","SnowLeopard","Deer"):
            for k in (-1,1):
                for index,(y,up) in enumerate([(-.30,.12),(-.13,-.13),(.02,.15),(.18,-.06),(.29,.17)]):
                    radius=.145 if s.id=="Giraffe" else (.064 if s.id=="Deer" else .090)
                    center=(k*(w*.49),y*d,z+up*h)
                    b.orb(center,(.033,radius,radius*.87),2 if s.id=="Deer" else 1)
                    if s.id=="SnowLeopard" and index%2==0:
                        b.orb((center[0]+k*.025,center[1],center[2]),(.016,.041,.037),0)
            if s.id=="Giraffe":
                for k in (-1,1):
                    for i in range(4):
                        t=.24+.18*i
                        b.orb((k*self.hw*(.365-.045*t),self.d*.24*(1-t)+(self.hy-.09)*t,z+t*(self.hz-.11-z)),
                              (.045,.11,.13),1)
            if s.id=="SnowLeopard":
                for k in (-1,1):
                    for t,u in [(.13,.13),(.28,-.10)]:
                        p.block((k*t,self.hy+self.hd*u,self.hz+self.hh*.499),(.102,.11,.026),1,.30)
        if s.id in ("Zebra","Kitten"):
            for i,normalized in enumerate((-.28,-.06,.18)):
                y=normalized*d
                for k in (-1,1):
                    # Stripes wrap the broad flank and its upper bevel.
                    path=[(k*w*.10,y,z+h*.502),(k*w*.33,y+.01,z+h*.502),
                          (k*w*.50,y+.07,z+h*.259),(k*w*.502,y+.15,z-h*(.26 if i!=1 else .12))]
                    for a,end in zip(path,path[1:]):
                        delta=.10 if s.id=="Zebra" else .058
                        b.badge([a,(a[0],a[1]+delta,a[2]),(end[0],end[1]+delta*.62,end[2]),end],
                                (k*.006,0,.004),1)
        if s.id in ("Pony","Zebra","Hyena","Warthog","Boar"):
            for i in range(4):
                y=self.hy-self.hd*.37-i*.23
                height=max(z+h*.48,self.hz+self.hh*.44-i*.24)
                owner=p if i<2 else b
                owner.sweep([(0,y,height-.09),(0,y-.05,height+.10),(0,y-.16,height+.21)],
                            [(.13,.19),(.126,.17),(.05,.05)],1,sides=6)
        if s.id in ("Badger","Husky","Raccoon","Kitten","Cheetah","Fox","ArcticFox","Wolf","FlameFox","GoldenRetriever","Pony"):
            def face_point(u,v):
                # Follow both bevels of the actual forehead instead of sinking a flat decal through it.
                k=1-max(0,abs(v)-.524)*.34/.476
                depth=min(k,1.68*k-abs(u))
                return (self.hw*u/2,self.hy+self.hd*depth/2+.012,self.hz+self.hh*v/2)
            def paint(rows,col):
                for (x0,x1,v),(x2,x3,v2) in zip(rows,rows[1:]):
                    for j in range(3):
                        t0,t1=j/3,(j+1)/3
                        p.badge([face_point(kitlib.lerp(x0,x1,t0),v),face_point(kitlib.lerp(x0,x1,t1),v),
                                 face_point(kitlib.lerp(x2,x3,t1),v2),face_point(kitlib.lerp(x2,x3,t0),v2)],(0,.004,0),col)
            if s.id in ("Badger","Husky","Pony"):
                paint([(-.08,.08,-.42),(-.24,.24,.06),(-.14,.14,.524),(-.19,.19,.90)],2)
            for side in (-1,1):
                if s.id=="Raccoon":
                    paint([(side*.35,side*.63,-.24),(side*.07,side*.85,-.05),
                           (side*.03,side*.94,.24),(side*.28,side*.78,.46),(side*.53,side*.62,.53)],1)
                if s.id in ("Badger","Cheetah"):
                    paint([(side*.22,side*.36,-.44),(side*.37,side*.59,-.12),
                           (side*.33,side*.84,.19),(side*.59,side*.85,.46)],1)
                if s.id in ("Fox","ArcticFox","Wolf","FlameFox","GoldenRetriever","Husky"):
                    paint([(side*.12,side*.42,-.68),(side*.16,side*.72,-.52),
                           (side*.26,side*.91,-.22),(side*.73,side*.97,-.06)],2)
                if s.id=="Kitten":
                    paint([(side*.29,side*.32,.37),(side*.20,side*.40,.524),(side*.13,side*.31,.91)],1)
                    for delta in (-.24,-.42):
                        paint([(side*.67,side*.92,delta),(side*.81,side*.94,delta+.07)],1)
        if s.id in ("Salamander","EmberGecko","CinderWolf","MagmaDragon","Hedgehog"):
            for i in range(4):
                y=(.29-i*.19)*d
                for k in ((-1,0,1) if s.id=="Hedgehog" else (0,)):
                    r=.22 if s.id=="Hedgehog" else .15
                    x=k*w*.33
                    base=z+h*(.39 if k else .45)
                    if s.id in ("Salamander","EmberGecko"):
                        b.block((x,y,base+.035),(.27,.19,.09),3)
                    else:
                        b.sweep([(x,y,base),(x+k*.06,y-.035,base+.15),(x+k*.10,y-.16,base+.31)],
                                [(r,r*.91),(r*.88,r*.81),(.015,.016)],1 if s.id=="Hedgehog" else 3,sides=5)
        if s.id=="LavaTortoise":
            b.block((0,-.05,z+.17),(w*1.07,d*1.03,h*1.28),1,.50)
            b.block((0,-.05,z+.14),(w*1.085,d*1.045,h*.24),3,.12)
            for i in (-1,0,1):
                yy=i*d*.215-.05
                b.block((0,yy,z+.17+h*.64),(.43,.31,.082),0,.22)
            for k in (-1,1):
                for i in (-1,0,1):
                    yy=i*.30-.05
                    panel=[(k*w*.25,yy-.10,z+.17+h*.644),(k*w*.25,yy+.10,z+.17+h*.644),
                           (k*w*.48,yy+.13,z+.17+h*.33),(k*w*.50,yy,z+.17+h*.29),
                           (k*w*.48,yy-.13,z+.17+h*.33)]
                    b.badge(panel,(k*.018,0,.028),3)
        if s.id=="Rhino":
            for y in (-.45,.41):
                b.block((0,y,z+.04),(w*1.035,.48,h*.99),1,.30)
        if s.id in ("Walrus","Seal","Kitten"):
            for k in (-1,1):
                for j in range(2):
                    p.sweep([(k*self.hw*.24,self.hy+self.hd*.50+.15,self.hz-self.hh*(.17+j*.055)),
                             (k*self.hw*(.38+.04*j),self.hy+self.hd*.50+.12,self.hz-self.hh*(.14+j*.09))],
                            [(.017,.015),(.009,.009)],1,sides=5)
        if s.id in ("GoldenRetriever","Reindeer","FlameFox","CinderWolf","Wolf"):
            for k in (-1,0,1):
                y0=self.hy+self.hd*(.08 if k else .20)
                p.sweep([(k*self.hw*.30,y0,self.hz-self.hh*.28),(k*self.hw*.31,y0+.035,self.hz-self.hh*.47),
                         (k*self.hw*.38,y0-.015,self.hz-self.hh*(.69 if k else .77))],
                        [(.16,.18),(.16,.16),(.026,.030)],2,sides=6)
        if s.id=="Lamb":
            for k in (-1,0,1):
                p.orb((k*.27,self.hy+.04,self.hz+self.hh*.44),(.23,.27,.19),0)
            for k in (-1,1):
                for y in (-.38,0,.38):
                    b.orb((k*w*.41,y,z+.17),(.19,.28,.27),0)
        if s.id in ("Goat","Moose"):
            p.sweep([(0,self.hy+self.hd*.27,self.hz-self.hh*.30),
                     (0,self.hy+self.hd*.28,self.hz-self.hh*.49),
                     (0,self.hy+self.hd*.20,self.hz-self.hh*.69)],[(.15,.12),(.14,.1),(.02,.03)],
                    2 if s.id=="Goat" else 1)

    def crown(self):
        s,p=self.s,self.head
        y,z=self.hy,self.hz+self.hh*.39
        for k in (-1,1):
            x=k*self.hw*.26
            def horn(points,radii,color):
                p.sweep([(x+k*a,y+b,z+c) for a,b,c in points],[(r,r) for r in radii],color)
            if s.id=="MagmaDragon":
                horn([(0,0,.02),(.12,-.12,.31),(.27,-.37,.52),(.43,-.57,.71)],
                     [.17,.145,.091,.012],2)
                p.sweep([(k*.31,y+.06,z-.02),(k*.29,y+.08,z+.17),(k*.26,y-.06,z+.34)],
                        [(.14,.13),(.105,.10),(.016,.020)],3,sides=5)
            if s.id in ("Goat","Gazelle"):
                tall=.75 if s.id=="Gazelle" else .50
                horn([(0,0,0),(.07,-.03,tall*.45),(.15,-.18,tall*.90),(.18,-.39,tall)],
                     [.115,.105,.073,.013],1)
            if s.id=="ObsidianRam":
                horn([(0,0,.03),(.18,-.03,.31),(.39,-.04,.34),(.53,.01,.14),(.50,.10,-.07),
                      (.36,.16,-.13),(.30,.19,-.035),(.36,.20,.035)],
                     [.16,.17,.16,.145,.12,.09,.057,.019],3)
            if s.id in ("Deer","Reindeer","Moose"):
                wide=1.35 if s.id=="Moose" else .93
                if s.id=="Moose":
                    outline=[(0,0),(.14,.36),(.33,.52),(.39,.35),(.52,.62),(.60,.44),(.77,.68),
                             (.80,.40),(.74,.22),(.44,.12),(.18,.15)]
                    p.badge([(x+k*a*wide,y-.10,z+b) for a,b in outline],(0,.15,0),3)
                else:
                    horn([(0,0,0),(.12,-.04,.31),(.30,-.09,.50),(.44,-.21,.76)],
                         [.091,.081,.072,.024],3 if s.id=="Reindeer" else 1)
                    horn([(.13,-.04,.30),(.05,.04,.50),(.02,.10,.67)],[.063,.049,.019],3 if s.id=="Reindeer" else 1)
                    if s.id=="Reindeer":
                        horn([(.32,-.10,.52),(.43,.02,.62),(.47,.05,.71)],[.056,.037,.014],3)
            if s.id=="Giraffe":
                horn([(0,0,0),(.05,-.03,.30)],[.082,.070],0)
                p.orb((x+k*.05,y-.03,z+.31),(.10,.09,.095),1)
            if s.id=="Owl":
                horn([(0,.03,0),(.14,0,.15),(.32,-.09,.31)],[.15,.13,.017],1)
        if s.id=="Lion":
            p.block((0,y-.015,self.hz),(1.48,.56,1.45),1,.41)
            for i in range(10):
                a=i*math.tau/10
                p.sweep([(math.cos(a)*.48,y+.09,self.hz+math.sin(a)*.47),
                         (math.cos(a)*.69,y+.09,self.hz+math.sin(a)*.65),
                         (math.cos(a)*.86,y-.02,self.hz+math.sin(a)*.82-.06)],
                        [(.24,.23),(.23,.22),(.085,.075)],1 if i%3 else 3,sides=6)
        if s.id in ("Phoenix","Duckling"):
            for k in (-1,0,1):
                height=(.57 if s.id=="Phoenix" else .19)*(1-.28*abs(k))
                p.sweep([(k*.09,y,z),(k*.15,y-.08,z+height*.49),(k*.24,y-.22,z+height)],
                        [(.10,.09),(.095,.075),(.015,.013)],2 if s.id=="Phoenix" else 0)

    def build(self):
        vertices=[v for p in self.parts.values() for v in p.verts]
        lo=Vector(tuple(min(v[i] for v in vertices) for i in range(3)))
        hi=Vector(tuple(max(v[i] for v in vertices) for i in range(3)))
        scale=self.s.length/(hi.y-lo.y)
        offset=Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))
        size=(hi-lo)*scale
        manifest={"id":self.s.id,"zone":self.s.zone,"bodyType":self.s.family,
                  "size":[round(v,5) for v in (size.x,size.z,size.y)],"parts":{}}
        mat=bpy.data.materials.new("Toy lacquer")
        mat.use_nodes=True
        shader=mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Roughness"].default_value=.55
        vc=mat.node_tree.nodes.new("ShaderNodeVertexColor")
        vc.layer_name="Col"
        mat.node_tree.links.new(vc.outputs["Color"],shader.inputs["Base Color"])
        colors=[tuple(c/255 for c in rgb)+(1,) for rgb in self.s.rgb]
        tris=0
        for p in self.parts.values():
            me=bpy.data.meshes.new(p.name)
            me.from_pydata([(v-p.pivot)*scale for v in p.verts],[],p.faces)
            me.update()
            attr=me.color_attributes.new(name="Col",type="BYTE_COLOR",domain="CORNER")
            me.color_attributes.active_color=attr
            surface_area=[0.0]*len(colors)
            for poly,index in zip(me.polygons,p.colors):
                surface_area[index]+=poly.area
                for loop in poly.loop_indices:
                    attr.data[loop].color_srgb=colors[index]
            bm=bmesh.new()
            bm.from_mesh(me)
            bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
            bm.to_mesh(me)
            bm.free()
            ob=bpy.data.objects.new(p.name,me)
            bpy.context.scene.collection.objects.link(ob)
            ob.location=(p.pivot-offset)*scale
            me.materials.append(mat)
            me.calc_loop_triangles()
            tris+=len(me.loop_triangles)
            main_color=max(range(len(colors)),key=surface_area.__getitem__)
            manifest["parts"][p.name]={"pivot":game(ob.location),"color":self.s.rgb[main_color]}
            ob.select_set(True)
        assert tris<3000,(self.s.id,tris)
        bpy.context.view_layer.update()
        return manifest,[(v-offset)*scale for v in vertices]

def preview(name,vertices,*,view=(-.86,1.16,.51),exposure=-.55):
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.device="CPU"
    scene.cycles.samples=8
    scene.cycles.use_denoising=True
    scene.render.resolution_x=scene.render.resolution_y=512
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format="PNG"
    scene.render.image_settings.color_mode="RGBA"
    scene.render.film_transparent=True
    scene.view_settings.view_transform="Standard"
    scene.view_settings.exposure=exposure
    world=bpy.data.worlds.new("Softbox")
    world.use_nodes=True
    world.node_tree.nodes["Background"].inputs[0].default_value=(.83,.89,1,1)
    world.node_tree.nodes["Background"].inputs[1].default_value=.43
    scene.world=world
    direction=Vector(view).normalized()
    rotation=(-direction).to_track_quat("-Z","Y")
    right=rotation@Vector((1,0,0))
    up=rotation@Vector((0,1,0))
    def interval(axis):
        values=[v.dot(axis) for v in vertices]
        return min(values),max(values)
    lr,bt,depth=(interval(axis) for axis in (right,up,direction))
    center=right*sum(lr)*.5+up*sum(bt)*.5+direction*sum(depth)*.5
    extent=max(lr[1]-lr[0],bt[1]-bt[0])
    cam_data=bpy.data.cameras.new("Portrait")
    cam_data.type="ORTHO"
    cam_data.ortho_scale=extent*1.19
    cam=bpy.data.objects.new("Portrait",cam_data)
    scene.collection.objects.link(cam)
    cam.location=center+direction*25
    cam.rotation_euler=rotation.to_euler()
    scene.camera=cam
    for label,loc,power in [("Key",(-1,1.6,2.3),82),("Fill",(1.3,.8,.9),38),("Rim",(.7,-1.6,1.7),65)]:
        data=bpy.data.lights.new(label,"AREA")
        data.energy=power*extent**2
        data.shape="DISK"
        data.size=extent*1.5
        ob=bpy.data.objects.new(label,data)
        scene.collection.objects.link(ob)
        ob.location=center+Vector(loc)*extent
        ob.rotation_euler=(center-ob.location).to_track_quat("-Z","Y").to_euler()
    scene.render.filepath=str(OUT/(name+".png"))
    for area in bpy.context.screen.areas:
        if area.type=="VIEW_3D":
            space=area.spaces.active
            space.region_3d.view_rotation=rotation
            space.region_3d.view_distance=extent*1.85
            space.region_3d.view_location=center
            space.shading.color_type="VERTEX"
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(BLENDS/(name+".blend")),compress=True)
    bpy.ops.render.render(write_still=True)

def main():
    OUT.mkdir(parents=True,exist_ok=True)
    BLENDS.mkdir(parents=True,exist_ok=True)
    selected=set(sys.argv[sys.argv.index("--")+1:]) if "--" in sys.argv else set()
    for i,line in enumerate(ROSTER.strip().splitlines()):
        spec=read_spec(i,line)
        if selected=={"--verify-blends"}:
            bpy.ops.wm.open_mainfile(filepath=str(BLENDS/(spec.id+".blend")),load_ui=False)
            parts=json.loads((OUT/(spec.id+".json")).read_text())["parts"]
            objects={o.name:o for o in bpy.context.scene.objects if o.type=="MESH"}
            assert objects.keys()==parts.keys()
            for name,ob in objects.items():
                assert not ob.modifiers and not ob.parent
                attribute=ob.data.color_attributes.active_color
                assert attribute.name=="Col" and attribute.domain=="CORNER"
                assert game(ob.location)==parts[name]["pivot"]
                for polygon in ob.data.polygons:
                    assert len({tuple(attribute.data[k].color_srgb) for k in polygon.loop_indices})==1
            assert bpy.context.scene.cycles.device=="CPU" and bpy.context.scene.render.engine=="CYCLES"
            print("VERIFIED SOURCE",spec.id)
            continue
        if selected and spec.id not in selected:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        animal=Animal(spec)
        animal.sculpt()
        manifest,vertices=animal.build()
        bpy.context.view_layer.objects.active=bpy.data.objects["Body"]
        bpy.ops.export_scene.gltf(filepath=str(OUT/(spec.id+".glb")),export_format="GLB",use_selection=True,
                                  export_materials="NONE",export_vertex_color="ACTIVE",export_all_vertex_colors=True,
                                  export_active_vertex_color_when_no_material=True,export_yup=True)
        (OUT/(spec.id+".json")).write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
        preview(spec.id,vertices)
        print("FINISHED",spec.id,flush=True)

if __name__=="__main__":
    main()
