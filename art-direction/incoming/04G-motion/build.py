from PIL import Image as I,ImageDraw as D,ImageFont as F
from pathlib import Path as P
import math,sys,subprocess
A=P('repo/art-direction/incoming')
R=A/'04G-motion';R.mkdir(exist_ok=True)
names=['Spear-Watch','Captain','Beorn','Osric','Clan-Sword-Guard']
spec=[
(25,24,[(22,17),(29,17)],[(10,3),(15,3),(15,23),(18,27),(18,34),(15,35),(15,46),(10,46)],[(33,28),(39,28),(39,37),(34,37)]),
(23,25,[(24,16),(30,16)],[(13,29),(18,29),(19,36),(12,36)],[(33,29),(38,29),(37,36),(33,36)]),
(24,27,[(26,15)],[(15,30),(20,30),(21,36),(15,37)],[(36,30),(41,30),(40,36),(36,36)]),
(24,25,[(23,16),(29,16)],[(11,28),(18,28),(18,37),(11,37)],[(33,29),(37,29),(37,37),(33,37)]),
(23,25,[(26,15),(32,15)],[(11,29),(17,29),(18,32),(21,32),(21,35),(28,43),(28,46),(25,46),(17,38),(15,38),(11,36)],[(35,29),(40,29),(40,37),(35,37)])]
def frame(i,act,k):
 a=I.open(A/'04G-study'/(names[i]+'-48.png')).convert('RGBA')
 if k==0:return a
 neck,split,eyes,left,right=spec[i]
 dy=dx=lift=arm=tilt=0
 if act==0:
  dy=int(4<=k<=10);arm=int(6<=k<=9)
  if k==12:
   for x,y in eyes:
    for yy in range(y-1,y+3):
     for xx in range(x-1,x+2):
      a.putpixel((xx,yy),(55,26,20,255) if yy==y+1 else (212,139,86,255))
 elif act==1:
  lift=[0,2,4,2,0,-2,-4,-2][k]
  # Keep the entire tunic rigid during the stride.
  # The forward wrist flexes opposite the stepping foot.
 else:
  dy=[0,1,2,3,3,2,1,0][k];tilt=[0,1,1,2,2,1,1,0][k]
  arm=-tilt
 b=I.new('RGBA',a.size)
 def cut(points):
  m=I.new('L',a.size);D.Draw(m).polygon(points,255)
  part=I.new('RGBA',a.size);part.paste(a,mask=m);a.paste((0,0,0,0),mask=m)
  return part
 orig=a.copy()
 l=cut(left);r=cut(right)
 for y in range(27,39):
  for x in range(48):
   if orig.getpixel((x,y))[3] and not a.getpixel((x,y))[3] and (i!=0 or x>=15):
    a.putpixel((x,y),(45,23,17,255))
 def put(im,x,y):b.alpha_composite(im,(x,y))
 # Keep the hem and cuffs on the approved pixel grid. Move the
 # toe and sole together, shortening only the plain shaft above them.
 base=orig.copy()
 bounds=[((16,24),(26,37)),((15,24),(26,37)),((16,26),(28,40)),((14,23),(25,36)),((13,22),(28,39))]
 if lift:
  x0,x1=bounds[i][int(lift<0)]
  h=abs(lift)//2
  sole=base.crop((x0,43,x1,47))
  base.paste((0,0,0,0),(x0,43-h,x1,47))
  base.paste(sole,(x0,43-h))
  if i==4:base.paste(l,mask=l)
 d=D.Draw(b)
 for x in [left[1][0]-2,right[0][0]]:
  d.rectangle((x+dx,30+dy,x+2+dx,35+dy),'#311c17')
 head=cut([(0,0),(47,0),(47,neck),(0,neck)])
 # Ease the torso offset out above the belt.
 for y in range(neck+1+dy,38):
  weight=min(1,(37-y)/8)
  sy=y-round(dy*weight)
  put(a.crop((0,sy,48,sy+1)),round(dx*weight),y)
 put(head,dx+tilt,dy+int(act==1 and k in (1,2,5,6)))
 if act==1:
  # Keep sleeve caps and elbows attached. Flex just the free wrist
  # within its existing outline, without translating the arm sideways.
  if i in (0,4):put(l,0,0)
  b.paste(orig.crop((0,27,48,38)),(0,27))
  wrist=None
  if lift>0:wrist=[(33,38),(33,38),(36,41),(33,37),(35,40)][i]
  if lift<0:wrist=[None,(12,19),(15,21),(11,18),None][i]
  if wrist:
   lo,hi=wrist
   for x in range(lo,hi):
    for y in range(31,37):
     if orig.getpixel((x,y))[3] and orig.getpixel((x,y+1))[3]:
      b.putpixel((x,y),orig.getpixel((x,y+1)))
  assert b.crop((0,27,48,31)).tobytes()==orig.crop((0,27,48,31)).tobytes()
 else:
  if i in (0,4):put(l,0,0)
  else:put(l,dx-int(arm>0),min(1,dy+arm))
  put(r,dx+(1 if arm<0 else 0),min(1,dy-arm if act!=2 else dy+arm))
 b.paste(base.crop((0,38,48,48)),(0,38))
 assert b.crop((0,38,48,41)).tobytes()==orig.crop((0,38,48,41)).tobytes()
 return b
