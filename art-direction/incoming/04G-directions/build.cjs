const {read,write,blank,names,groups,cut,put}=require('./common.cjs'),assert=require('assert')
const turns=read('sources/turns.png'),board=blank(480,192)
const get=(a,x,y)=>a.data.readUInt32BE((y*48+x)*4)
const set=(a,x,y,v)=>{if(x>=0&&x<48&&y>=0&&y<48)a.data.writeUInt32BE(v>>>0,(y*48+x)*4)}
const ink=0x150c11ff
function stamp(a,x,y,map,colors,dir=1,behind=false){
 map.forEach((s,r)=>[...s].forEach((k,c)=>{let xx=x+c*dir;if(k!=' '&&(!behind||!get(a,xx,y+r)))set(a,xx,y+r,colors[+k])}))
}
const metal=[ink,0x69371fff,0xb27337ff,0xffca72ff,0xeee1d7ff,0x93818aff,0x483236ff]
function gear(a,i,j){
 if(i===9&&j===1)stamp(a,6,25,['   000','  03550','  052210',' 0561110',' 0511010',' 0563230',' 0523330',' 0563230',' 0511010',' 0561110','  052210','  05550','   000'],metal,1,true)
 if(i===6&&j===1)stamp(a,12,24,[' 000','  020','  0210','   020','   020','   0210','   0210','   0210','   020','   020','  0210','  020',' 000'],metal,-1,true)
 if(i===7&&j!==1){let x=j===0?30:17;set(a,x,17,ink);set(a,x,16,ink)}
}
const palette=[ink,0x2f1917ff,0x61321fff,0x904923ff,0xb76936ff,0x46231aff]
const boots=[
[' 011110   ',' 023320   ',' 012220   ',' 05222300 ',' 052333320',' 052222220',' 000000000'],
['  011110  ','  023320  ','  052220  ','  0522230 ','  05233320','  05222220','  00000000'],
['  011110  ','  022320  ','  052220  ','  05222300','  05233320','  00000000'],
['  011110  ','  023320  ','  0522230 ','  05233320','  05222220','  00000000']]
function shoe(a,x,d,k,near,i,bottom){
 let xx=[5,2,-1,-4,-5,-3,0,3][k],up=[0,0,0,0,1,3,3,1][k]
 let p=near?palette:[ink,0x241218ff,0x482519ff,0x66391fff,0x875035ff,0x361c17ff]
 let boot=boots[[0,0,1,1,2,3,3,2][k]]
 let bx=x+d*xx,by=bottom-up-boot.length+1
 for(let y=36;y<=by+1;y++){let m=Math.round(x+(bx-x)*(y-36)/(by+1-36));for(let dx=-3;dx<=3;dx++)set(a,m+dx,y,p[Math.abs(dx)===3?0:dx<0?1:2])}
 stamp(a,bx-4*d,by,boot,p,d)
}
const centers=[[23,22],[25,22],[27,20],[24,22],[26,21],[25,21],[25,21],[25,22],[25,21],[25,22]]
function side(src,i,j,k){
 let d=j===0?1:-1, x=centers[i][j/2],shift=24-x
 let a=blank(),bob=k===2||k===6?-1:0
 const hem=[39,39,39,39,39,41,40,40,40,39][i]
 const spear=(u,y)=>i===0&&((j===0&&u<=18)||(j===2&&u>=30))
 const blade=(u,y)=>i===4&&y>=33&&(j===0?u>=22&&Math.abs(u-y+10)<5:u<=23&&Math.abs(u+y-56)<5)
 
 let phase=k<0?0:k
 if(k<0){shoe(a,24,d,0,false,i,46);shoe(a,24,d,3,true,i,46)}
 else {shoe(a,24,d,(phase+4)%8,false,i,46);shoe(a,24,d,phase,true,i,46)}
 for(let y=0;y<47;y++)for(let u=0;u<48;u++){
 let v=get(src,u,y);if(!v)continue
 if(spear(u,y)&&y>=40)continue
 let weapon=spear(u,y)||blade(u,y)&&j===0
 let edge=hem
 if((u-x)*d<-8)edge+=2
 if(i===9&&j===2&&u<26)edge=43
 if(i===4&&j===0&&blade(u,y)&&y>=36&&u>=24){
  if(y>39)continue
  v=y===39?ink:0x342523ff
 }
 if(i===4&&j===2&&blade(u,y)&&y>=34){
 if(y<39&&u>=14){let line=['001224420','012233310','012222100','015555510','001222210','000111100'][y-33]; if(u<23)v=[ink,0x201c17ff,0x343423ff,0x46442fff,0xc88d47ff,0x523321ff][+line[u-14]]}else continue
 }
 if(y>edge&&!weapon)continue
 if(!weapon&&y===edge&&get(src,u,y+1)&&Math.abs(u-x)>6)v=ink
 let yy=y+bob
 if(weapon&&i===0&&y>=36)yy=y+bob
 set(a,u+shift,yy,v)
 }
 if(i===4){
 // Same blade at a higher guard angle. Far-side sword passes behind the left sleeve.
 let bladeMap=['   00','  030','  0200',' 022440',' 01054440',' 0  0554440','     00554440','       00554440','         0055440','           00000']
 stamp(a,(j===0?21:16)+shift,32+bob,bladeMap,metal,d,j===2)
 }
 // Sleeves pivot at the elbow. Translate the fist with its cuff as one unit.
 let center=[[0,22],[23,22],[26,21],[21,25],[0,25],[22,22],[22,0],[23,24],[24,22],[22,0]][i][j/2]
 if(center && k>=0){
   let swing=[-2,-1,0,1,2,1,0,-1][k]*d
   if(i===2||i===8||i===6||i===9)swing=Math.sign(swing)
   let c=center+shift
   for(let y=30;y<=37;y++){
    let w=y===37?3:4, dx=y===30?0:y<33?Math.sign(swing):swing
    if(!dx)continue
    let saved=[]
    for(let x=c-w;x<c+w;x++)saved.push(get(a,x,y+bob))
    for(let x=c-w;x<c+w;x++)set(a,x,y+bob,0x331d18ff)
    saved.forEach((v,m)=>{if(v)set(a,c-w+m+dx,y+bob,v)})
   }
 }
 if(i===0)require("./spear.cjs")(a,j,bob,set)
 return a
}
function back(src,i,k){
 let a=cut(src,0,0),h=[0,1,2,1,0,1,2,1][k]
 if(!h)return a
 let [l,r]=[[13,33],[12,34],[9,33],[13,34],[11,34],[15,34],[13,32],[14,33],[14,34],[14,34]][i],mid=Math.round((l+r)/2)
 for(let x=k<4?l:mid;x<(k<4?mid:r);x++)for(let y=43-h;y<47;y++)set(a,x,y,y+h<47?get(src,x,y+h):0)
 if(h===2)for(let y=0;y<=23;y++)for(let x=0;x<48;x++){
 if(i===0&&x>=31||i===2&&x>=28||i===6&&x>=29)continue
 set(a,x,y,get(src,x,y+1))
 }
 return a
}
let issues=[]
for(let [i,n] of names.entries()){
 const front=read('../04G-motion'+(i<5?'':'-B')+'/'+n+'.png'),sheet=blank(432,192)
 for(let row=0;row<4;row++){
 let j=row-1,src=row?cut(turns,i*48,j*48):null
 if(src)gear(src,i,j)
 for(let col=0;col<=8;col++){
 let k=col-1,a=row===0?cut(front,48*Math.max(0,k),k<0?0:48):row===2?back(src,i,Math.max(0,k)):side(src,i,j,k)
 let g=groups(a);if(g.length>1)issues.push([n,row,col,g.slice(1).map(o=>o.ps.length)])
 for(let o of g.slice(1))if(o.ps.length<=3)for(let p of o.ps)a.data.writeUInt32BE(0,p*4)
 if(col===0)put(board,a,i*48,row*48)
 put(sheet,a,col*48,row*48)
 }}
 write(sheet,'sheets/'+n+'.png')
}
write(board,'Native.png');console.log(issues.length,JSON.stringify(issues).slice(0,450))
