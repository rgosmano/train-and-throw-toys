"""Build missing Giant Toy Box props in Blender. Optional names follow --."""
import math
import sys
from pathlib import Path
from uuid import uuid4

import bmesh
import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import bake_textures as baker
import kitlib
from prop_kit_common import ART, Model

TAU = math.tau
sin, cos, pi = math.sin, math.cos, math.pi
CREAM, WOOD, EDGE, BROWN = "FFF0C5", "E8AF72", "AF704C", "71453A"
TEAL, MINT, JADE = "13988F", "79DFC0", "236D67"
RED, PINK, GOLD, YELLOW = "EF6255", "FF9DA4", "F6AC41", "FFDA68"
BLUE, SKY, NAVY = "468AC9", "98E2F5", "334663"
PLUM, LILAC, INK = "825780", "B79ADC", "423748"
ICE, SNOW, COAL, FIRE = "B7E5FB", "FFFBEC", "4D4357", "FF813B"
OUT = ART / "exports_tex" / "props"
SOURCES = ART / "blender" / "props"


def plate(m, path, y, thickness, color):
    """Extrude a drawn silhouette in the front plane."""
    bm = m.mesh(color, None)
    rims = [[bm.verts.new((x, depth, z)) for x, z in path] for depth in (y, y+thickness)]
    bm.faces.new(rims[0])
    bm.faces.new(rims[1][::-1])
    for i in range(len(path)):
        j = (i+1) % len(path)
        bm.faces.new((rims[0][i], rims[0][j], rims[1][j], rims[1][i]))


def turned(m, profile, color, x=0, y=0, n=32):
    m.lathe((x,y,0), profile, color, sides=n)


def hoop(m, center, radius, cord, color, n=32):
    x,y,z = center
    m.tube([(x+radius*cos(TAU*i/n), y+radius*sin(TAU*i/n),z) for i in range(n)],
           cord, color, sides=8, closed=True)


def arc(m, x, y, z, rx, rz, tube, color, n=22):
    m.tube([(x+rx*cos(pi*i/n), y, z+rz*sin(pi*i/n)) for i in range(n+1)], tube,color)


def badge(m, x,y,z,r,color):
    m.oval((x,y,z),(r,r*.28,r),color,seg=16,rings=6)


def crayon(m, x=0, y=0, size=1, wax=RED, paper=PINK, ink=PLUM):
    def layer(profile, color):
        turned(m, [(r*size,z*size) for r,z in profile], color,x,y,20)
    layer([(1.12,0),(1.25,.16),(1.25,9.7),(1.17,9.8),(.36,11.56),(.16,12)],wax)
    layer([(1.25,.92),(1.32,1.02),(1.32,8.95),(1.25,9.02)],paper)
    for z in (1.32,1.72,8.13,8.53):
        layer([(1.335,z),(1.335,z+.14)],ink)
    # Diamond-shaped foil wrapper stamp.
    plate(m,[(x,yz*size) for x,yz in [(x,6.8),(x+.86*size,5),(x,3.2),(x-.86*size,5)]],
          y-1.34*size,.14*size,ink)
    m.star((x,y-1.365*size,5*size),(0,-1,0),.48*size,CREAM)


def duck(m):
    m.oval((0,.25,1.8),(2.35,2.65,1.65),YELLOW,seg=28,rings=14)
    m.oval((0,2.05,2.45),(1.15,1.55,1.05),GOLD)
    m.oval((0,-1.15,4.1),(1.66,1.54,1.7),YELLOW,seg=24,rings=12)
    for side in (-1,1):
        m.oval((side*1.95,.38,2.0),(.53,1.5,.84),GOLD)
        x, y = side*.98,-2.33
        m.oval((x,y,4.55),(.28,.22,.34),INK)
        m.oval((x-.04,y-.18,4.65),(.08,.065,.08),CREAM,seg=10,rings=5)
    m.oval((0,-2.68,3.68),(1,.89,.24),"D46B36")
    m.oval((0,-2.78,3.89),(1.11,1.01,.28),FIRE)
    turned(m,[(1.32,0),(1.75,.17),(1.65,.4)],GOLD)


def top(m):
    turned(m,[(.06,0),(.24,.18),(.33,.62)],EDGE)
    turned(m,[(.27,.5),(1.4,1.04),(2.35,1.85),(2.76,2.45),(2.77,2.59)],TEAL)
    turned(m,[(2.75,2.39),(2.92,2.48),(2.92,2.7),(2.70,2.76)],GOLD)
    turned(m,[(2.76,2.68),(2.55,2.96),(1.85,3.26),(.5,3.51)],RED)
    turned(m,[(1.82,3.24),(1.58,3.35),(1.45,3.36)],CREAM)
    turned(m,[(.43,3.38),(.37,3.78),(.32,4.49),(.56,4.6),(.59,4.86),(.42,5)],WOOD)
    for i in range(12):
        a = TAU*i/12
        m.oval((2.35*cos(a),2.35*sin(a),3.03),(.1,.1,.07),CREAM,seg=8,rings=4)


