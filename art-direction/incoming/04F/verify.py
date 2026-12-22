"""Run with Python 3 and Pillow from any directory."""
from pathlib import Path
from PIL import Image
import csv, hashlib
root=Path(__file__).resolve().parent
rows=list(csv.DictReader(open(root/'manifest.csv')))
total=0
for r in rows:
    f=root/r['candidate']
    assert hashlib.sha256(f.read_bytes()).hexdigest()==r['sha256'],f
    a=Image.open(f).convert('RGBA')
    assert a.size==(int(r['width']),int(r['height'])) and a.width%32==a.height%32==0
    assert a.width*a.height==1024*int(r['slots'])
    for y in range(0,a.height,32):
        for x in range(0,a.width,32):
            m=set()
            for j in range(32):
                for i in range(32):
                    px=a.getpixel((x+i,y+j))
                    assert px[3] in [0,255]
                    if r['transparency']=='#00FF00':
                        assert px[3]==255
                        if px[:3]==(0,255,0):continue
                    if px[3]:m.add((i,j))
            assert m and max(j for i,j in m)==30 and all(0<i<31 and j>0 for i,j in m),(f,x,y)
            q=[m.pop()]
            while q:
                u,v=q.pop()
                for di in [-1,0,1]:
                    for dj in [-1,0,1]:
                        pt=(u+di,v+dj)
                        if pt in m:m.remove(pt);q.append(pt)
            assert not m,(f,x,y)
            total+=1
for who,keeper in [('Beorn','axe'),('Osric','osric')]:
    p=Image.open(root/'keep5/people'/keeper/'sheet.png')
    assert p.crop((0,0,32,32)).tobytes()==p.crop((0,96,32,128)).tobytes()
for who in ['Captain','Beorn','Osric']:
    src=root.parent/'04E'/(who+'.png')
    if src.exists():assert Image.open(src).convert('RGBA').tobytes()==Image.open(root/'actions'/who/'movement.png').convert('RGBA').tobytes()
assert total==359 and len(rows)==30
print('Passed',len(rows),'sheets and',total,'cell slots')
