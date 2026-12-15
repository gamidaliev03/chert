"""Original monochrome fallback glyphs for the stamp, itinerary and playing cards."""
from pathlib import Path
from math import pi,cos,sin
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
root=Path(__file__).resolve().parents[2]
fb=FontBuilder(1000,isTTF=True)
def circle(x,y,r):
    return [(x+r*cos(i*pi/14),y-r*sin(i*pi/14)) for i in range(28)]
def spike():
    return [(500+sin(i*pi/5)*(429 if i%2==0 else 202),347+cos(i*pi/5)*(429 if i%2==0 else 202)) for i in range(10)]
heart=[(500,-48),(85,353),(54,458),(68,576),(137,666),(251,711),(360,701),(449,643),(500,559),(551,643),(640,701),(749,711),(863,666),(932,576),(946,458),(915,353)]
foot=[(465,270),(535,270),(581,77),(673,-31),(327,-31),(419,77)]
designs={
    '◆':[[(500,775),(923,350),(500,-75),(77,350)]],
    '♦':[[(500,789),(850,350),(500,-89),(150,350)]],
    '✓':[[(77,340),(207,467),(403,244),(798,732),(930,609),(402,-12)]],
    '▸':[[(250,680),(840,340),(250,0)]],
    '◂':[[(750,680),(160,340),(750,0)]],
    '↪':[[(76,653),(216,653),(216,523),(249,448),(309,424),(587,424),(587,647),(936,353),(587,58),(587,284),(285,284),(171,332),(93,413),(76,521)]],
    '★':[spike()],
    '♥':[heart],
    '♣':[circle(500,555,211),circle(271,290,211),circle(729,290,211),foot,circle(500,311,120)],
    '♠':[[(x,732-y) for x,y in reversed(heart)],foot],
}
mapping={ord(c):f'uni{ord(c):04X}' for c in designs}
glyphs={}
for ch,shapes in [('',[])]+list(designs.items()):
    pen=TTGlyphPen(None)
    for points in shapes:
        pen.moveTo(points[0])
        for item in points[1:]: pen.lineTo(item)
        pen.closePath()
    glyphs[mapping[ord(ch)] if ch else '.notdef']=pen.glyph()
fb.setupGlyphOrder(list(glyphs));fb.setupCharacterMap(mapping);fb.setupGlyf(glyphs)
fb.setupHorizontalMetrics({g:(1000,getattr(glyphs[g],'xMin',0)) for g in glyphs})
fb.setupHorizontalHeader(ascent=910,descent=-235)
fb.setupNameTable({'familyName':'Brod Symbols','styleName':'Regular','fullName':'Brod Symbols Regular','psName':'BrodSymbols-Regular'})
fb.setupOS2(sTypoAscender=910,sTypoDescender=-235,usWinAscent=910,usWinDescent=235)
fb.setupPost()
fb.save(root/'game/ui/fonts/BrodSymbols.ttf')