def rings(m):
    turned(m,[(2.9,0),(3.35,.2),(3.45,.6),(3.23,1.0),(2.82,1.12)],WOOD)
    turned(m,[(.42,.9),(.42,7.65),(.33,7.92),(.15,8)],EDGE)
    for z,r,c in [(1.56,2.58,RED),(2.77,2.23,GOLD),(3.98,1.87,MINT),(5.19,1.52,BLUE),(6.37,1.12,LILAC)]:
        # Annular turned moulding leaves a real hole round the spindle.
        profile=[(.52,z-.49),(r-.42,z-.59),(r,z-.39),(r+.14,z),(r,z+.41),(r-.43,z+.58),(.52,z+.47),(.52,z-.48)]
        kitlib.lathe(m.mesh(c,None),profile,32,cap=False)


def blocks(m):
    for j,(x,y,c,letter) in enumerate([(-.23,0,TEAL,"A"),(.16,.09,RED,"B"),(-.08,.13,GOLD,"C")]):
        z=1.5+j*3
        m.box((x,y,z),(3,3,3),WOOD,.23)
        for dx in (-1.22,1.22):
            m.box((x+dx,y-1.49,z),(.21,.15,2.65),c,.08)
        for dz in (-1.22,1.22):
            m.box((x,y-1.49,z+dz),(2.65,.15,.21),c,.08)
        m.sign(letter,(x,y-1.53,z),1.69,1.82,c,"Face "+letter)
        m.star((x+1.51,y,z),(1,0,0),.78,c)


def marble(m):
    # Twist coloured gores across a single closed sphere, like pulled glass.
    mesh_by_color={}
    def p(j,i):
        lat=-pi/2+pi*j/24
        a=TAU*i/48+1.55*sin(lat)+.28*sin(3*lat)
        return (1.5*cos(lat)*cos(a),1.5*cos(lat)*sin(a),1.5+1.5*sin(lat))
    for i in range(48):
        c=[TEAL]*7+[JADE]*2+[MINT]*2+[CREAM]+[GOLD]*2+[RED]*2
        color=c[i%16]
        bm=m.mesh(color,None)
        cache=mesh_by_color.setdefault(color,{})
        for j in range(24):
            ids=[(j,i),(j,(i+1)%48),(j+1,(i+1)%48),(j+1,i)]
            ids=list(dict.fromkeys((v,0 if v in (0,24) else u) for v,u in ids))
            for key in ids:
                if key not in cache:
                    cache[key]=bm.verts.new(p(*key))
            face=bm.faces.new([cache[k] for k in ids])
            face.smooth=True


def peg_tree(m):
    turned(m,[(1.7,0),(2,.28),(1.65,.65),(.81,.98),(.69,7.8)],WOOD)
    for side in (-1,1):
        m.rod((0,0,4.1),(side*2.5,.1,7),.47,WOOD)
        m.oval((side*2.5,.1,8.0),(2.1,1.56,2.52),TEAL if side==1 else MINT,seg=20,rings=10)
    m.oval((0,0,10.35),(2.77,2.1,3.65),"6DC677",seg=24,rings=12)
    for x,z in [(-2.7,8),(0,11),(2.55,8.45)]:
        badge(m,x,-1.49 if x else -2.05,z,.31,GOLD)
    turned(m,[(.86,2.09),(.82,2.28)],EDGE)


def lollipop(m):
    turned(m,[(1.3,0),(1.45,.18),(1.24,.4),(.45,.58),(.41,7.48)],WOOD)
    m.oval((0,0,8.83),(3.12,.85,3.13),RED,seg=32,rings=14)
    pts=[]
    for i in range(100):
        a=i/99*TAU*2.4
        r=.12+2.82*i/99
        pts.append((r*cos(a),-.83*math.sqrt(max(.01,1-(r/3.13)**2)),8.83+r*sin(a)))
    m.tube(pts,.215,CREAM,sides=8)
    for s in (-1,1):
        plate(m,[(0,5.55),(s*1.3,6.29),(s*1.48,5.19),(s*.72,5.35),(s*.4,4.83)],
              -.48,.37,TEAL)
    badge(m,0,-.56,5.58,.42,GOLD)