frames={}
for i,name in enumerate(names):
 sheet=I.new('RGBA',(768,144))
 for j,num in enumerate([16,8,8]):
  for k in range(num):
   f=frame(i,j,k);frames[i,j,k]=f;sheet.paste(f,(48*k,48*j))
   assert f.getbbox()[3]==47 and f.getbbox()[1]>0
 sheet.save(R/(name+'.png'))
proof=I.new('RGB',(240,192),'#536584')
for i in range(5):
 for y,(j,k) in enumerate([(0,12),(1,2),(1,6),(2,3)]):
  f=frames[i,j,k];proof.paste(f,(i*48,y*48),f)
proof.resize((960,768),0).save('/tmp/check.png')
scene=I.open('repo/art/painted/Scenes/town_square/base_sound.png').convert('RGB').crop((1450,0,2890,810))
ff=subprocess.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1440x810','-r','24','-i','-','-c:v','libx264','-threads','4','-crf','15','-pix_fmt','yuv420p','-movflags','+faststart','/mnt/data/SCYLD-March-v4.mp4'],stdin=subprocess.PIPE)
for t in range(288):
 j=t//96;u=t%96
 c=scene.copy()
 d=D.Draw(c,'RGBA')
 d.rectangle((0,0,1440,810),(8,13,28,40))
 d.rectangle((0,0,1440,108),(8,16,28,220))
 d.rectangle((0,685,1440,810),(8,16,28,220))
 def txt(x,y,s,size,col='#f6ebd7',ser=False):
  d.text((x,y),s,font=F.truetype('/usr/share/fonts/truetype/dejavu/DejaVu'+('Serif' if ser else 'Sans')+'.ttf',size),fill=col,anchor='mm')
 txt(125,54,'SCYLD',42,'#efbf75',True)
 txt(720,54,['01    Idle & blink','02    Forward march','03    Brace & recover'][j],34,ser=True)
 txt(1245,54,'04G    /    48 px at 4×',23)
 for i,name in enumerate(names):
  x=156+282*i;y=495+4*(u//3) if j==1 else 495 if j==0 else 623
  k=[(u//3+3*i)%16,(u//3)%8,[0,0,1,2,3,4,4,4,4,5,6,7][(u//4)%12]][j]
  a=frames[i,j,k].resize((192,192),0)
  d.ellipse((x-71,y-12,x+71,y+9),(4,6,14,140))
  c.paste(a,(x-96,y-188),a)
  txt(x,744,name.replace('-',' '),25,ser=True)
 if t==126:c.resize((864,486)).save('/tmp/m.png')
 ff.stdin.write(c.tobytes())
ff.stdin.close();assert ff.wait()==0
