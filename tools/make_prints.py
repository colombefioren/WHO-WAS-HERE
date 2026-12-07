"""Create original ward signage, a child's drawing, and the desktop icon."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import random
import math

ART=Path("assets/art")
FONT=Path("assets/fonts")
def font(size,mono=False):
    return ImageFont.truetype(str(FONT/("IBMPlexMono-Regular.ttf" if mono else "BarlowCondensed-SemiBold.ttf")),size)
def poster(code,title,subtitle,kind):
    rng=random.Random(code)
    im=Image.new("RGB",(520,680),(188,183,159))
    d=ImageDraw.Draw(im)
    dark="#394442"; rust="#854a3d"
    d.rectangle((0,0,520,16),fill=rust)
    d.text((34,42),"ECHO    /    ISLAND SERVICES",font=font(18,True),fill=dark)
    d.line((34,83,487,83),fill=dark,width=2)
    d.text((30,105),title,font=font(62),fill=dark)
    d.text((35,196),subtitle,font=font(19,True),fill=dark)
    if kind=="listen":
        for x in range(37,484,5):
            v=abs(math.sin(x*.049)*math.cos(x*.016)*math.sin(x*1.7))
            d.line((x,358-83*v,x,358+83*v),fill=rust,width=2)
        lines=["01   Establish a room tone.","02   Listen for a response.","03   Isolate the receiver."]
    elif kind=="walk":
        # The exposure lamp's three states, each with what to do under it.
        for j,(fill,name,rule) in enumerate([("#2b302f","DARK","Walk"),("#d08a2e","AMBER","Get ready"),("#c0392b","RED","Freeze or crouch")]):
            y=258+j*70
            d.ellipse((48,y,104,y+56),fill=fill,outline=dark,width=4)
            d.text((126,y+4),name,font=font(40),fill=dark)
            d.text((262,y+16),rule,font=font(24,True),fill=rust if j==2 else dark)
        lines=["The safety shutter drops on anything","that moves upright under a red lamp.","Stay still, or low, until it is dark."]
    else:
        # The generator feeds the line through the main fuse; the dryer branch is crossed out.
        d.rectangle((44,300,144,400),outline=dark,width=4)
        d.text((78,318),"G",font=font(52),fill=dark)
        d.line((144,350,196,350),fill=dark,width=4)
        d.rectangle((196,336,250,364),outline=rust,width=4)
        d.line((196,350,250,350),fill=rust,width=3)
        d.text((190,372),"3 A",font=font(17,True),fill=rust)
        d.line((250,350,292,350),fill=dark,width=4)
        d.line((292,278,292,430),fill=dark,width=4)
        for y,name in [(278,"RELAY LIGHTS"),(354,"NIGHT DESK"),(430,"DRYER")]:
            d.line((292,y,332,y),fill=dark,width=4)
            d.text((342,y-17),name,font=font(28),fill=dark)
        d.line((302,418,322,442),fill=rust,width=4)
        d.line((302,442,322,418),fill=rust,width=4)
        d.text((410,420),"ISOLATE\nIF WET",font=font(13,True),fill=rust)
        lines=["01   Fit the 3 A main fuse.","02   Switch the dryer OFF if wet.","03   Pull the starter cord."]
    for j,line in enumerate(lines):d.text((36,490+j*34),line,font=font(20,True),fill=dark)
    d.line((34,610,487,610),fill=dark,width=2)
    d.text((36,625),code+"    /    ENGINEERING COPY",font=font(15,True),fill=rust)
    for _ in range(4200):
        x,y=rng.randrange(520),rng.randrange(680)
        r,g,b=im.getpixel((x,y))
        shift=rng.randrange(-28,19)
        d.point((x,y),fill=tuple(max(0,min(255,v+shift)) for v in (r,g,b)))
    im.save(ART/(kind+"-plate.png"))

poster("O-04","ROOM TONE","OBSERVATION PROCEDURE","listen")
poster("G-02","EXPOSURE LAMP","WALKING GALLERY SAFETY","walk")
poster("D-03","EMERGENCY LINE","BACKUP GENERATOR START","line")

rng=random.Random(6)
im=Image.new("RGB",(700,430),"#d7c7a2")
d=ImageDraw.Draw(im)
def crayon(points,color):
    for _ in range(11):
        p=[(x+rng.uniform(-3,3),y+rng.uniform(-3,3)) for x,y in points]
        d.line(p,fill=color,width=rng.choice([1,2,3]))
crayon([(63,201),(303,63),(575,190),(561,331),(69,326),(63,201)],"#7b5846")
crayon([(163,257),(245,177),(349,243),(341,321),(165,318),(163,257)],"#9c694a")
crayon([(204,292),(239,293),(250,282),(256,303),(242,312),(215,308),(204,292)],"#6f8690")
crayon([(228,307),(236,335),(296,361),(398,356),(459,370),(542,357),(612,364),(695,347)],"#506e83")
for x in range(498,687,30):crayon([(x,385),(x+10,373),(x+19,381),(x+28,376)],"#617f87")
d.text((43,367),"M.",font=font(30),fill="#736548")
im.save(ART/"house-drawing.png")
im=Image.new("RGB",(256,256),"#172225");d=ImageDraw.Draw(im)
d.rectangle((33,32,43,223),fill="#ac6d55")
d.text((59,35),"WHO",font=font(72),fill="#e3ddc9")
d.text((59,108),"WAS",font=font(50),fill="#e3ddc9")
d.text((59,154),"HERE",font=font(53),fill="#e3ddc9")
im.save(ART/"icon.png")
