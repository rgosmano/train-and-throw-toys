"""Render Job K's box-built landmark concepts. Pass optional zone numbers after --."""
import math
import random
import re
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
from kitlib import box, frame_from

OUT = ROOT / "art/concepts/landmarks"
ZONE_TEXT = (ROOT / "tools/studio/build_world.luau").read_text(encoding="utf8").split("local ZONE_PIX = {")[1].split("\n}")[0]
ZONES = [re.findall(r"C\((\d+), (\d+), (\d+)\)", line) for line in ZONE_TEXT.splitlines() if "dirt =" in line]
CONFIG = (ROOT / "src/shared/Config.luau").read_text(encoding="utf8").split("Config.Zones = {")[1].split("\n}")[0]
NAMES = re.findall(r'name = "([^"]+)"', CONFIG)
SKIES = re.findall(r'sky = Color3.fromRGB\((\d+), (\d+), (\d+)\)', CONFIG)

def hexrgb(rgb):
    return "".join(f"{int(channel):02x}" for channel in rgb)

def linear(hex_color):
    rgb = [int(hex_color[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple(v / 12.92 if v < 0.04045 else ((v + .055) / 1.055) ** 2.4 for v in rgb) + (1,)

def material(color):
    if color not in meshes:
        meshes[color] = bmesh.new()
    return meshes[color]

def block(x, y, z, w, d, h, color, rotation=None):
    """Box centred in plan with its bottom at z. Group by flat material."""
    # Intersecting solids of different colours need unambiguous visible faces.
    # Sub-pixel offsets keep stacked or crossing coplanar faces from shading black.
    x += surface_rng.uniform(-.012,.012)
    y += surface_rng.uniform(-.012,.012)
    z += surface_rng.uniform(-.012,.012)
    bm = material(color)
    if rotation is None:
        box(bm, (x, y, z+h/2), (w,d,h), bevel=0)
        return
    matrix = Euler(tuple(math.radians(a) for a in rotation)).to_matrix()
    verts = bmesh.ops.create_cube(bm, size=1)["verts"]
    for v in verts:
        v.co = Vector((x,y,z+h/2)) + matrix @ Vector((v.co.x*w,v.co.y*d,v.co.z*h))

def beam(a, b, w, d, color):
    a, b = Vector(a), Vector(b)
    offset = Vector([surface_rng.uniform(-.012,.012) for _ in range(3)])
    a += offset
    b += offset
    u,v,t = frame_from(b-a)
    verts = bmesh.ops.create_cube(material(color), size=1)["verts"]
    for p in verts:
        x,y,z = p.co
        p.co = (a+b)/2 + x*w*u + y*d*v + z*(b-a).length*t

def stack(x,y,z,layers):
    for w,d,h,c in layers:
        block(x,y,z,w,d,h,c)
        z += h

def patch(i):
    dirt = [hexrgb(c) for c in ZONES[i-1][:3]]
    tops = [hexrgb(c) for c in ZONES[i-1][3:6]]
    for ix in range(-5,6):
        for iy in range(-4,5):
            if abs(ix)+abs(iy)>7 or (ix,iy) in [(-5,2),(4,-3)]:
                continue
            bottom = -rng.choice([7,7,8,9])
            x, y = ix*5, iy*5
            block(x,y,bottom,5,5,-2-bottom,rng.choices(dirt,[7,2,1])[0])
            block(x,y,-2,5,5,2,rng.choices(tops,[14,2,1])[0])

def gable(x,y,z,width,depth,body,roof,trim):
    half = int(width/2)
    for j in range(half//2):
        span = width-4*j
        block(x,y,z+2*j,span,depth,2,body)
        for side in (-1,1):
            xx = x + side*(span/2-.3)
            block(xx,y,z+2*j+.08,3,depth+2,2,roof)
            block(xx,y-depth/2-1,z+2*j,3,1.2,2,trim)
    block(x,y,z+2*(half//2),4,depth+3,2,trim)

def flowers(x,y,c):
    for dx,dy,h in [(-1,1,2.4),(1.5,0,3.3),(0,-1.8,2)]:
        block(x+dx,y+dy,0,.8,.8,h,"398149")
        block(x+dx,y+dy,h,2,2,1.4,c)

def meadow():
    x,y=-8,-1
    block(x,y,0,24,22,19,"cd4037")
    for xx in (-19,3):
        for yy in (-11,9):
            block(xx,yy,0,2.3,2.3,19,"faeac9")
    for yy in (-8,-4,0,4,8):
        block(4.1,yy,1,1,1,17,"de5143")
    for xx in (-16,-12,-8,-4,0):
        block(xx,-12,0,1,1,18,"e5523f")
    block(x,-12.7,0,13,1.5,14,"fff0cf")
    block(x,-13.6,0,10.6,1,12.4,"ad332f")
    for sign in (-1,1):
        beam((x-4.8,-14.3,6.4-sign*5.3),(x+4.8,-14.3,6.4+sign*5.3),1.3,1,"fff3d7")
    gable(x,y,19,24,22,"c83a35","374958","fff3d7")
    block(x,-12.8,20,6,1,5,"fff1ce")
    block(x,-13.5,21,3.5,.6,3,"36485a")
    for sy in (-6,3):
        block(4.6,sy,8,1,5,6,"fae8bd")
        block(5.2,sy,9,.7,3.4,3.8,"39616a")
    # A four-legged timber windmill with four broad paddle sails.
    x,y=13,7
    for s in (-1,1):
        for q in (-1,1):
            beam((x+s*5.5,y+q*4.5,0),(x+s*2,y+q*2,39),2,2,"946444")
    for z,w in [(10,10),(22,8),(34,7)]:
        block(x,y,z,w,8,1.8,"d09b61")
    for a,b in [(9,21),(22,34)]:
        beam((x-4,y-3.2,a),(x+3.7,y-3.2,b),1.3,1.3,"a57948")
    block(x,y,38,7,7,5,"b83e38")
    for deg in (32,122,212,302):
        ang=math.radians(deg)
        def sail(r,t):
            return (x+r*math.cos(ang)-t*math.sin(ang),y-5,41+r*math.sin(ang)+t*math.cos(ang))
        beam(sail(0,0),sail(14,0),1.4,1.4,"7c5239")
        beam(sail(6,1.4),sail(15.5,1.4),4.5,1.6,"fff1ce")
        beam(sail(13.4,1.4),sail(15.5,1.4),4.6,1.7,"eab46d")
    block(x,y-6,39,4,2.5,4,"ffc45f")
    flowers(-17,-16,"ff91b6"); flowers(13,-9,"ffe176")

def leafy(x,y,z,w,d,h,palette):
    block(x,y,z,w,d,h,palette[0])
    block(x-w*.26,y-1,z+2,w*.66,d+3,h,palette[1])
    block(x+w*.18,y+1,z+h,w*.65,d*.75,3,palette[2])

def woods():
    bark,wood="69482d","94643a"
    for x,y,w,d,h in [(-14,2,7,16,35),(0,2,7,16,38),(-7,7,12,8,40),(-7,0,18,10,12)]:
        block(x,y,27 if h==12 else 0,w,d,h,bark)
    for x in (-14,0):
        block(x,-7,0,6,4,15,wood)
        block(x+(-3 if x<0 else 3),-6,0,5,7,5,wood)
    for x,y,h in [(-17,-4,23),(-14,-8,11),(2,-4,24),(4,2,18),(3,7,21)]:
        block(x,y,0,2.3,3.5,h,"795334")
    for x,y,dx,dy in [(-14,-5,-6,-4),(1,-5,5,-5),(2,5,6,2)]:
        beam((x,y,6),(x+dx,y+dy,1.2),3,3,"835837")
    block(-7,-6,20,12,3,8,wood)
    for x,y,z,dx in [(-14,4,27,-12),(-2,7,31,11),(-7,7,36,0)]:
        beam((x,y,z),(x+dx,y+2,z+13),5,5,bark)
    leaves=("277c43","35964c","56a64a")
    for p in [(-19,5,39,20,15,7),(3,10,41,18,17,7),(-7,9,47,26,19,7),(-14,8,51,15,13,5)]:
        leafy(*p,leaves)
    leafy(-20,0,37,11,8,4,("327b40","449949","59a348"))
    leafy(5,9,44,12,11,5,("327b40","449949","59a348"))
    block(-6,-7,23,19,13,2.5,"be9053")
    block(-7,-5,25.5,13,9,8,"d5a462")
    block(-6,-9.8,25.5,4,1,6.5,"4c392d")
    for x in (-12,-2): block(x,-9.8,28,2,1.1,3,"!ffc157")
    gable(-7,-5,33,14,11,"ae784d","9f4839","cb6947")
    # The bridge dips between the house platform and its stand of posts.
    for x in (14,20):
        for y in (-9,-2):
            block(x,y,0,2.3,2.3,24,wood)
    block(17,-5.5,22,9,10,2,"ba864b")
    for side in (-1,1):
        last=None
        for j in range(8):
            x=3+j*1.6
            z=23-2.8*math.sin(j/7*math.pi)
            if side==1: block(x,-6,z,1.45,6.6,1.2,"d5a063")
            y=-6+side*3
            if j%2==0 or j==7: block(x,y,z, .75,.75,4.8,"9f7449")
            p=(x,y,z+4.6)
            if last: beam(last,p,.75,.75,"e8bd79")
            last=p
    for x,y,z in [(-15,-12,25),(16,-10,27),(0,-11,24)]:
        block(x,y,z,2,2,1,bark)
        block(x,y,z+1,2.6,2.6,3.2,"!ffbb4b")
        block(x,y,z+4.2,3,3,1,bark)
        beam((x,y,z+5),(x,y+4,z+5),1,1,bark)
    for x,y in [(-19,-10),(8,-11),(10,-14)]:
        stack(x,y,0,[(1.8,1.8,2,"f6dcb8"),(4,4,1.6,"e7514d"),(2.5,2.5,1,"ed6455")])

def savanna():
    sand=["b65c38","ce7545","e59a57","c36c40","eda765","c5784a","f2bd76"]
    # Paired, uneven buttresses converge above a true arch opening.
    for side,x in [(-1,-15),(1,8)]:
        for j,(w,h,off) in enumerate([(16,6,0),(13,6,0),(10,5,1),(10,5,1),(12,5,.5),(14,5,-1),(17,4,-2)]):
            z=[0,6,12,17,22,27,32][j]
            block(x+side*off,3+j%2,z,w,15-(j%3),h,sand[j])
    block(-3,4,33,10,10,4,"d6874f")
    block(-3,4,36,33,13,3,"d6874f")
    block(-8,4,39,23,14,2.5,"f1b368")
    block(-12,4,41.5,12,10,2.5,"e4a357")
    for xx,yy,zz,ww,dd,hh,cc in [
        (-18,-2,3,9,9,9,"c46f43"),(-17,-3,12,5,8,8,"d58a50"),(-17,-3,19,5,7,7,"c27343"),
        (-18,-3,27,7,6,4,"d2854d"),(-14,-3,31,9,5,4,"e7a460"),
        (11,-2,2,10,6,7,"b26440"),(10,-3,9,7,6,6,"c47b49"),(10,-3,16,5,7,4,"ce8854"),
        (8,-2,27,9,5,3,"e1a366")]:
        block(xx,yy,zz,ww,dd,hh,cc)
    for x,y,z,w in [(-19,0,0,8),(-17,-4,5,6),(11,8,0,8),(9,9,16,7)]:
        block(x,y,z,w,8,7,"cd8150")
    for x,y,w,d in [(-5,-8,21,11),(-3,-5,27,7),(-4,-13,13,5)]:
        block(x,y,.05,w,d,.7,"48b9b8")
    for x,y in [(-9,-8),(0,-11),(-4,-14)]: block(x,y,.8,4,.8,.4,"96e3d2")
    x,y=18,1
    beam((x,y,0),(x-1,y,17),3,3,"915e3c")
    for dx,dy,h in [(-7,0,25),(6,0,26),(1,3,30)]:
        beam((x-1,y,15),(x+dx,y+dy,h),2.5,2.5,"915e3c")
        leafy(x+dx,y+dy,h,13,10,3,("889f39","a2b544","b4c452"))
    for x,y in [(-17,-10),(13,-8),(3,-16)]:
        for j in (-1,0,1): block(x+j*1.2,y,0,1,1.4,3-abs(j),"c49438")

def ice():
    pale,blue,deep,snow="aceaff","71cbed","429dc6","f4fbff"
    for x,h in [(-13,29),(4,36)]:
        stack(x,4,0,[(13,13,3,deep),(11,11,h-8,blue),(12,12,2,pale),(11,11,3,blue),
                     (14,14,2,snow),(12,12,3,deep),(9,9,4,blue),(6,6,4,pale),(3,3,5,"c6f6ff")])
        for dx in (-4.5,4.5): block(x+dx,-1.7,3,1.6,1.4,h-4,pale)
        block(x,-1.8,h-8,3.3,1,5,"357ea9")
        block(x,-2.4,h-3,4.6,1,1.2,snow)
    block(-4,4,12,14,8,8,blue)
    block(-4,4,20,15,9,2,snow)
    for x in (-9,-4,1): block(x,0,22,2.5,3,3,pale)
    for x in (-8,0): block(x,-1,0,3,5,14,pale)
    block(-4,-1,13,11,5,3,pale)
    # Igloo brick courses follow successively smaller square-grid circles.
    cx,cy=16,-8
    for j,(radius,height) in enumerate([(8,3),(7.4,3),(6,2.5),(4,2)]):
        for ix in range(-3,4):
            for iy in range(-3,4):
                if math.hypot(ix*2.5,iy*2.5)<radius:
                    block(cx+ix*2.5,cy+iy*2.5,[0,3,6,8.5][j],2.5,2.5,height,"e1f1f8" if (ix+iy+j)%5 else "c6e0ed")
    for xx in (cx-3.5,cx+3.5): block(xx,cy-7.5,0,2,6,4,"d4eaf5")
    block(cx,cy-7.5,4,9,6,2.5,snow)
    block(cx,cy-9.8,0,4.8,1,4,"456a86")
    for xx in (-18,-14,-10):
        block(xx,-5,0,4,2.7,6,"97daee")
        block(xx,-5,6,2.2,2.8,2.4,pale)
    for x,y,h in [(-20,-5,7),(-17,-8,4),(10,12,9)]: stack(x,y,0,[(3,3,h,blue),(1.6,1.6,2,pale)])

def magma():
    basalt=["433845","594450","4b3b48","664953","4c3941","65434b","49353f"]
    widths=[45,40,36,30,25,20,16]
    channel=[-1,1,1,3,1,1,-1,-1]
    path=[-5,-6,-4,-4,-1,-1,1,1]
    for j,w in enumerate(widths):
        d=w*.78
        z=j*5
        block(-1,2,z,w,d,5,basalt[j])
        # Offset secondary ledges break up the regular stair profile.
        block(-1-w*.29,2-d*.36,z,w*.4,d*.45,4,basalt[j])
        for side in (-1,1):
            for band,frac in enumerate((-.26,.03,.30)):
                if side==1 and abs(2+d*frac-path[j]) < 7:
                    continue
                breadth=(6-j*.35)*(1+.21*math.sin(j+band*2))
                block(-1+side*(w/2-.4),2+d*frac,z-.5,breadth,5+j%3,4+(band+j)%3,
                      ["51404c","624955","493a48"][(band+j)%3])
        if j<6:
            block(-1+w*.20,2+d/2,z,7,5,5.5,basalt[(j+2)%7])
            block(-1-w*.28,2-d/2-.2,z,4.6,4,3.4,["78514f","5e4650"][j%2])
        # One channel meanders across the front; the other rounds the east flank.
        x,next_x=channel[j:j+2]
        edge=2-d/2
        block(x,edge-.25,z,4,1.0,5.15,"!ff7322")
        block((x+next_x)/2,edge+1.2,z+4.96,4+abs(next_x-x),3.9,.4,"!ff9e2a")
        yy,next_y=path[j:j+2]
        side=w/2-1
        block(side+.15,yy,z,1,4,5.15,"!ff8526")
        block(side-1.3,(yy+next_y)/2,z+4.96,4.3,4+abs(next_y-yy),.4,"!ffb232")
    block(-1,2,35,13,10,.8,"!ffb237")
    for x,y,w,d in [(-8,2,3,12),(6,6,3,5),(-1,8,14,3)]:
        block(x,y,35,w,d,2.8,"563b45")
    for x,y,z,w,d,h,c in [(-1,3,37,5,5,6,"89727b"),(1,3,42,7,7,5,"a18a8a"),
            (-1,4,46,8,8,5,"a38d94"),(0,4,49,12,9,5,"a48e97"),(5,5,52,10,8,5,"bba4a5"),
            (9,5,55,7,7,4,"c7b1ae"),(13,4,58,4,4,3,"d1beb6")]:
        block(x,y,z,w,d,h,c)
    for x,y,z,w,h,c in [(-3,3,46,5,4,"ac959b"),(3,3,48,6,6,"aa9399"),
                          (4,6,53,8,6,"bfa6aa"),(9,4,56,6,5,"c7b0b1"),
                          (16,5,61,2.8,2.8,"cfb9b7")]:
        block(x,y,z,w,w*.85,h,c)
    for x,y,h in [(-18,-8,8),(16,9,10),(19,6,6)]:
        stack(x,y,0,[(4,5,h,"473341"),(2.6,3,2,"694652")])
    block(-1,-16,.3,6,5,.4,"!ff9b28")

def lagoon():
    x,y=-11,5
    for xx,yy,w,d in [(8,-5,33,14),(9,-12,27,6),(18,0,12,11)]:
        block(xx,yy,.05,w,d,.65,"f2d59e")
    block(10,-16,.08,19,3,.5,"77cfd0")
    block(13,-16,.64,5,.8,.4,"c2eeee")
    for dx,dy,z,w,d,h in [(-2,-1,0,19,15,4),(3,2,3,12,11,4),(-7,-4,0,8,8,5),(5,-5,0,7,6,4)]:
        block(x+dx,y+dy,z,w,d,h,"77959b" if dx<0 else "8fa4a0")
    stack(x,y,6,[(14,14,3,"d4d3b8"),(12,12,7,"fff0d1"),(11,11,7,"e9685b"),
                  (10,10,7,"fff0d1"),(9,9,7,"e9685b"),(8,8,5,"fff0d1"),(13,13,2,"385361")])
    block(x,y,44,7,7,5,"!ffd57a")
    for dx in (-3.9,3.9):
        for dy in (-3.9,3.9): block(x+dx,y+dy,44,1.1,1.1,5.6,"345262")
    for dx in (-5.8,5.8):
        for dy in (-5.8,5.8): block(x+dx,y+dy,44,.8,.8,2.4,"44616b")
        block(x+dx,y,46,.75,12.2,.65,"44616b")
    for dy in (-5.8,5.8): block(x,y+dy,46,12.2,.75,.65,"44616b")
    stack(x,y,49.5,[(12,12,1.5,"384f5e"),(9,9,2,"c8534c"),(5,5,2,"e66a53"),(2,2,3,"e9ad62")])
    for z in (18,31): block(x,y-5.5,z,2.5,1.3,3.5,"36596c")
    # Wreck: stepped ends, open hold, exposed gunwales and raised stern.
    x,y=9,-6
    for j,(length,width) in enumerate([(17,3),(22,5),(25,7),(29,9),(33,11)]):
        z=1+2*j
        for s in (-1,1):
            block(x,y+s*width/2,z,length-6,1.6,2.2,["754936","935c3c","ab7147","754936","d29959"][j])
            for t in (-1,1):
                block(x+t*(length/2-1.7),y+s*(width/2-1.3),z,3.8,2,2.2,"976342")
        for t in (-1,1): block(x+t*length/2,y,z,2, max(2,width-4),2.2,"ab7651")
    block(x,y,2,20,6,1,"aa764b")
    block(x-11,y,11,7,9,2,"bc884e")
    for xx in (x-13,x-9): block(xx,y-4,12.5,1.4,1.4,2.5,"e0a960")
    beam((x+14,y,10),(x+19,y,15),1.6,1.6,"905c3a")
    block(x-2,y,2,2,2,21,"885c3f")
    block(x-2,y,19,11,1.5,1.5,"885c3f")
    for dx,h in [(-3.5,5),(-1,4),(1.5,2.6)]:
        block(x-2+dx,y-.65,19-h,2.5,1,h,"f3d4a0")
    block(x+1,y,20.5,5,.9,2.5,"c54f47")
    for xx in (-12,-6,0): block(x+xx+7,y-5.75,7.4,2,.7,1.7,"443d3c")
    for xx,yy in [(17,7),(-19,-8)]:
        for dx,h in [(-2,3),(0,6),(2,4)]: block(xx+dx,yy,0,2,2,h,"ff918d")

def jungle():
    stone=["79896b","849273","879878","95a280","a7aa82"]
    for j,w in enumerate((42,35,28,21,15)):
        z=j*5
        block(0,2,z,w,w*.78,4,stone[j])
        block(0,2,z+4,w+1,w*.78+1,1.4,"687e62")
        for side in (-1,1):
            block(side*(w/2-2),2-w*.39,z+2,4,1.2,2,"a2ab84")
    # Stairs climb the south face to an actual columned sanctuary.
    for k in range(13):
        y=-18+k*1.3
        block(0,y,0,8,1.6,(k+1)*1.97,"b7af83" if k%3 else "c9ba8d")
        for s in (-1,1): block(s*5,y,0,1.7,1.6,(k+1)*1.97+1.2,"73876b")
    for x in (-5,5):
        for y in (-1,6): stack(x,y,25,[(3.5,3.5,2,"a1a47c"),(2.8,2.8,7,"819376"),(4,4,2,"b5af80")])
    stack(0,2.5,36,[(17,13,2,"8b9d78"),(14,10,2,"acb78b"),(10,7,2,"698964"),(5,5,3,"d5b567")])
    for x,y,z in [(-10,-14,5),(10,-14,5),(-6,-1,35),(6,-1,35)]:
        stack(x,y,z,[(2.5,2.5,2,"574b3d"),(3.6,3.6,1.4,"805b38"),(2.8,2.8,3,"!ff912d"),(1.4,1.4,2,"!ffcf48")])
    for tier,x in [(0,-16),(1,12),(2,-9),(3,6)]:
        w=(42,35,28,21)[tier]
        y=2-w*.39-.7
        for dx,dz,length in [(0,0,4),(2,1,3),(-2,3,2)]:
            block(x+dx,y,5*tier+dz,2.2,1.5,length,"398245" if dx else "4c9d4b")
    for side in (-1,1):
        for j in range(7):
            y=3+j*.92
            z=17.7-j*1.85
            xx=side*(12+1.4*j)
            block(xx,y,z,2.1,1.6,3.5,"368646")
            block(xx+side,y+1,z+1,2.6,3,1.3,"65a653")
    for x,y in [(-19,-8),(18,6),(14,-13)]:
        for dx,h in [(-2,3),(0,5),(2,3)]: block(x+dx,y,0,2,3,h,"398847")

def pointed(x,y,z,w,c,tip):
    for j in range(4):
        n=w*(1-j*.22)
        block(x,y,z+j*2.5,n,n,2.5,c if j<3 else tip)

def cloud():
    # A detached island and visible air gap behind the falls.
    for x,y,z,w,d,h,c in [(0,2,12,19,14,4,"d5c8ed"),(0,2,16,30,21,5,"ece3fb"),
            (0,2,20,39,24,4,"fff6ff"),(-15,2,17,11,14,5,"f3edff"),(14,1,18,12,13,6,"f7efff"),
            (-6,-8,18,13,9,6,"fff8ff"),(6,7,19,17,11,6,"e9dcfb"),(0,2,24,32,19,1.8,"ffd1ed")]:
        block(x,y,z,w,d,h,c)
    for x,y,z,w,d,h in [(-13,-5,16,9,8,5),(-17,-2,18,8,9,5),(-12,-7,21,8,8,5),
                          (12,-6,17,10,7,6),(16,-3,20,8,8,6),(12,-5,23,7,7,4),(1,6,13,9,8,4)]:
        block(x,y,z,w,d,h,"f3eaff" if z<20 else "fff5ff")
    block(-2,-3,25.8,7,15,.6,"78dce7")
    for x,w,z in [(-4.7,2.1,3),(-2.3,2.6,.6),(.3,2.3,5)]:
        block(x,-10.4,z,w,2.6,26-z,"85e6f4" if x<0 else "5cc8e6")
    block(-2,-12,.4,11,7,1,"91e1ef")
    for x,y in [(-7,-13),(2,-14),(-4,-10)]: block(x,y,1.4,3,3,2,"e0faff")
    block(-1,4,25.8,19,10,15,"f4e9ff")
    block(-1,4,39.8,21,12,2,"a496ce")
    for x,h,w in [(-12,10,6),(9,14,7),(-2,23,8)]:
        y=5 if x==-2 else 2
        stack(x,y,25.8,[(w,w,h,"ede6fe"),(w+2,w+2,2,"c6b2ec")])
        pointed(x,y,27.8+h,w+3,"9d88d7","ffe399")
        block(x,y,37.8+h,1,1,4,"caa163")
        block(x+1.5,y,40+h,3,1,1.7,"ffe080")
        block(x,y-w/2-.15,26+h*.4,2,1,4,"8084bf")
    for x in (-7,5): block(x,-1.4,31,2.5,1.1,5,"a49bcf")
    block(-1,-1.7,26,5,1.4,8,"9b84bd")
    block(-1,-1.8,34,3,1.4,2,"9b84bd")

def bamboo():
    # Four separately legible roofs with rising corner brackets.
    x,y=-4,4
    block(x,y,0,26,23,3,"a89a79")
    for j,w in enumerate([25,21,17,13]):
        z=3+11*j
        width=w-7
        block(x,y,z,width,width*.82,6.4,"ebd19a")
        for dx in (-1,1):
            for dy in (-1,1): block(x+dx*width/2,y+dy*width*.41,z,2,2,7,"ac4035")
        for f in (-.24,0,.24): block(x+w*f,y-width*.41-.3,z,1.3,1,6.5,"a64b38")
        for k in range(3):
            span=w-k*4
            block(x,y,z+6.5+k*1.5,span,span*.85,1.6,["27716d","388c80","499c82"][k])
        for sx in (-1,1):
            for sy in (-1,1):
                block(x+sx*(w/2-1),y+sy*(w*.425-1),z+7.6,3,3,1.8,"327b70")
                block(x+sx*w/2,y+sy*w*.425,z+9,1.7,1.7,1.7,"efb766")
    stack(x,y,47,[(4,4,2,"a9483a"),(2,2,3,"e3ae5b")])
    block(9,-11,.05,11,18,.55,"75c6b8")
    block(9,-18,.64,4,1,.4,"b6e6d7")
    for x0 in range(-2,22,2):
        h=2+4*(1-((x0-9)/11)**2)
        block(x0,-11,h-1.4,2.1,7,1.5,"ad4238")
        if x0 in (-2,0,18,20): block(x0,-11,0,2.1,7,h,"ad4238")
        block(x0,-11,h,2.1,8,1.2,"e16b4e")
        for yy in (-14.5,-7.5):
            block(x0,yy,h+3,2.3,1.1,1.2,"d54f40")
            if x0%4==2: block(x0,yy,h,1.1,1.1,4.8,"bb4236")
    for x0,y0,h in [(16,8,21),(20,7,16),(15,11,24),(-18,-3,12),(-20,0,16)]:
        for z in range(0,h,5):
            block(x0,y0,z,1.8,1.8,4.3,"78af50")
            block(x0,y0,z+4.3,2.3,2.3,.7,"a7c66b")
        for side in (-1,1): beam((x0,y0,h-3),(x0+3*side,y0,h),1.3,1.6,"579247")
    flowers(-14,-11,"ffa5c8")

def crystal():
    # Split geode shell with an exposed concentric mineral lining.
    # Trace an irregular open crescent in elevation, leaving space for the spray.
    outline=[(-19,7),(-18,16),(-16,26),(-13,34),(-8,39),(-3,42),(2,43),
             (12,36),(16,31),(19,24),(20,16),(18,9)]
    for j,(x,z) in enumerate(outline):
        block(x,6,z-6,8,10,10,["59496f","655678","4d4568"][j%3])
        block(x*.91,1,z*.91-4,6.8,3.6,6.8,"9384b2")
        block(x*.84,-1,z*.84-2,5.3,2.8,5.3,"d5b3eb")
        block(x*.78,-2,z*.78-1,4,2.2,4,"9858be")
    for j,(w,d) in enumerate([(33,19),(38,20),(32,17)]):
        block(0,0,j*3,w,d,3.3,["605475","817099","b68cd1"][j])
    def prism(a,b,w,color,light):
        a,b=Vector(a),Vector(b)
        vec=b-a
        beam(a,a+vec*.70,w,w,color)
        beam(a+vec*.70,a+vec*.85,w*.72,w*.72,color)
        beam(a+vec*.85,b,w*.43,w*.43,light)
        beam(a+vec*.13+Vector((0,-w*.48,0)),a+vec*.62+Vector((0,-w*.48,0)),w*.18,w*.16,light)
    prism((-4,0,6),(3,1,54),7.5,"!5cbddc","!bcfcff")
    prism((-7,-2,7),(-16,-4,31),6,"!a56ae8","!e7b4ff")
    prism((5,-1,7),(21,-4,36),6.5,"!a37bf0","!ebc5ff")
    prism((4,-4,6),(13,-9,22),5,"!43c9c6","!b6fff1")
    prism((-7,-6,6),(-12,-12,17),4.8,"!ec89d9","!ffd9f3")
    for x,y,h in [(16,-10,6),(-17,-8,7),(19,-9,4)]:
        stack(x,y,0,[(3,3,h,"!96a6e5"),(1.6,1.6,2,"!d6c8ff")])

def moon():
    x,y=4,3
    stack(x,y,0,[(13,13,3,"797e98"),(9,9,4,"454d68"),(10,10,5,"b9c3d3"),
                  (10,10,5,"dd658e"),(10,10,19,"eef0ed"),(9,9,4,"e3e7ee"),
                  (7,7,4,"d45c83"),(5,5,4,"e57ba0"),(3,3,3,"ffc1d6")])
    for side in (-1,1):
        for j in range(3):
            block(x+side*(8.2-j*1.2),y,3+j*4,4.5-j*.5,3,4.2,"ba557a")
            block(x,y+side*(8.2-j*1.2),3+j*4,3,4.5-j*.5,4.2,"cb648a")
    block(x,y,21.5,10.4,10.4,1.3,"b6c1ce")
    block(x,y,51,1.6,1.6,2.5,"ffe4ed")
    block(x,y-5.4,26,5.6,1.2,6,"66758c")
    block(x,y-6.1,27,3.5,.8,3.5,"78cddc")
    for xx in (14,20):
        for yy in (4,10): block(xx,yy,0,1.8,1.8,43,"596581")
    for z in range(2,43,8):
        block(17,7,z,9,9,1.5,"8792aa")
        if z<34:
            beam((14,4,z+1),(20,4,z+9),1.3,1.1,"708098")
            beam((20,4,z+1),(20,10,z+9),1.3,1.1,"708098")
    block(11,7,33,8,3,2,"8998b0")
    block(17,7,43,4,4,2,"!ff88b8")
    # Stepped pressure dome with a wraparound visor band and entrance airlock.
    cx,cy=-12,-5
    for z,r,h,col in [(0,10,2,"80899f"),(2,10,4,"dbe1ee"),(6,9,3,"72b4c7"),
                      (9,8,3,"e0e6f2"),(12,6,2.5,"edf1f2"),(14.5,3.5,1.5,"f2f2ee")]:
        block(cx,cy,z,2*r,r*1.3,h,col)
        block(cx,cy,z+.015,r*1.35,r*1.85,h,col)
    block(cx+1,cy-8,0,8,6,7,"aeb9d0")
    block(cx+1,cy-11,0,5,1.2,5.2,"515e7c")
    block(cx+1,cy-11.6,5.2,3,1,1,"!f9ce7a")
    # The dish face is a tilted, stepped bowl of square panels with a feed horn.
    cx,cy=-17,8
    block(cx,cy,0,6,6,2,"7c87a2")
    beam((cx,cy,2),(cx+1,cy,20),2.4,2.4,"808ba6")
    centre=Vector((cx,cy,20))
    normal=Vector((-.47,-.54,.70)).normalized()
    u,v,_=frame_from(normal)
    for i in range(-3,4):
        for j in range(-3,4):
            r=math.hypot(i,j)
            if r>3.25: continue
            p=centre+i*2*u+j*2*v+normal*(r/3.25)**2*3
            verts=bmesh.ops.create_cube(material("e4e9f3" if r>2.2 else "aab7d2"),size=1)["verts"]
            for q in verts:
                xx,yy,zz=q.co
                q.co=p+2.05*xx*u+2.05*yy*v+1.3*zz*normal
    beam(centre,centre+normal*7,1,1,"66748d")
    beam(centre+normal*7,centre+normal*9,2.2,2.2,"!ff91c2")

BUILDERS=[meadow,woods,savanna,ice,magma,lagoon,jungle,cloud,bamboo,crystal,moon]

def render(i):
    global meshes, rng, surface_rng
    bpy.ops.wm.read_factory_settings(use_empty=True)
    meshes={}
    rng=random.Random(1900+i)
    surface_rng=random.Random(900+i)
    patch(i)
    BUILDERS[i-1]()
    scene=bpy.context.scene
    camera_dir=Vector((.49,-1,.53)).normalized()
    orient=(-camera_dir).to_track_quat("-Z","Y")
    right,up=orient @ Vector((1,0,0)),orient @ Vector((0,1,0))
    bounds=[]
    for color,bm in meshes.items():
        bounds.extend((v.co.dot(right),v.co.dot(up),v.co.z) for v in bm.verts)
        mesh=bpy.data.meshes.new(color)
        bm.to_mesh(mesh)
        bm.free()
        obj=bpy.data.objects.new(color,mesh)
        scene.collection.objects.link(obj)
        mat=bpy.data.materials.new(color)
        mat.use_nodes=True
        shader=mat.node_tree.nodes.get("Principled BSDF")
        rgb=linear(color.lstrip("!"))
        shader.inputs["Base Color"].default_value=rgb
        shader.inputs["Roughness"].default_value=.95
        shader.inputs["Specular IOR Level"].default_value=.08
        if color.startswith("!"):
            shader.inputs["Emission Color"].default_value=rgb
            shader.inputs["Emission Strength"].default_value=.35
        mesh.materials.append(mat)
    u,v,z=zip(*bounds)
    target=right*((min(u)+max(u))/2)+up*((min(v)+max(v))/2)
    camera=bpy.data.cameras.new("Throw-side orthographic")
    obj=bpy.data.objects.new("Camera",camera)
    scene.collection.objects.link(obj)
    obj.location=target+camera_dir*160
    obj.rotation_euler=orient.to_euler()
    scene.camera=obj
    camera.type="ORTHO"
    camera.clip_end=300
    camera.ortho_scale=max(max(u)-min(u),max(v)-min(v))*1.115
    world=bpy.data.worlds.new("Studio")
    scene.world=world
    world.use_nodes=True
    nodes=world.node_tree.nodes
    links=world.node_tree.links
    ambient=nodes.get("Background")
    ambient.inputs[0].default_value=(.83,.90,1,1)
    ambient.inputs[1].default_value=.78
    backdrop=nodes.new("ShaderNodeBackground")
    # Muted zone sky keeps the ground colour distinct even at thumbnail size.
    tint=.22 if i not in (4,8,11) else .45
    bg=tuple(round(int(a)*tint+b*(1-tint)) for a,b in zip(SKIES[i-1],(222,226,224)))
    if i==4: bg=(166,192,212)
    if i==8: bg=(191,181,212)
    backdrop.inputs[0].default_value=linear(hexrgb(bg))
    mixer=nodes.new("ShaderNodeMixShader")
    links.new(nodes.new("ShaderNodeLightPath").outputs["Is Camera Ray"],mixer.inputs[0])
    links.new(ambient.outputs[0],mixer.inputs[1])
    links.new(backdrop.outputs[0],mixer.inputs[2])
    links.new(mixer.outputs[0],nodes.get("World Output").inputs[0])
    sun=bpy.data.lights.new("Soft daylight","SUN")
    sun.energy=2.0
    sun.angle=math.radians(18)
    sun_obj=bpy.data.objects.new("Key",sun)
    scene.collection.objects.link(sun_obj)
    sun_obj.rotation_euler=Vector((.60,.46,-1)).to_track_quat("-Z","Y").to_euler()
    scene.render.engine="CYCLES"
    scene.cycles.samples=12
    scene.cycles.use_denoising=True
    scene.cycles.max_bounces=3
    scene.view_settings.view_transform="Standard"
    scene.render.resolution_x=scene.render.resolution_y=1024
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format="PNG"
    scene.render.image_settings.color_mode="RGB"
    OUT.mkdir(parents=True,exist_ok=True)
    scene.render.filepath=str(OUT/f"{i}_{NAMES[i-1].replace(' ','')}.png")
    bpy.ops.render.render(write_still=True)
    print(f"{i} {NAMES[i-1]}: crown {max(z):.1f} studs above plateau",flush=True)

if __name__=="__main__":
    args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    for index in map(int,args or range(1,12)):
        render(index)
