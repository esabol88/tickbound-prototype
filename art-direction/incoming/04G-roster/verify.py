from PIL import Image
from pathlib import Path
from hashlib import sha256
d=Path(__file__).resolve().parent
def check(im):
 assert im.mode=="RGBA" and im.size==(48,48)
 alpha=im.getchannel('A')
 box=alpha.getbbox()
 assert box[1]>0 and box[3]==47 and box[0]>0 and box[2]<48,box
 return box,len(alpha.getcolors())
for p in sorted((d.parent/'04G-motion').glob('*.png')):
 a=Image.open(p);assert a.size==(768,144)
 base=Image.open(d.parent/'04G-study'/(p.stem+'-48.png'))
 for y,n in enumerate([16,8,8]):
  for x in range(16):
   f=a.crop((48*x,48*y,48*x+48,48*y+48))
   if x>=n:assert not f.getbbox();continue
   check(f)
   if x==0:assert f.tobytes()==base.tobytes()
   if y==1:assert f.crop((0,27,48,31)).tobytes()==base.crop((0,27,48,31)).tobytes()
   assert f.crop((0,38,48,41)).tobytes()==base.crop((0,38,48,41)).tobytes()
 print(p.name,'32 motion cells checked')
for n in 'Wenna Hrefna Brand Halvar Garmund'.split():
 p=d/(n+'.png');a=Image.open(p);box,k=check(a);assert k==2 and a.getchannel('A').getextrema()==(0,255)
 pixels={(x,y) for x in range(48) for y in range(48) if a.getpixel((x,y))[3]}
 q=[pixels.pop()]
 while q:
  x,y=q.pop()
  for u in range(x-1,x+2):
   for v in range(y-1,y+2):
    if (u,v) in pixels:pixels.remove((u,v));q.append((u,v))
 assert not pixels
 print(n,box,sha256(p.read_bytes()).hexdigest())