def cloud(m):
    outline=[(-14,-1.0),(-15,.0),(-14.8,1.7),(-13.7,2.9),(-11.6,3.35),(-10.2,3.0),
             (-9.6,4.9),(-8.1,6.25),(-6.2,6.5),(-4.5,5.9),(-3.5,7.7),(-1.6,8.8),
             (.55,8.95),(2.6,8.15),(4,6.7),(4.8,5),(6.2,5.85),(8.3,5.8),(10,4.75),
             (10.6,3.55),(12.0,3.65),(13.8,2.85),(15,1.2),(14.85,-.45),(13.85,-1.55),
             (11.6,-2.05),(-11.8,-2.05)]
    # A shallow stuffed cushion. Ring contours converge into a broad domed face.
    bm=m.mesh("E5F4F7",None)
    rims=[]
    for scale,depth in [(.74,1.44),(.96,1.03),(1,.30),(1,-.26),(.976,-.86),(.91,-1.26),(.70,-1.57)]:
        rims.append([bm.verts.new((x*scale,depth,2.5+(z-2.5)*scale)) for x,z in outline])
    for a,b in zip(rims,rims[1:]):
        for i in range(len(outline)):
            j=(i+1)%len(outline)
            bm.faces.new((a[i],a[j],b[j],b[i])).smooth=True
    for rim in (rims[0],rims[-1]):
        bm.faces.new(rim)
    m.tube([(x,.09,z) for x,z in outline],.14,"9DCCDC",sides=8,closed=True)
    for x,z in [(-8,1.45),(-4.5,3.55),(5.3,2.75)]:
        m.tube([(x-.78,-1.59,z-.23),(x-.45,-1.62,z+.06),(x,-1.64,z+.17),
                (x+.47,-1.62,z+.11)],.11,"BDDAE5")


def gate(m):
    for s in (-1,1):
        x=s*39.8
        m.box((x,0,1.5),(10.4,10,3),TEAL,.65)
        for i,c in enumerate((MINT,WOOD,GOLD)):
            z=6+i*7
            m.box((x,0,z),(7.8,7.7,7),c,.55)
            m.box((x,-3.85,z),(6.12,.3,5.4),CREAM,.42)
            m.star((x,-4.08,z),(0,-1,0),1.88,TEAL if i%2==0 else RED)
    m.box((0,0,25.15),(88.8,8.1,8.0),RED,.85)
    m.box((0,-.05,28.85),(90,9.25,2.3),WOOD,.78)
    m.box((0,-4.12,25.35),(56,.68,6.36),EDGE,.52)
    m.box((0,-4.53,25.35),(54.8,.34,5.37),CREAM,.38)
    for x in (-32.4,32.4):
        m.box((x,-4.2,26.3),(3.0,.69,5.4),GOLD,.5)
        for z in (24.45,27.95):
            badge(m,x,-4.62,z,.34,BROWN)


def pinwheel(m):
    turned(m,[(.78,0),(1,.18),(.83,.4),(.21,.52),(.19,6.15)],WOOD)
    for i,c in enumerate([RED,GOLD,MINT,BLUE,LILAC]):
        a=TAU*i/5
        def blade(points, y, color):
            plate(m,[(x*cos(a)-z*sin(a),6.1+x*sin(a)+z*cos(a)) for x,z in points],y,.14,color)
        blade([(0,0),(.58,1.12),(.61,2.12),(.43,2.59),(.13,2.79),(-.23,2.75),
               (-.76,2.42),(-1,2.02),(-1.05,1.45)],-.27,c)
        blade([(0,0),(-1,2.02),(-.71,1.32),(-.51,.78)],-.44,CREAM)
    badge(m,0,-.56,6.1,.47,GOLD)
    badge(m,0,-.71,6.1,.19,BROWN)


def basket(m):
    m.box((0,0,1.45),(4.92,3.25,2.75),EDGE,.45)
    for side in (-1,1):
        for i in range(9):
            m.box(((i-4)*.5,side*1.61,1.42),(.25,.13,2.43),WOOD,0)
        for i in range(5):
            m.box((side*2.46,(i-2)*.54,1.42),(.12,.25,2.43),WOOD,0)
    for i in range(4):
        z=.48+i*.58
        for side in (-1,1):
            m.box((0,side*1.71,z),(4.98,.16,.25),GOLD,.05)
            m.box((side*2.48,0,z),(.15,3.44,.25),GOLD,.05)
    m.box((0,0,2.91),(5.21,3.61,.38),BROWN,.14)
    m.box((0,0,3.12),(5.01,3.43,.22),WOOD,.1)
    for y in (-.83,.83):
        arc(m,0,y,3.17,2.05,2.08,.19,EDGE)
    m.box((.86,-.2,3.27),(1.47,3.12,.13),CREAM,.06)
    m.box((.86,-1.79,2.76),(1.48,.13,1.13),RED,.05)
    for x in (.34,.7,1.06,1.42):
        m.box((x,-1.86,2.78),(.12,.04,1.04),PINK,.01)
    for z in (2.47,2.86,3.21):
        m.box((.86,-1.89,z),(1.43,.04,.1),CREAM,.01)


