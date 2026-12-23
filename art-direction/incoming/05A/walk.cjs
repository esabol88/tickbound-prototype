const {read,write,blank,names,groups,cut,put}=require('./common.cjs'),assert=require('assert')
const get=(a,x,y)=>a.data.readUInt32BE((y*48+x)*4)
const set=(a,x,y,v)=>{if(x>=0&&x<48&&y>=0&&y<48)a.data.writeUInt32BE(v>>>0,(y*48+x)*4)}
const ink=0x150c11ff
function stamp(a,x,y,map,colors,dir=1,behind=false){
 map.forEach((s,r)=>[...s].forEach((k,c)=>{let xx=x+c*dir;if(k!=' '&&(!behind||!get(a,xx,y+r)))set(a,xx,y+r,colors[+k])}))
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
let src=read('Base.png')
let turns=blank(240,192);for(let [i,name] of names.entries()){
 let sheet=blank(432,192)
 for(let r=0;r<4;r++){
 let a=cut(src,48*i,48*r)
 let idle=cut(a,0,0);if(i>=3)require("./equip.cjs")(idle,i,r);put(sheet,idle,0,48*r);put(turns,idle,48*i,48*r)
 for(let k=0;k<8;k++){
 let b=blank(),bob=[0,0,1,0,0,0,1,0][k]
 if(r%2){
 let d=r===1?1:-1
 shoe(b,24,d,(k+4)%8,false,i,46);shoe(b,24,d,k,true,i,46)
 }
 for(let y=0;y<47;y++)for(let x=0;x<48;x++){
 let v=get(a,x,y);if(!v)continue
 let h=bob
 if(r%2){if(y>=39&&!(i===0&&Math.abs(x-24)<=1)&&!(i===4&&(r===1?1:-1)*(x-24)>5)&&!(i===3&&Math.abs(x-24)<4&&(v>>>24)>130))continue}
 else if(y>=36)h=Math.round(bob*(46-y)/10+(Math.max(0,Math.sin((k+(x<24?0:4))*Math.PI/4))*3*(y-36)/10))
 set(b,x,y-h,v)
 }
 if(i>=3)require("./equip.cjs")(b,i,r,bob)
 let g=groups(b);for(let z of g.slice(1)){assert(z.ps.length<7);for(let p of z.ps)b.data.writeUInt32BE(0,4*p)}
 put(sheet,b,48*(k+1),48*r)
 }}
 write(sheet,'walk/'+name+'.png')
}
write(turns,'Turns.png')
