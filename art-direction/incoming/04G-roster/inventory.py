from pathlib import Path as P
import csv,re,json,subprocess,collections
D=P(__file__).resolve().parent
def write(n,h,rows):
 with open(D/n,'w',encoding='utf-8-sig',newline='') as f:
  w=csv.writer(f);w.writerow(h.split('|'));w.writerows(sorted(rows))
t=sorted(x.split('\t') for x in subprocess.check_output(['texlua',str(D/'list.lua')],text=True).splitlines())
assert all(len(x)==6 for x in t)
write('bindings.csv','table|key|label|sprite or source key|portrait or key|role or slot',t)
lut={(a,b):s for a,b,n,s,p,r in t}
rows=[]
def add(a,b,n,s='',p='',r='',src='',note=''):
 canon={'The captain':'Captain','you':'Captain','Ecgwulf':'Captain','Beorn':'Beorn','Old Ealhstan':'Ealhstan'}.get(n,n)
 if b in ['player','captain_carry','captain_slumped']:canon='Captain'
 state='needs 04G'
 if canon in ['Captain','Beorn','Osric','Spear-Watch','Clan-Sword-Guard']:state='standing approved / front motion test'
 if canon in ['Brand','Wenna','Hrefna','Halvar','Garmund']:state='standing candidate'
 if a in ['Champions','Host pool','Registry']:state='identity mapping review'
 if a=='actors' and b=='keep':state='structure'
 rows.append([a,b,n,r,s,p,state,src,note])
for a,b,n,s,p,r in t:
 src='data/'+a+'.lua';note=''
 if a.startswith('tiles'):continue
 if a=='Bells':
  src='data/bells.lua + src/bells/scenebook.lua'
  if len(b)==1:
   z=int(r);p='art/bells/faces.png #'+r if z<=5 else 'art/bells/'+['06','42','07','35','13','70','39','71','72'][z-6]+'.png'
   if b in 'sabtrB':
    u=dict(s='spears',a='axes',b='bows',t='shields',r='berserkers',B='swerting')[b];p='art/siege6/'+('leaders/' if b=='B' else 'units/')+u+'/portrait.png'
   if b in 'goec':s='art/people32/'+dict(g='garmund',o='osric',e='old_ealhstan',c='cuthred')[b]+'.png'
   if b in 'fmdk':s='art/crowd/'+dict(f='Bow-Scout',m='Axe-Forester',d='Man-Crofter',k='Sword-Captain')[b]+'.png';note='generic stand-in in close-up'
   if b in 'sabtrHB':r='host';s='src/bells/scenebook.lua FOES + siege2/company'
   else:r='core defender'
  else:
   src='data/bells_unsung.lua' if b.startswith('u_') else 'data/bells_recruits.lua'
   if not s:note='no book sheet, check fallback'
 if a in ['company','joiners','keepers']:
  src='data/painted_life.lua'
  s='art/crowd/'+s+'.png' if a!='keepers' else 'art/keep5/people/'+s+'/sheet.png'
 if a=='home':note='legacy figure '+s;s='art/keep5/residents/'+b+'.png'
 if a in ['recruits','folk']:s=lut.get(('tiles32',b),lut.get(('tiles',b),s))
 if a=='speaker':src='data/tiles.lua'
 if a in ['market','speaker']:s='art/roster/'+s+'.png'
 if a=='champions':a='Champions'
 if a=='war_host':a='Host pool'
 if a=='roster':note='roster label, roles vary';s=lut.get(('tiles32','resident'+b),s)
 add(a,b,n,s,p,r,src,note)
for l in P('modes/prologue.lua').read_text().splitlines():
 m=re.search(r'person\(game, "(.*?)", .*?, "([^"]+)", (.*)\)',l)
 if m:
  k,n,q=m.groups();key=q.split('"')[1];add('Prologue',k,n,lut.get(('tiles32',key),q),src='modes/prologue.lua')
for f in P('art/siege6/units').iterdir():
 if f.is_dir():add('Host art',f.name,f.name,p=str(f/'portrait.png'),src='art/siege6/units',note='pack availability only')
for f in P('art/siege2/company').glob('*_run.png'):add('Company animation',f.stem[:-4],f.stem[:-4],str(f).replace('run.png','*.png'),src='src/bells/scenebook.lua',note='run, attack, hit, death')
reg=json.load(open('art-direction/registry/characters.json'))
aliases=[]
for k,v in reg.items():
 for rep in v['representations']:aliases.append([k,v['name'],rep['kind'],rep['path'],rep['used_by'],str(v['conflicts'])])
write('identities.csv','id|name|kind|path|context|registry flags',aliases)
write('roles.csv','family|key|name|role or type|figure|portrait|04G status|source|issue',rows)
files=[]
for x in csv.DictReader(open('art-direction/inventory/assets.csv')):
 p=x['path']
 if re.match('art/(beasts16|people|folk16|hero|upper/Actor|keep[57]/(people|residents)|crowd|roster|board16|bells|hart|atlas_src/people|portraits|siege/(cast|heroes)|siege2/company|siege6/(heroes|units|leaders)|siege7/portraits)',p):
  files.append([x[k] for k in 'id path width height cell frames_with_content usage_status draw_sites duplicate_group'.split()])
write('variants.csv','audit id|source|width|height|cell|nonempty|audit evidence|sites|duplicate',files)
print(len(rows),len(t),len(files),len(aliases),collections.Counter(r[0] for r in rows))