def can(m):
    turned(m,[(1.44,0),(1.6,.19),(1.86,2.63),(1.64,3.1),(1.23,3.28)],TEAL)
    turned(m,[(1.61,.24),(1.66,.45)],MINT)
    turned(m,[(1.02,3.18),(1.02,3.3)],JADE)
    hoop(m,(0,0,3.27),1.04,.11,MINT)
    m.tube([(-1.5,0,.93),(-2.44,0,.91),(-3.01,0,1.35),(-3.22,0,2.33),
            (-3.04,0,3.15),(-2.34,0,3.58),(-1.28,0,2.88)],.25,MINT)
    axis=Vector((.75,0,.78)).normalized()
    start=Vector((1.16,0,.82))
    end=Vector((3.63,0,3.62))
    kitlib.tube(m.mesh(TEAL,None),[start,end],.66,segs=20,radfn=lambda t:1-.47*t)
    kitlib.tube(m.mesh(GOLD,None),[end-axis*.19,end+axis*.38],.83,segs=24,radfn=lambda t:.48+.52*t)
    ax,ay,az=kitlib.frame_from(axis)
    for i in range(8):
        offset=.48*(ax*cos(TAU*i/8)+ay*sin(TAU*i/8))
        pt=end+axis*.395+offset
        m.rod(pt,pt+axis*.02,.073,BROWN,sides=8)
    m.star((0,-1.81,1.73),(0,-1,0),.57,CREAM)


def pine(m):
    turned(m,[(2.0,0),(2.2,.28),(2.08,.53),(.84,.72),(.77,5.6)],WOOD)
    for angle in (pi/2,0):
        # Interlocking cut-card panels with a visible kraft edge.
        path=[(-4.05,3.1),(-1.96,7.42),(-3.15,7.11),(-1.34,10.66),(-2.18,10.48),
              (0,16),(2.18,10.48),(1.34,10.66),(3.15,7.11),(1.96,7.42),(4.05,3.1)]
        def panel(points,depth,thick,color):
            bm=m.mesh(color,None)
            ring=[]
            for y in (depth,depth+thick):
                ring.append([bm.verts.new((x*cos(angle)-y*sin(angle),x*sin(angle)+y*cos(angle),z)) for x,z in points])
            bm.faces.new(ring[0])
            bm.faces.new(ring[1][::-1])
            for i in range(len(points)):
                j=(i+1)%len(points)
                bm.faces.new((ring[0][i],ring[0][j],ring[1][j],ring[1][i]))
        panel(path,-.22,.44,WOOD)
        small=[(x*.94,3.26+(z-3.1)*.956) for x,z in path]
        for y in (-.255,.22):
            panel(small,y,.035,JADE if angle else "408C65")
    for z,w in [(5.2,2.35),(8.8,1.55),(12.05,.82)]:
        m.tube([(-w,-.29,z+.54),(0,-.29,z),(w,-.29,z+.54)],.085,MINT,sides=6)


def mushroom(m):
    turned(m,[(1.57,0),(1.77,.29),(1.29,1.04),(.98,2.47),(1.30,3.82)],CREAM)
    turned(m,[(1.13,3.45),(2.82,3.64),(3,3.94),(2.84,4.16)],WOOD)
    turned(m,[(2.91,3.88),(3.04,4.12),(2.88,4.59),(2.47,5.12),(1.80,5.63),(.98,5.93),(.15,6.04)],RED)
    for i in range(8):
        a=TAU*i/8+.1
        center=(2.42*cos(a),2.42*sin(a),5.1)
        kitlib.ell(m.mesh(CREAM,None),center,(.41,.37,.094),
                   axes=kitlib.frame_from((cos(a)*.68,sin(a)*.68,.74)),useg=14,vseg=6)
    m.oval((-.38,0,5.94),(.53,.45,.11),CREAM)


