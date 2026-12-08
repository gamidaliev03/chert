"""Draw small original seamless bark tiles and cutout foliage sprays for Chert."""
import math, random
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter
import sys
target=Path(sys.argv[1]); target.mkdir(parents=True,exist_ok=True)
def birch_bark():
 r=random.Random(18);w,h=192,256; im=Image.new('RGB',(w,h)); pt=im.load()
 for y in range(h):
  tint=3*math.cos(2*math.pi*y/32)+1.7*math.sin(2*math.pi*y/h)
  for x in range(w):
   v=round(tint+3.5*math.sin(2*math.pi*x/w)+r.choice([-2,0,0,0,2]))
   pt[x,y]=(209+v,196+v,163+v)
 d=ImageDraw.Draw(im)
 for k in range(135):
  x=r.randrange(w);y=r.randrange(h);span=r.randint(3,25);height=r.choice([1,1,1,2,2,3])
  color=r.choice([(128,119,97),(150,138,115),(102,96,80),(86,78,65)])
  for dx in (-w,0,w):
   xx=x+dx; d.polygon([(xx,y+height),(xx+span*.32,y),(xx+span,y+1),(xx+span*.6,y+height)],fill=color)
 im.save(target/'birch_bark.png',optimize=True)
def pine_bark():
 r=random.Random(58); w,h=128,256; im=Image.new('RGB',(w,h),(87,70,59));d=ImageDraw.Draw(im)
 for row in range(-1,10):
  for col in range(-1,9):
   x=col*16+(8 if row%2 else 0);y=row*29
   rr=random.Random((row%9)*87+col%8);v=rr.randint(-12,14); c=(115+v,84+v,66+v)
   poly=[(x+2,y+4),(x+9,y),(x+15,y+5),(x+14,y+15),(x+11,y+25),(x+4,y+30),(x+1,y+23),(x+4,y+13)]
   d.polygon(poly,fill=c);d.line(poly[:3],fill=(c[0]+12,c[1]+9,c[2]+7),width=1)
 for k in range(210):
  x=r.randrange(w);y=r.randrange(h);d.line([(x,y),(x+1,y+4)],fill=r.choice([(120,87,69),(99,76,63)]))
 im.save(target/'pine_bark.png',optimize=True)
def foliage(species):
 # Two sprays with different silhouettes in a shared 512 × 256 cutout atlas.
 W=256;S=2;img=Image.new('RGBA',(W*2*S,W*S));d=ImageDraw.Draw(img)
 for tile in range(2):
  r=random.Random(912+tile*47+(150 if species=='pine' else 0))
  def pts(points):return [((x+tile*W)*S,y*S) for x,y in points]
  def line(points,color,width):d.line(pts(points),fill=color,width=round(width*S))
  def poly(points,color):d.polygon(pts(points),fill=color)
  def leaf(x,y,dx,dy,color):
   px=-dy*.43;py=dx*.43
   a=[(x,y),(x+dx*.36+px*.7,y+dy*.36+py*.7),(x+dx*.64+px*.62,y+dy*.64+py*.62),(x+dx,y+dy),(x+dx*.59-px*.82,y+dy*.59-py*.82),(x+dx*.33-px*.65,y+dy*.33-py*.65)]
   poly(a,color)
   line([(x,y),(x+dx*.7,y+dy*.7)],tuple(max(0,min(255,int(c*.89))) for c in color[:3])+(255,),.8)
  if species=='birch':
   # Shoots converge at the base; leaf clusters open toward the ends.
   for b in range(9):
    u=(b-4)/4; start=(128+r.uniform(-7,7),238-r.uniform(0,18));ex=128+u*(97+r.uniform(-5,6))+r.uniform(-8,8);ey=32+abs(u)*54+r.uniform(-9,9)
    mx=start[0]+(ex-start[0])*.62+u*11;my=(start[1]+ey)*.51
    line([start,(mx,my),(ex,ey)],(86,89,49,255),2)
    for j in range(11):
     t=(j+.17)/11;cx=(1-t)**2*start[0]+2*(1-t)*t*mx+t*t*ex;cy=(1-t)**2*start[1]+2*(1-t)*t*my+t*t*ey
     for sign in (-1,1):
      xx=cx+sign*r.uniform(3,10);yy=cy-r.uniform(1,8);line([(cx,cy),(xx,yy)],(91,95,53,255),1)
      vx=sign*r.uniform(9,20)+u*4;vy=-r.uniform(9,23);v=r.randint(-18,19)
      leaf(xx,yy,vx,vy,(103+v+int(t*9),134+v+int(t*13),61+int(v*.65),255))
  else:
   for k in range(9):
    u=(k-4)/4;start=(127+r.uniform(-2,2),241);ex=128+u*94+r.uniform(-8,8);ey=16+abs(u)*58+r.uniform(-8,8)
    line([start,(ex,ey)],(97,88,60,255),2)
    for j in range(26):
     t=(j+.12)/26;cx=start[0]+(ex-start[0])*t;cy=start[1]+(ey-start[1])*t
     for sign in (-1,1):
      length=(14+9*math.sin(t*math.pi))*(1-.4*t)*r.uniform(.72,1.24)
      v=r.randint(-12,14);color=(60+v+int(t*8),97+v+int(t*14),75+v+int(t*9),255)
      poly([(cx,cy),(cx+sign*length*.7+u*4,cy-length*.88),(cx+sign*length+u*5,cy-length*1.5),(cx+sign*length*.19,cy-5)],color)
 # Pad transparent pixels with green RGB to limit black edges in mip maps.
 img=img.resize((W*2,W),Image.Resampling.LANCZOS)
 bg=Image.new('RGBA',img.size,(88,120,66,0));bg.paste(img,(0,0),img.getchannel('A'));bg.putalpha(img.getchannel('A'));bg.save(target/(species+'_sprays.png'),optimize=True)
birch_bark();pine_bark();foliage('birch');foliage('pine')
