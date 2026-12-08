"""Original house atlas. python atlas.py atlas.png  (Pillow)."""
from PIL import Image,ImageDraw
from pathlib import Path
import sys,random,math
r=random.Random(4404);size=128
names=['siding','pine','roof','wallpaper','linoleum','rug','brick','curtain','sofa','cream','dusk','iron','walnut','ochre','red','pale','tile','linen','photo','foliage','clay','print','coat','leather','drain','sky','teal','sun','sage','ceramic','stone','ashen']
cols=['#719286','#b6a384','#59656c','#ccc4aa','#998d74','#7d4948','#a16951','#e4d8b7','#817666','#d0bd94','#5b7480','#414850','#665044','#b69a62','#984d44','#ddd6ba','#92a59c','#918b72','#918879','#677654','#a56347','#bba98a','#666754','#53483f','#807e70','#81939a','#769993','#dcb886','#899477','#b9afa0','#8d8474','#807564']
atlas=Image.new('RGB',(size*8,size*4))
for i,(name,s) in enumerate(zip(names,cols)):
 base=tuple(bytes.fromhex(s[1:]));im=Image.new('RGB',(size,size),base);d=ImageDraw.Draw(im)
 def shade(v):return tuple(max(0,min(255,c+v)) for c in base)
 if name in ['siding','pine','walnut','ashen','leather']:
  for j in range(140):
   x=r.randint(-12,125);y=r.randrange(128);ln=r.randrange(4,45);d.line([(x,y),(x+ln*.5,y+r.choice([-1,0,0,1])),(x+ln,y)],fill=shade(r.choice([-15,-9,-5,5,9])),width=1)
  if name=='siding':
   for y in range(0,128,16):
    d.line([(0,y),(128,y)],fill=shade(-36),width=2);d.line([(0,y+2),(128,y+2)],fill=shade(15))
    d.point((r.randrange(2,125),y+5),fill=shade(-50))
 elif name=='roof':
  for x in range(0,128,12):
   for dx,v in [(0,-23),(1,-11),(3,12),(4,8)]:d.line([(x+dx,0),(x+dx,128)],fill=shade(v),width=2)
 elif name=='wallpaper':
  for x in range(0,128,16):
   for y in range(-4,129,15):
    yy=y+(x//16%2)*7;d.line([(x-2,yy+4),(x+1,yy),(x+3,yy-2)],fill=shade(-17));d.ellipse((x-3,yy-2,x,yy),fill=shade(-10));d.ellipse((x,yy+1,x+2,yy+3),fill=shade(9))
 elif name in ['linoleum','tile','brick']:
  row=16 if name=='brick' else 32
  for y in range(0,128,row):
   for x in range(-32,128,32):
    offset=16*((y//row)%2) if name=='brick' else 0
    d.rectangle([x+offset+1,y+1,x+offset+31,y+row-1],fill=shade(r.randint(-12,12)),outline=shade(-18))
 elif name=='rug':
  for n,col in [(2,'#b29a71'),(6,'#503e3d'),(9,'#b79672'),(13,'#683e40')]:d.rectangle((n,n,127-n,127-n),outline=col,width=3)
  for x in [32,64,96]:
   for y in [32,64,96]:
    d.polygon([(x,y-12),(x+11,y),(x,y+12),(x-11,y)],fill='#ac9272',outline='#403e3c')
    d.polygon([(x,y-6),(x+5,y),(x,y+6),(x-5,y)],fill='#714845')
 elif name in ['curtain','sofa','linen']:
  stride=5 if name=='curtain' else 10
  for x in range(0,128,stride):d.line([(x,0),(x,128)],fill=shade(-14),width=2)
  for y in range(0,128,11):d.line([(0,y),(128,y)],fill=shade(7),width=1)
 elif name in ['photo','print']:
  d.rectangle((5,5,122,122),fill='#bab7a2');d.rectangle((11,11,117,113),fill='#86969c');d.polygon([(11,73),(48,38),(59,59),(85,37),(117,72),(117,113),(11,113)],fill='#75836d')
  d.polygon([(11,86),(59,73),(87,81),(117,66),(117,113),(11,113)],fill='#989579')
  if name=='photo':
   for x,a in [(48,68),(63,72),(79,64)]:
    d.ellipse((x-4,a-13,x+3,a-6),fill='#c6b394');d.polygon([(x-3,a-6),(x+2,a-6),(x+5,a+8),(x-6,a+8)], fill='#685b50')
 else:
  for j in range(300):
   x,y=r.randrange(128),r.randrange(128);d.point((x,y),fill=shade(r.randint(-8,8)))
 atlas.paste(im,((i%8)*128,(i//8)*128))
atlas.save(sys.argv[1],optimize=True)
