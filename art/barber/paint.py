from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import random,sys,math
out=Path(sys.argv[1]);r=random.Random(591)
def lettering(im, words, at, size, fill, bold=False):
    f=ImageFont.truetype(str(out.parents[1]/'ui/fonts/GolosText.ttf'),size)
    f.set_variation_by_axes([690 if bold else 450])
    ImageDraw.Draw(im).text(at,words,font=f,fill=fill,anchor='mm')
def plate(size,base):
    im=Image.new('RGB',size); im.putdata([tuple(max(0,min(255,c+int(r.gauss(0,2.8)))) for c in base) for _ in range(size[0]*size[1])]);return im
im=plate((512,240),(35,75,72));d=ImageDraw.Draw(im)
d.rounded_rectangle([5,5,506,234],radius=17,outline='#dfcf9c',width=3)
d.line((32,168,480,168),fill='#aa8c64',width=2)
lettering(im,'ПАРИКМАХЕРСКАЯ', (256,49),24,'#e7d7ae',True)
lettering(im,'В И Х О Р', (256,113),64,'#fff1cc',True)
lettering(im,'МУЖСКОЙ ЗАЛ    •    09–20', (256,196),23,'#efc887')
im.save(out/'salon_sign.webp',quality=88)
im=plate((360,464),(229,219,187));d=ImageDraw.Draw(im)
d.rectangle([7,7,352,455],outline='#52766a',width=3)
lettering(im,'ВИХОР', (180,65),40,'#31534e',True)
lettering(im,'Мужской зал', (180,107),21,'#5c6358');d.line((30,143,330,143),fill='#6a7560',width=2)
lettering(im,'ПОД МАШИНКУ', (180,179),26,'#313e38',True)
lettering(im,'350 ₽', (180,232),40,'#6e3333',True)
lettering(im,'ПОЛЬКА', (180,303),28,'#313e38',True)
lettering(im,'650 ₽', (180,358),40,'#6e3333',True)
lettering(im,'РЫЖИЙ ЯР  •  С 9 ДО 20', (180,419),16,'#566758',True)
im.save(out/'prices.webp',quality=89)
im=plate((192,192),(113,53,52));d=ImageDraw.Draw(im)
for n in range(3800):
 x=r.randrange(192);y=r.randrange(192);v=r.randrange(105,135);d.line((x,y,x+r.choice([-1,1,2]),y+r.choice([0,1,2])),fill=(v,v-63,v-62),width=1)
im.save(Path(__file__).parent/'chair_vinyl.png')
