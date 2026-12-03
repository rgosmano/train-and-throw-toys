"""Build the ten hand-sized toy tiers. Run with Blender -b -P."""
import sys
from math import cos, sin, pi
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from prop_kit_common import Model, circle, CREAM, CORAL, GOLD, INK, TEAL


def ball(m):
    m.oval((0,0,0), (.52,.52,.52), CORAL, seg=24, rings=12)
    seam=[]
    for a in circle(48):
        angle=.52*sin(2*a+.50)
        r=.52*cos(angle)
        seam.append((r*cos(a),r*sin(a),.52*sin(angle)))
    m.tube(seam,.026,CREAM,closed=True)
    m.rod((0,-.49,0),(0,-.535,0),.123,"BE4246")
    m.rod((0,-.535,0),(0,-.546,0),.087,"F09C50")
    for a in circle(5):
        x,z=.049*cos(a),.049*sin(a)
        m.rod((x,-.546,z),(x,-.551,z),.014,INK,sides=8)


def bone(m, premium):
    coat = GOLD if premium else "78D9B0"
    m.rod((-.49,0,0),(.49,0,0),.15,coat)
    for end in (-1,1):
        for lobe in (-1,1):
            m.oval((end*.49,lobe*.156,.055*lobe),(.226,.176,.20),coat,seg=10 if premium else 16)
    for x in (-.24,-.12,0,.12,.24):
        m.rod((x-.042,0,0),(x+.042,0,0),.165,INK if premium else "46B897")
    if premium:
        m.oval((0,0,.16),(.135,.105,.075),TEAL,seg=8,rings=4)
        for x in (-.26,.26):
            m.rod((x-.023,0,0),(x+.023,0,0),.18,"FFDD7A")


def rope(m):
    for k,color in enumerate((GOLD,"F58651",CREAM)):
        pts=[]
        for a in circle(96):
            twist=9*a+k*2*pi/3
            pts.append((.46*cos(a)+.052*cos(twist)*cos(a),
                        .30*sin(a)+.052*cos(twist)*sin(a),.052*sin(twist)))
        m.tube(pts,.056,color,sides=6,closed=True)
    m.rod((.40,0,0),(.61,0,0),.14,CORAL)
    for i in (-1,0,1):
        m.rod((.57,i*.045,0),(.79-abs(i)*.045,i*.115,.018*i),.047,CREAM if i==0 else GOLD)


def disc(m, rocket):
    r=.55 if rocket else .68
    m.lathe((0,0,0),[(r*.69,0),(r*.96,.035),(r,.085),(r*.88,.145),(r*.56,.18),(r*.22,.185)],
            "43467D" if rocket else "42BADA")
    m.lathe((0,0,0),[(r*.99,.051),(r*1.007,.068),(r*.994,.089)],GOLD if rocket else "B4F5DB")
    m.lathe((0,0,.183),[(r*.25,0),(r*.21,.044),(r*.13,.059)],TEAL if rocket else CORAL)
    if rocket:
        for a in circle(3):
            def spin(x,y):
                return (x*cos(a)-y*sin(a),x*sin(a)+y*cos(a))
            m.prism([spin(.23,-.10),spin(.49,-.13),spin(.735,-.31),spin(.62,.105),spin(.33,.16)],.07,.185,CORAL)
            m.rod((*spin(.53,-.105),.12),(*spin(.54,-.237),.12),.07,GOLD)


def duck(m):
    m.oval((0,.075,.30),(.42,.45,.29),"F7B940")
    m.oval((0,-.205,.63),(.329,.32,.325),"FFD957")
    m.oval((0,-.483,.56),(.189,.174,.078),"FF874B")
    for s in (-1,1):
        m.oval((s*.215,-.421,.68),(.047,.048,.058),INK)
        m.oval((s*.226,-.455,.699),(.015,.017,.018),CREAM)
        m.oval((s*.343,.08,.31),(.105,.24,.145),"FFE68B")
        m.oval((s*.20,-.028,.070),(.134,.18,.055),"F8884D")
    m.oval((0,.43,.39),(.155,.18,.155),"FFDA60")
    for y in (.02,.13,.24):
        m.box((.005,y,.578-(y-.075)**2),(.037,.057,.017),"D8943A",.005)


def ring(m):
    m.tube([(.49*cos(a),.49*sin(a),0) for a in circle(36)],.135,TEAL,sides=10,closed=True)
    for a in circle(6):
        pts=[(.49*cos(a+t*.049),.49*sin(a+t*.049),0) for t in range(-3,4)]
        m.tube(pts,.151,"A4EDD0",sides=10)


def mouse(m):
    m.oval((0,.005,.2),(.28,.408,.214),"AA83D6")
    for s in (-1,1):
        m.oval((s*.183,-.081,.384),(.14,.075,.153),"B898E8")
        m.oval((s*.183,-.143,.392),(.095,.024,.095),"FFACBA")
        m.oval((s*.142,-.309,.258),(.042,.045,.046),INK)
    m.oval((0,-.39,.185),(.092,.085,.077),"FF5869")
    m.tube([(0,.34,.19),(.04,.51,.21),(.156,.63,.20),(.16,.764,.17),(.078,.859,.185)],.034,INK)
    m.rod((0,.19,.355),(0,.19,.480),.031,GOLD)
    for s in (-1,1):
        m.tube([(s*.062+.060*cos(a),.19,.48+.048*sin(a)) for a in circle(12)],.022,GOLD,closed=True)


def planet(m):
    m.oval((0,0,0),(.49,.49,.49),"534387",seg=20,rings=10)
    for r,thick,col in ((.676,.037,"8AE6C7"),(.598,.056,TEAL)):
        m.tube([(r*cos(a),r*sin(a)*.91,r*sin(a)*.415) for a in circle(40)],thick,col,closed=True)
    for x,y,z,size in ((.14,-.413,.20,.123),(-.30,-.346,.13,.083),(-.10,-.33,.34,.061),(.331,.13,.31,.074)):
        normal=(x/.49,y/.49,z/.49)
        m.star((x*1.038,y*1.038,z*1.038),normal,size,GOLD)


TOYS = {
    "SqueakyBall": ball, "RubberBone": lambda m: bone(m,False), "RopeTug": rope,
    "FlyingDisc": lambda m: disc(m,False), "PlushDuck": duck, "ChewRing": ring,
    "LaserMouse": mouse, "GoldenBone": lambda m: bone(m,True),
    "RocketDisc": lambda m: disc(m,True), "GalaxyBall": planet,
}
if __name__ == "__main__":
    for name, build in TOYS.items():
        model = Model(name)
        build(model)
        direction = (.58,-1,.84) if name in {"RopeTug","ChewRing","RocketDisc","FlyingDisc"} else (.56,-1,.43)
        finishes={GOLD:("Gold alloy",.57,.30)} if name=="GoldenBone" else None
        model.finish("toys",direction=direction,finishes=finishes)

