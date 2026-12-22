const {names,read,blank,cut,put,write,groups}=require('../04G-directions/common.cjs')
const assert=require('assert'),fs=require('fs')
let board=blank(480,192)
for(let [i,n] of names.entries()){
 const walk=read('../04G-directions/sheets/'+n+'.png'),front=read('../04G-motion'+(i<5?'':'-B')+'/'+n+'.png'),sheet=blank(384,192)
 for(let r=0;r<4;r++)for(let k=0;k<8;k++){
 let a=cut(walk,0,r*48),b=blank(),d=[0,1,0,-1][r],drop=[0,1,2,3,3,2,1,0][k],lean=[0,0,1,2,2,1,0,0][k]
 if(!r)b=cut(front,k*48,96)
 else for(let y=0;y<48;y++)for(let x=0;x<48;x++){
 let pole=!i&&d&&Math.abs(x-24)<=1&&y<45
 let dx=pole?0:y<40?d*(i===0?0:Math.round(lean*Math.min(1,(39-y)/9))):Math.sign(x-23.5)*Math.round(lean*(y-39)/7)
 let sy=pole?y-drop:y<37?y-drop:y-Math.round(drop*Math.max(0,45-y)/8)
 if(sy<0||x-dx<0||x-dx>=48)continue
 let v=a.data.readUInt32BE(4*(sy*48+x-dx))
 b.data.writeUInt32BE(v,4*(48*y+x))
 }
 let g=groups(b)
 if(g.length>1){for(let z of g.slice(1)){assert(z.ps.length<=6);for(let j of z.ps)b.data.writeUInt32BE(0,j*4)}g=groups(b)}
 if(g.length!==1||g[0].l===0||g[0].r===47||g[0].b===47||g[0].t===0)throw Error([n,r,k].join(" "))
 if(k===0||k===7)assert(a.data.equals(b.data),n)
 put(sheet,b,k*48,r*48);if(k===4)put(board,b,i*48,r*48)
 }
 write(sheet,'sheets/'+n+'.png')
}
write(board,'Guard.png')