def acorn(m):
    turned(m,[(.38,0),(.87,.18),(1.55,.87),(1.98,2.09),(2.0,3.12),(1.73,3.78)],WOOD)
    turned(m,[(1.96,3.03),(2.28,3.19),(2.34,3.56),(2.1,4.15),(1.46,4.61),(.55,4.85)],BROWN)
    hoop(m,(0,0,3.3),2.2,.14,EDGE)
    for i in range(14):
        a=TAU*i/14
        m.tube([(1.44*cos(a),1.44*sin(a),4.58),(1.91*cos(a+.1),1.91*sin(a+.1),4.27),
                (2.15*cos(a+.17),2.15*sin(a+.17),3.97)],.085,EDGE,sides=6)
    m.tube([(0,0,4.64),(.22,0,5.16),(.55,0,5.4)],.23,EDGE)
    plate(m,[(.31,5.02),(.87,5.74),(1.89,5.79),(1.55,5.24),(.81,5.01)],-.12,.22,JADE)
    for s in (-1,1):
        badge(m,s*.78,-1.82,2.26,.19,INK)
        badge(m,s*1.09,-1.65,1.98,.22,PINK)
    m.tube([(-.32,-1.985,2.03),(0,-2,1.9),(.32,-1.985,2.03)],.064,BROWN)
    for z in (.48,.78,1.08):
        m.rod((-.1,-(.59+.72*z),z),(.1,-(.63+.72*z),z+.10),.055,CREAM)


def pail(m):
    kitlib.lathe(m.mesh(RED,None),[(1.68,0),(1.82,.2),(2.22,3.28),(2.12,3.35),
                  (2.02,3.08),(1.64,.35)],32,cap=True)
    hoop(m,(0,0,3.29),2.19,.15,GOLD)
    hoop(m,(0,0,.36),1.84,.07,GOLD)
    arc(m,0,0,2.99,2.34,2.44,.17,TEAL)
    for x in (-2.23,2.23):
        m.oval((x,0,2.99),(.23,.32,.32),GOLD)
    m.star((0,-2.07,1.97),(0,-1,0),.69,CREAM)


def castle(m):
    m.box((0,0,.25),(7.7,5.3,.5),"E8A858",.28)
    m.box((0,0,1.78),(6.8,4.25,3.2),"F1B96B",.22)
    for x in (-2.93,2.93):
        for y in (-1.83,1.83):
            turned(m,[(1.03,.27),(1.14,.52),(.88,4.03),(1.04,4.18),(1.05,4.67)],WOOD,x,y,16)
            for i in range(6):
                a=TAU*i/6
                m.box((x+.82*cos(a),y+.82*sin(a),4.87),(.45,.45,.59),WOOD,.06)
    for x in (-1.73,-.86,0,.86,1.73):
        m.box((x,-1.89,3.54),(.56,.59,.62),GOLD,.08)
    plate(m,[(-.82,.39),(.82,.39),(.82,1.67),(.58,2.11),(0,2.42),(-.58,2.11),(-.82,1.67)],-2.17,.08,EDGE)
    turned(m,[(1.22,3.15),(1.02,5.38)],"EFC384",0,.56,20)
    turned(m,[(1.35,5.28),(.09,6.98)],TEAL,0,.56,18)
    m.rod((0,.56,6.78),(0,.56,7.94),.09,BROWN)
    plate(m,[(0,7.83),(1.49,7.55),(0,7.19)],.51,.1,RED)


def acacia(m):
    # Bent kraft trunk and broad, low canopy of overlapping cut-card boughs.
    plate(m,[(-1.52,0),(1.42,0),(.75,1.15),(.56,5.0),(3.44,8.7),(5.18,9.65),(5.04,10.1),
             (3.03,9.61),(.34,7.78),(-.08,9.37),(-1.04,9.68),(-.64,7.03),(-2.61,8.78),
             (-4.25,9.29),(-4.51,8.91),(-2.76,7.78),(-.68,4.68),(-.82,1.37)],-.42,.94,EDGE)
    for x,z,w,h,c in [(-3.78,9.47,3.9,2.37,"AAC166"),(3.98,10,4.1,2.42,"83B87B"),(.3,11.24,5.27,2.76,"A1C46D")]:
        shape=[(-1,.15),(-.84,.58),(-.54,.68),(-.32,.91),(.04,1),(.34,.91),(.52,.74),(.81,.68),(1,.26),(.92,.06),(.25,0),(-.6,.01)]
        base=[(x+w*u,z+h*v) for u,v in shape]
        y=-.83 if z>11 else -.46
        plate(m,base,y,1.18,WOOD)
        plate(m,[(x+.965*(a-x),z+.10+.91*(b-z)) for a,b in base],y-.05,.06,c)
        for dx in (-.35,.34):
            m.tube([(x+w*dx-.45,y-.09,z+.55),(x+w*dx,y-.10,z+.72),(x+w*dx+.32,y-.09,z+.68)],.07,JADE,sides=6)
    turned(m,[(1.78,0),(2.03,.24),(1.72,.56)],WOOD)


