from pathlib import Path
import math,random
from PIL import Image,ImageDraw,ImageFont,ImageFilter
out=Path(__file__).resolve().parent
rand=random.Random(2693)
fontdir=Path('/System/Library/Fonts/Supplemental')
def font(n):
    return ImageFont.truetype(str(fontdir/'Arial Narrow Bold.ttf'),n)
def centered(d,box,t,n,color):
    x,y,w,h=box
    f=font(n)
    d.text((x+w/2,y+h/2),t,font=f,anchor='mm',fill=color,stroke_width=0)
N=1024
a=Image.new('RGB',(N,N),'#203a3e')
d=ImageDraw.Draw(a)
# Main sign 1024x256: large backlit channel letters on a petrol-black enamel cabinet.
d.rectangle((0,0,1023,255),fill='#263a3d')
for y in range(256):
    stripe=2*math.cos(y/38)
    d.line((0,y,1023,y),fill=tuple(int(v+stripe) for v in (34,52,54)))
for y in (12,240):
    d.line((15,y,1009,y),fill='#658887',width=4)
for i in range(4):
    u,v=(17,1006)[i%2],(23,231)[i//2]
    d.ellipse((u-3,v-3,u+3,v+3),fill='#929384')
# Original orbital mark and distinctive lettering
d.ellipse((36,60,172,196),outline='#da9975',width=5)
d.ellipse((57,75,162,180),fill='#e5b37b')
d.ellipse((82,64,177,163),fill='#243638')
d.line((34,185,178,64),fill='#c27260',width=5)
centered(d,(168,1,820,184),'ПОЛНОЧЬ',154,'#d68a73')
centered(d,(169,-3,820,184),'ПОЛНОЧЬ',154,'#ffe5b7')
centered(d,(180,168,816,62),'Т А Н Ц З А Л     •     Б Ы В Ш И Й   К И Н О Т Е А Т Р',28,'#c4d6ca')
# Poster 1 and 2; original silhouettes from flat geometric shapes.
for j in range(2):
    x=j*256;y=256
    d.rectangle((x,y,x+255,y+383),fill=('#b64f40','#dbb875')[j])
    d.rectangle((x+9,y+9,x+246,y+374),outline='#e9ca89',width=3)
    if j==0:
        d.ellipse((x+44,y+55,x+198,y+209),fill='#edc48c')
        for k in range(7):
            sy=y+140+k*20
            d.polygon([(x+20,sy+40),(x+236,sy-30),(x+236,sy-22),(x+20,sy+48)],fill='#333b47')
        centered(d,(x+12,y+6,232,51),'ПЯТНИЦА',45,'#fff0b5')
        d.rectangle((x+14,y+280,x+241,y+355),fill='#263c41')
        centered(d,(x+15,y+280,225,46),'ПОСЛЕ СМЕНЫ',30,'#f1d39d')
        centered(d,(x+13,y+325,230,31),'НАЧАЛО  22:00',20,'#e0a17b')
    else:
        centered(d,(x+9,y+5,239,51),'ПОЛНОЧЬ',38,'#394648')
        d.ellipse((x+26,y+68,x+226,y+267),fill='#405a5a')
        for rr in (24,39,55,71,85):
            d.ellipse((x+126-rr,y+167-rr,x+126+rr,y+167+rr),outline='#91a49a',width=2)
        d.polygon([(x+33,y+214),(x+135,y+130),(x+219,y+212),(x+124,y+171)],fill='#efa865')
        centered(d,(x+8,y+270,240,56),'СВОИ ПЛАСТИНКИ',26,'#353a3e')
        centered(d,(x+12,y+322,232,33),'СУББОТА  •  21:00',19,'#354743')
# Small authored notices, enamel schedule and doorway plaque.
for x,y,w,h,title,sub in [(512,256,512,192,'ВХОД СО ДВОРА','СЛУЖЕБНАЯ ДВЕРЬ'),(512,448,512,192,'КАССА','СЕГОДНЯ  19:00 — 02:00')]:
    d.rectangle((x,y,x+w-1,y+h-1),fill='#304b50')
    d.rectangle((x+8,y+8,x+w-9,y+h-9),outline='#a2b8a9',width=3)
    centered(d,(x+6,y+4,w-12,h*.58),title,54,'#efdcac')
    centered(d,(x+6,y+h*.57,w-12,h*.33),sub,27,'#d0c8a6')
# Tileable rough, aged sand-colored painted plaster in bottom portion.
for yy in range(640,1024):
    for xx in range(1024):
        v=rand.choice((-5,-3,-1,0,1,2,4))+2.7*math.sin(xx/1024*math.tau*6)+1.6*math.sin((yy-640)/384*math.tau*8)
        a.putpixel((xx,yy), tuple(max(0,min(255,round(q+v))) for q in (188,176,146)))
for i in range(1800):
    x=rand.randint(1,1020);y=rand.randint(642,1020);color=rand.choice(('#bdb39a','#b7a98e','#a99d86','#c5bda2'))
    d.line((x,y,x+rand.randint(1,6),y),fill=color,width=rand.choice((1,1,2)))
a.save(out/'club_atlas.png',optimize=True)
