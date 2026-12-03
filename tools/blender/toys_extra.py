"""Six Job H toys. Run headless with -P toys_extra.py [-- ToyId ...]."""
import math
import sys
from pathlib import Path
from uuid import uuid4

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from prop_kit_common import ART, Model, circle
import bake_textures


def comet_bone(m):
    m.rod((-.48,0,0),(.48,0,0),.14,"80C6ED",sides=8)
    for end in (-1,1):
        for side in (-1,1):
            m.oval((end*.48,side*.16,side*.056),(.21,.17,.19),"78DCFF",seg=9,rings=5)
    for x in (-.23,.23):
        m.rod((x-.024,0,0),(x+.024,0,0),.153,"ECFAFF",sides=8)
    m.prism([(-.14,.07),(.14,.06),(.46,.46),(.22,.39),(.36,.58),(.02,.42)],.025,.083,"5184E5")
    m.prism([(-.11,.08),(.07,.10),(.28,.40),(.09,.33)],.083,.095,"A9F7FF")
    m.star((.02,0,.146),(0,0,1),.155,"FFFFFF")


def aurora(m):
    colors=["96FFBE","70EFB5","4BD9BA","47C6D0","69AFEA","9493EE","AD83DA","BE96E6"]
    for i in range(32):
        color=colors[min(7,int((1-math.cos(i*math.tau/32))*4))]
        rings=[]
        for j in (i,i+1):
            a=j*math.tau/32
            rings.append([((.46+.127*math.cos(b))*math.cos(a),(.46+.127*math.cos(b))*math.sin(a),
                           .127*math.sin(b)+.025*math.sin(2*a)) for b in circle(10)])
        # Closed wedge sections meet exactly around the ring.
        bm=m.mesh(color,None)
        lo,hi=[[bm.verts.new(v) for v in row] for row in rings]
        bm.faces.new(lo[::-1])
        bm.faces.new(hi)
        for k in range(10):
            h=(k+1)%10
            bm.faces.new([lo[k],lo[h],hi[h],hi[k]])
    for a in (.28,2.75,4.5):
        m.star((.46*math.cos(a),.46*math.sin(a),.125+.025*math.sin(2*a)),(0,0,1),.089,"F0FFF1")


def starlight(m):
    m.oval((0,0,0),(.50,.50,.50),"F5BF4D",seg=20,rings=9)
    for j in range(2):
        for a in circle(5):
            t=a+j*.57
            normal=Vector((math.cos(t)*.92,math.sin(t)*.92,(-1 if j else 1)*.40)).normalized()
            for radius,offset,col in ((.178,.486,"B47635"),(.148,.507,"FFEB82")):
                m.star(normal*offset,normal,radius,col)
    m.star((0,0,.50),(0,0,1),.109,"FFF4C4")


def bamboo(m):
    center=Vector((0,-.245,0))
    for side in (-1,1):
        end=Vector((side*.64,.25,.016))
        for i in range(3):
            m.rod(center.lerp(end,i/3),center.lerp(end,(i+1)/3),.115-i*.012,
                  ("85B84F","96D25A","B4D86D")[i],sides=9)
            t=(i+1)/3
            m.rod(center.lerp(end,t-.057),center.lerp(end,t),.125-i*.012,"D7EC92",sides=9)
    for a in circle(5):
        m.oval((.098*math.cos(a),-.23+.098*math.sin(a),.123),
               (.085,.084,.046),"FF91AF",seg=8,rings=4)
    m.oval((0,-.23,.155),(.062,.062,.040),"FFE798",seg=8,rings=4)


def prism_orb(m):
    # Staggered latitude rings give a round cut stone. Each triangular facet
    # is a closed wedge with a shared interior point, preserving flat paint.
    colors=("8B74D9","AA8CFF","C1ACFF","87DBF1","ABEFF4","857BDE")
    def vertex(j,k):
        lat=math.pi*j/6-math.pi/2
        a=(k+.5*(j%2))*math.tau/9
        return (.50*math.cos(lat)*math.cos(a),.50*math.cos(lat)*math.sin(a),.50*math.sin(lat))
    for j in range(6):
        for k in range(9):
            a,b,c,d=vertex(j,k),vertex(j,k+1),vertex(j+1,k+1),vertex(j+1,k)
            for t,tri in enumerate(((a,b,d),(b,c,d)) if j%2==0 else ((a,b,c),(a,c,d))):
                if (j==0 and t==0) or (j==5 and t==1):
                    continue
                index=(k+2*j+t)%6
                bm=m.mesh(colors[index],None)
                v=[bm.verts.new(pt) for pt in (*tri,(0,0,0))]
                for face in ((0,1,2),(0,3,1),(1,3,2),(2,3,0)):
                    bm.faces.new([v[q] for q in face])
    normal=Vector((.40,-.72,.57)).normalized()
    m.star(normal*.484,normal,.114,"F1FCFF")


def moon_rocket(m):
    m.lathe((0,0,0),[(.13,.08),(.20,.18),(.225,.47),(.18,.67)],"FFF0F6",sides=16)
    m.lathe((0,0,0),[(.18,.655),(.174,.73),(.12,.89),(.028,1.03)],"FF78E6",sides=16)
    m.lathe((0,0,0),[(.16,.055),(.13,.12),(.16,.19)],"7772A3",sides=12)
    m.rod((0,-.19,.49),(0,-.231,.49),.12,"CA83B8")
    m.rod((0,-.231,.49),(0,-.249,.49),.091,"7ADDE8")
    m.star((.024,-.251,.519),(0,-1,0),.034,"FFF5DD")
    # Two lunar landing skids. The concave inner edge forms the crescent.
    for side in (-1,1):
        outline=[(.14,.15),(.18,.41),(.30,.34),(.36,.39),(.40,.51),
                 (.43,.37),(.41,.23),(.32,.11),(.18,.04)]
        bm=m.mesh("F18FCE",None)
        lo,hi=[[bm.verts.new((side*x,y,z)) for x,z in outline] for y in (-.045,.045)]
        bm.faces.new(lo[::-1])
        bm.faces.new(hi)
        for i in range(len(lo)):
            j=(i+1)%len(lo)
            bm.faces.new((lo[i],lo[j],hi[j],hi[i]))


TOYS={"CometBone":comet_bone,"AuroraRing":aurora,"StarlightBall":starlight,
      "BambooBoomerang":bamboo,"PrismOrb":prism_orb,"MoonRocket":moon_rocket}


def bake_asset(source):
    target=ART/"exports_tex"/source.parent.name/source.name
    temp=target.parent/(".jobH-"+uuid4().hex)
    temp.mkdir()
    try:
        bake_textures.paint(source,target,temp)
    finally:
        for file in temp.iterdir():
            file.unlink()
        temp.rmdir()


def main():
    assert bpy.app.background
    ids=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else list(TOYS)
    for name in ids:
        model=Model(name)
        TOYS[name](model)
        tris=sum(len(face.verts)-2 for colors in model.parts.values() for bm in colors.values() for face in bm.faces)
        assert tris<1500,(name,tris)
        direction=(.33,-1,1.21) if name in ("AuroraRing","BambooBoomerang","CometBone") else (.46,-1,.48)
        model.finish("toys",direction=direction)
        bake_asset(ART/"exports/toys"/(name+".glb"))
        print("FINISHED",name,tris,flush=True)


if __name__=="__main__":
    main()