def ice(m):
    for x,y,z,size,c in [(-1.29,0,1.36,2.72,"78C8E4"),(1.27,.17,1.24,2.48,"91D9EE"),(-.17,.14,3.91,2.5,"AEDFF2")]:
        m.box((x,y,z),(size,size,size),c,.39)
        front=y-size/2-.015
        for dx,dz,l in [(-.14,.23,.27),(.19,-.17,.15)]:
            m.tube([(x+size*dx,front,z+size*dz),(x+size*(dx+l),front,z+size*(dz+l*.56))],.08,SNOW,sides=8)
        m.star((x-size*.28,front,z+size*.12),(0,-1,0),.16,CREAM)


def dome(m, profile, glass, rim):
    # An open viewing window makes the miniature visible with an opaque paint atlas.
    bm=m.mesh(glass,None)
    strips=[]
    for r,z in profile:
        strips.append([bm.verts.new((r*cos(pi*i/28),r*sin(pi*i/28),z)) for i in range(29)])
    for low,high in zip(strips,strips[1:]):
        for i in range(28):
            face=bm.faces.new((low[i],low[i+1],high[i+1],high[i]))
            face.smooth=True
    for side in (-1,1):
        m.tube([(side*r,0,z) for r,z in profile],.105,rim,sides=8)


def globe(m):
    turned(m,[(2.26,0),(2.56,.22),(2.51,.57),(2.19,1.0),(2.4,1.24),(2.36,1.48)],BLUE)
    hoop(m,(0,0,.43),2.46,.10,GOLD)
    turned(m,[(2.2,1.29),(2.15,1.62),(1.64,1.72)],SNOW)
    dome(m,[(2.14,1.47),(2.55,2.08),(2.86,2.98),(2.88,3.86),(2.55,4.94),(1.98,5.64),
            (1.21,6.15),(.55,6.38),(.055,6.43)],"B3E1EB",SNOW)
    for x,y,z,h in [(-.77,.07,1.59,3.55),(.8,.31,1.6,2.47)]:
        m.rod((x,y,z),(x,y,z+h*.43),.19,EDGE)
        for f,r in [(.21,.27),(.42,.22),(.62,.17)]:
            turned(m,[(h*r,z+h*f),(.035,z+h*(f+.38))],TEAL if f<.6 else MINT,x,y,14)
    for i,(x,z) in enumerate([(-1.83,3.7),(1.63,4.13),(.18,5.27),(1.14,2.7),(-.25,3.73)]):
        m.star((x,.47,z),(0,-1,0),.18 if i%2 else .22,SNOW)
    badge(m,0,-2.33,.88,.3,GOLD)


def cotton(m):
    turned(m,[(1.5,0),(1.72,.21),(1.37,.64),(.70,.77),(.58,5.1)],WOOD)
    for j,(z,r,h) in enumerate([(2.5,3.97,4.9),(5.42,3.23,4.25),(8.34,2.43,3.78),(10.77,1.51,3.23)]):
        kitlib.lathe(m.mesh(["9ECFE5",ICE,"DAEBEE","E1F0F4"][j],None),
            [(r*.84,z),(r,z+.35),(r*.90,z+h*.30),(r*.57,z+h*.65),(.11,z+h)],
            32,wave=lambda a,height:.12*cos(8*a)*min(1,(z+h-height)/.7))
        for i in range(8):
            a=TAU*i/8+.16*j
            m.oval((r*.69*cos(a),r*.69*sin(a),z+.57),(r*.38,r*.38,.74),SNOW,seg=10,rings=5)


def volcano(m):
    n=32
    rings=[]
    for r,z in [(8.9,0),(9.6,.8),(8.75,2.8),(6.7,7.4),(5.67,11.3),(4.85,15.8),(4.24,18.45),(4,19.15),(2.68,18.65),(2.37,16.8)]:
        ring=[]
        for i in range(n):
            a=TAU*i/n
            rr=r*(1+.05*sin(3*a)+.042*cos(5*a+z*.065)+.031*sin(8*a))
            ring.append(Vector((rr*cos(a),rr*sin(a),z+(min(1,z/2))*(.29*cos(3*a)+.25*sin(5*a)))))
        rings.append(ring)
    bm=m.mesh(COAL,None)
    vs=[[bm.verts.new(p) for p in ring] for ring in rings]
    for low,high in zip(vs,vs[1:]):
        for i in range(n):
            j=(i+1)%n
            bm.faces.new((low[i],low[j],high[j],high[i]))
    bm.faces.new(vs[0][::-1])
    bm.faces.new(vs[-1])
    for j,r in enumerate((3.31,3.84)):
        pts=[(r*cos(TAU*i/n),r*sin(TAU*i/n),19.02+.28*cos(3*TAU*i/n)+.25*sin(5*TAU*i/n)) for i in range(n)]
        m.tube(pts,.39+j*.09,GOLD if not j else FIRE,sides=8,closed=True)
    turned(m,[(2.62,18.72),(2.75,18.93)],GOLD)
    # Drape hand-rolled strands over the actual noncircular mountain profile.
    for index,last in [(1,3),(7,4),(12,2),(18,4),(23,1),(28,3)]:
        path=[]
        for k in range(7,last-1,-1):
            i=(index+(1 if k in (3,4) else 0))%n
            v=rings[k][i].copy()
            v.x*=1.007
            v.y*=1.007
            path.append(v)
        m.tube(path,.56,FIRE,sides=10)
        m.oval(path[-1],(.63,.63,.76),FIRE)
        m.tube([(v.x*1.056,v.y*1.056,v.z+.23) for v in path],.19,GOLD,sides=8)


