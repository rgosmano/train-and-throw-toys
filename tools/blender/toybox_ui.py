"""Draw the seven Toy Box catch UI pieces at 4x and downsample to exact game sizes."""
from math import cos, pi, sin
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps

OUT = Path(__file__).resolve().parents[2] / "art" / "exports" / "ui"
S = 4
INK = "#40283B"
WHITE = "#FFF7DB"


def rgb(c):
    return tuple(bytes.fromhex(c.strip("#")))


def gradient_mask(target, mask, top, bottom):
    box = mask.getbbox()
    a,b=rgb(top),rgb(bottom)
    g=Image.new("RGB",(1,box[3]-box[1]))
    g.putdata([tuple(round(i+(j-i)*t/max(1,g.height-1)) for i,j in zip(a,b)) for t in range(g.height)])
    fill=g.resize((box[2]-box[0],g.height))
    target.paste(fill,box,mask.crop(box))


class Canvas:
    def __init__(self,w,h):
        self.image=Image.new("RGBA",(w*S,h*S))
        self.d=ImageDraw.Draw(self.image)

    def xy(self,pts):
        return [(round(x*S),round(y*S)) for x,y in pts]

    def line(self,pts,color,width):
        pts=self.xy(pts)
        self.d.line(pts,fill=color,width=round(width*S),joint="curve")
        radius=width*S/2
        for x,y in (pts[0],pts[-1]):
            self.d.ellipse((x-radius,y-radius,x+radius,y+radius),fill=color)

    def shape(self,pts,fill,outline=INK,width=2.5):
        p=self.xy(pts)
        if isinstance(fill,tuple) and len(fill)==2:
            mask=Image.new("L",self.image.size)
            ImageDraw.Draw(mask).polygon(p,fill=255)
            gradient_mask(self.image,mask,*fill)
        else:
            self.d.polygon(p,fill=fill)
        if outline:
            self.line(pts+[pts[0]],outline,width)

    def ellipse(self,box,fill,outline=None,width=1):
        self.d.ellipse(tuple(round(k*S) for k in box),fill=fill,outline=outline,width=round(width*S))

    def rounded(self,box,r,fill,outline=None,width=1):
        self.d.rounded_rectangle(tuple(round(k*S) for k in box),radius=r*S,fill=fill,outline=outline,width=round(width*S))

    def sparkle(self,x,y,r,fill,stroke=INK):
        self.shape([(x,y-r),(x+r*.25,y-r*.24),(x+r*.86,y),(x+r*.25,y+r*.22),
                    (x,y+r),(x-r*.24,y+r*.22),(x-r*.86,y),(x-r*.24,y-r*.23)],fill,stroke,max(1,r*.1))

    def small(self):
        return self.image.resize(tuple(i//S for i in self.image.size),Image.Resampling.LANCZOS)


def banner(label,palette,motif):
    c=Canvas(512,160)
    light,mid,shadow=palette
    # Folded swallowtails show below the face even at half scale.
    for sign in (1,-1):
        def tail(pts):
            return [(x if sign==1 else 512-x,y) for x,y in pts]
        c.shape(tail([(10,72),(72,67),(91,118),(33,134),(38,111),(9,119),(24,92)]),
                (mid,shadow),INK,4.8)
        c.shape(tail([(39,107),(77,95),(87,115),(59,121)]),shadow,INK,3)
        c.line(tail([(20,77),(44,74)]),light,2)
    face=[(34,52),(52,40),(143,36),(321,33),(442,36),(475,44),(470,97),(457,108),
          (335,104),(161,111),(53,119),(38,111)]
    c.shape([(x,y+4) for x,y in face],INK,INK,5)
    c.shape(face,(light,mid),INK,5)
    c.line([(44,56),(56,47),(147,43),(320,40),(441,43),(463,48)],WHITE,3)
    c.line([(51,106),(147,100),(336,94),(458,97)],shadow,3.0)
    for x in (55,454):
        c.ellipse((x-2,71,x+2,75),WHITE)
    def emblem(x,y,r):
        if motif=="crown":
            c.shape([(x-r,y-r*.6),(x-r*.29,y-r*.24),(x,y-r),(x+r*.31,y-r*.25),
                     (x+r,y-r*.61),(x+r*.72,y+r*.4),(x-r*.73,y+r*.4)],("#FFF29D","#FFAA32"),INK,2.8)
            c.line([(x-r*.62,y+r*.13),(x+r*.63,y+r*.13)],WHITE,1.6)
        elif motif=="bolt":
            c.shape([(x,y-r),(x+r*.72,y-r),(x+r*.18,y-r*.12),(x+r*.8,y-r*.12),
                     (x-r*.54,y+r),(x-r*.11,y+r*.18),(x-r*.7,y+r*.18)],("#FFF5A1","#FFC43C"),INK,2.5)
        elif motif=="star":
            c.shape([(x+cos(i*pi/5-pi/2)*r*(.49 if i%2 else 1),
                      y+sin(i*pi/5-pi/2)*r*(.49 if i%2 else 1)) for i in range(10)],
                    ("#FFF3A0","#FFC84F"),INK,2.2)
        else:
            c.sparkle(x,y,r,"#FFDE75")
            c.sparkle(x+8,y-10,r*.36,WHITE,None)
    emblem(67,82,11)
    emblem(445,75,11)
    # Rasterize the entire outlined label at one scale, preserving its counters.
    font=ImageFont.truetype("C:/Windows/Fonts/seguibl.ttf",68*S)
    layer=Image.new("RGBA",(2200*S,130*S))
    draw=ImageDraw.Draw(layer)
    draw.text((15*S,5*S),label,font=font,stroke_width=5*S,stroke_fill=INK,fill=INK)
    draw.text((15*S,2*S),label,font=font,stroke_width=4*S,stroke_fill=INK,fill=WHITE)
    glyph=layer.crop(layer.getbbox())
    glyph=ImageOps.contain(glyph,(342*S,58*S),method=Image.Resampling.LANCZOS)
    glyph=glyph.rotate(1.35,Image.Resampling.BICUBIC,expand=True)
    c.image.alpha_composite(glyph,((512*S-glyph.width)//2,74*S-glyph.height//2))
    return c.image.rotate(3.5,Image.Resampling.BICUBIC).resize((512,160),Image.Resampling.LANCZOS)


def closed_curve(nodes,n=12):
    pts=[]
    for i,p in enumerate(nodes):
        a,b,c,d=[nodes[j%len(nodes)] for j in (i-1,i,i+1,i+2)]
        for k in range(n):
            t=k/n
            pts.append(tuple(.5*(2*u+(-v+w)*t+(2*v-5*u+4*w-z)*t*t+(-v+3*u-3*w+z)*t**3)
                             for v,u,w,z in zip(a,b,c,d)))
    return pts


def paw():
    c=Canvas(256,256)
    def enamel(pts):
        c.shape([(x+1,y+5) for x,y in pts],"#A45434",INK,4.8)
        c.shape(pts,("#FFF08A","#ED9A27"),INK,4.3)
    pad=closed_curve([(59,165),(80,140),(104,109),(126,101),(148,112),(163,133),(186,156),
                      (193,175),(185,193),(167,202),(142,201),(125,197),(105,201),(81,203),(62,195),(55,181)])
    enamel(pad)
    for x,y,a,b,t in [(55,113,17,25,-.56),(90,73,20,30,-.25),(139,65,21,31,.16),(183,95,18,27,.44)]:
        pts=[]
        for i in range(48):
            u,v=a*cos(i*pi/24),b*sin(i*pi/24)
            pts.append((x+u*cos(t)-v*sin(t),y+u*sin(t)+v*cos(t)))
        enamel(pts)
        c.line([(x-a*.54,y-b*.17),(x-a*.41,y-b*.41),(x-a*.14,y-b*.55)],WHITE,3.4)
    inner=[(126+(x-126)*.79,156+(y-156)*.79) for x,y in pad]
    c.shape(inner,("#FFE177","#F4A735"),"#D78B34",1.7)
    c.line([(78,157),(91,144),(99,133)],WHITE,4)
    c.sparkle(207,51,17,"#FFE378")
    c.sparkle(217,145,12,WHITE)
    c.sparkle(39,181,10,"#FFDA67")
    return c.small()


def stripes():
    c=Canvas(256,64)
    for x in range(-64,257,32):
        c.shape([(x,64),(x+10,64),(x+58,0),(x+48,0)],(255,255,255,95),None)
    return c.small()


def meter():
    c=Canvas(128,512)
    c.rounded((16,5,112,507),34,"#4E3044",INK,4)
    c.rounded((19,7,109,501),32,"#FFC865",INK,2.5)
    c.rounded((24,12,104,495),28,"#FFF2BF")
    c.rounded((29,17,99,490),25,"#D58C52")
    c.rounded((34,23,94,483),22,INK)
    c.rounded((39,29,89,477),19,(0,0,0,0))
    # Eight inward-facing measurement ticks, paired across the clear window.
    for i in range(8):
        y=62+i*55
        for flip in (False,True):
            pts=[(25,y-4),(36,y-4),(44,y),(36,y+4),(25,y+4)]
            c.shape([(128-x if flip else x,z) for x,z in pts],WHITE,INK,1.9)
    for y in (16,493):
        c.ellipse((58,y-3,70,y+3),"#A75937")
        c.line([(60,y-1),(65,y-1)],WHITE,1)
    return c.small()


def main():
    outputs={"banner_lucky":("LUCKY",("#A8DB6D","#54AD62","#28785F"),"spark"),
             "banner_superlucky":("SUPER LUCKY",("#83DCF3","#399DD4","#3568A4"),"star"),
             "banner_insane":("INSANE",("#FFCF65","#F48E43","#B65636"),"bolt"),
             "banner_legendary":("LEGENDARY",("#DAA3EC","#A66FC5","#6E468C"),"crown")}
    for name,args in outputs.items():
        path=OUT/(name+".png")
        if not path.exists():
            banner(*args).save(path)
    for name,draw in [("lucky_paw",paw),("header_stripes",stripes),("meter_frame",meter)]:
        path=OUT/(name+".png")
        if not path.exists():
            draw().save(path)


if __name__=="__main__":
    main()