def spike(m):
    crayon(m,-.7,0,.88,"FF763E","CF5551",COAL)
    crayon(m,1.16,.46,.53,GOLD,"DF8252",BROWN)
    for x,y,r in [(-1.21,.42,1.18),(.15,.77,1.04),(.76,-.45,.84)]:
        m.oval((x,y,.42),(r,r*.8,.56),COAL,seg=10,rings=5)


def lamp(m):
    turned(m,[(1.68,0),(1.95,.26),(1.89,.57),(1.19,1.36),(1.51,2.02)],PLUM)
    hoop(m,(0,0,.47),1.88,.085,GOLD)
    turned(m,[(1.5,1.86),(1.62,2.08),(1.63,2.25)],GOLD)
    dome(m,[(1.53,2.17),(1.71,2.82),(1.67,3.68),(1.36,5.52),(.91,6.98),(.87,7.17)],"764763",PINK)
    for x,y,z,r,h,c in [(0,0,2.31,1.45,.38,FIRE),(-.46,-.27,3.07,.61,.89,FIRE),
              (-.44,-.22,3.78,.44,.55,GOLD),(.6,.01,4.12,.59,.83,RED),
              (.16,-.09,5.51,.66,.82,FIRE),(-.44,-.05,6.38,.28,.32,GOLD)]:
        m.oval((x,y,z),(r,r*.81,h),c,seg=18,rings=10)
    turned(m,[(.92,6.96),(1.04,7.11),(.99,7.35),(.67,7.96),(.53,8.04)],PLUM)
    hoop(m,(0,0,7.17),.98,.07,GOLD)
    badge(m,0,-1.49,.91,.17,GOLD)


# Target heights in studs. Width-driven assets have a separate lateral constraint.
MODELS = {
    "GiantCrayon":(crayon,12),"RubberDuck":(duck,6),"SpinningTop":(top,5),
    "StackingRings":(rings,8),"ToyBlockStack":(blocks,9),"Marble":(marble,3),
    "PegTree":(peg_tree,14),"LollipopTree":(lollipop,12),"Cloud":(cloud,None),"ZoneGate":(gate,30),
    "FlowerPinwheel":(pinwheel,9),"PicnicBasket":(basket,5.4),"WateringCan":(can,5.5),
    "CardboardPine":(pine,16),"ToadstoolStool":(mushroom,6),"AcornPlush":(acorn,6),
    "SandPail":(pail,6),"SandCastle":(castle,8),"CardboardAcacia":(acacia,14),
    "IceCubeStack":(ice,5.5),"SnowGlobe":(globe,7),"CottonPine":(cotton,14),
    "PlayDoughVolcano":(volcano,20),"CrayonSpike":(spike,11),"LavaLamp":(lamp,8)
}


def make_source(name):
    m=Model(name)
    draw,height=MODELS[name]
    draw(m)
    vertices=[v.co for colors in m.parts.values() for bm in colors.values() for v in bm.verts]
    lo,hi=[Vector([fn(v[i] for v in vertices) for i in range(3)]) for fn in (min,max)]
    center=(lo+hi)/2
    scale=height/(hi.z-lo.z) if height else 30/(hi.x-lo.x)
    scale_x=90/(hi.x-lo.x) if name=="ZoneGate" else scale
    for part,colors in m.parts.items():
        for color,bm in colors.items():
            for v in bm.verts:
                x,y,z=v.co
                v.co=(-(x-center.x)*scale_x,-(y-center.y)*scale,(z-lo.z)*scale)
            bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
            mesh=bpy.data.meshes.new(part+" "+color)
            bm.to_mesh(mesh)
            bm.free()
            ob=bpy.data.objects.new(mesh.name,mesh)
            bpy.context.collection.objects.link(ob)
            rgba=tuple(int(color[k:k+2],16)/255 for k in (0,2,4))+(1.,)
            col=mesh.color_attributes.new(name="Col",type="BYTE_COLOR",domain="POINT")
            for v in col.data:
                v.color_srgb=rgba
            mesh.color_attributes.active_color=col
            mat=bpy.data.materials.new("Enamel "+color)
            mat.use_nodes=True
            bsdf=mat.node_tree.nodes.get("Principled BSDF")
            bsdf.inputs["Base Color"].default_value=col.data[0].color
            bsdf.inputs["Roughness"].default_value=.16 if name=="Marble" else .44
            mat.diffuse_color=col.data[0].color
            mesh.materials.append(mat)
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.preferences.filepaths.file_preview_type="NONE"
    # Opening the editable file frames the actual toy from the display side.
    for area in bpy.context.screen.areas:
        if area.type=="VIEW_3D":
            space=area.spaces.active
            space.shading.color_type="MATERIAL"
            space.region_3d.view_distance=max((hi-lo)*scale)*1.65
            space.region_3d.view_location=(0,0,(hi.z-lo.z)*scale*.5)
            space.region_3d.view_rotation=Vector((.36,-1,-.32)).to_track_quat("-Z","Y")
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCES/(name+".blend")),compress=True)


def bake(name):
    bpy.ops.wm.open_mainfile(filepath=str(SOURCES/(name+".blend")),load_ui=False)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
    bpy.ops.object.join()
    bpy.context.view_layer.objects.active.name=name
    mesh=bpy.context.view_layer.objects.active.data
    mesh.calc_loop_triangles()
    assert len(mesh.loop_triangles)<5000,(name,len(mesh.loop_triangles))
    folder=OUT/(".bake-"+uuid4().hex)
    source=folder/"props"/(name+".glb")
    source.parent.mkdir(parents=True)
    try:
        bpy.ops.export_scene.gltf(filepath=str(source),export_format="GLB",export_yup=True,
                                  use_selection=True,export_vertex_color="ACTIVE")
        baker.SIZES["props"]=256
        baker.paint(source,OUT/source.name,folder)
    finally:
        source.unlink(missing_ok=True)
        source.parent.rmdir()
        for file in folder.iterdir():
            file.unlink()
        folder.rmdir()


def preview(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(OUT/(name+".glb")))
    points=[ob.matrix_world@v.co for ob in bpy.context.scene.objects if ob.type=="MESH" for v in ob.data.vertices]
    angle={"ZoneGate":(.24,1,.19),"SnowGlobe":(.20,1,.18),"LavaLamp":(.20,1,.15),
           "Cloud":(.16,1,.15),"FlowerPinwheel":(.16,1,.18),"CardboardAcacia":(.27,1,.24)}
    direction=Vector(angle.get(name,(-.53,1,.42))).normalized()
    rotation=(-direction).to_track_quat("-Z","Y")
    view=[rotation.inverted()@p for p in points]
    lo,hi=[Vector([fn(v[i] for v in view) for i in range(3)]) for fn in (min,max)]
    center=rotation@((lo+hi)/2)
    span=max(hi.x-lo.x,hi.y-lo.y)*1.16
    kitlib.render_rig(center.z)
    scene=bpy.context.scene
    for ob in scene.objects:
        if ob.type=="LIGHT":
            v=Vector((ob.location.x,-ob.location.y,ob.location.z))*span/5.3
            ob.location=center+v
            ob.rotation_euler=(-v).to_track_quat("-Z","Y").to_euler()
            ob.data.energy*=.69*(span/5.3)**2
            ob.data.size*=span/5.3
    cam=scene.camera
    cam.location=center+direction*span*2.5
    cam.rotation_euler=rotation.to_euler()
    cam.data.clip_end=span*6
    cam.data.ortho_scale=span
    scene.render.resolution_x=scene.render.resolution_y=480
    scene.render.resolution_percentage=100
    scene.render.image_settings.color_mode="RGBA"
    scene.cycles.samples=12
    scene.view_settings.exposure=-.45
    scene.render.filepath=str(OUT/(name+".png"))
    bpy.ops.render.render(write_still=True)


def main():
    for directory in (OUT,SOURCES):
        directory.mkdir(exist_ok=True,parents=True)
    names=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else MODELS
    for name in names:
        if not (SOURCES/(name+".blend")).exists():
            make_source(name)
        if not (OUT/(name+".glb")).exists():
            bake(name)
        if not (OUT/(name+".png")).exists():
            preview(name)
        print("READY",name,flush=True)


if __name__=="__main__":
    main()



