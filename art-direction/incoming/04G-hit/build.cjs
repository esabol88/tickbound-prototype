const {names,read,blank,cut,put,write,groups}=require('../04G-directions/common.cjs')
const assert=require('assert')
const board=blank(480,192)
for(let [i,n] of names.entries()){
 let src=read('../04G-directions/sheets/'+n+'.png'),sheet=blank(384,192)
 for(let r=0;r<4;r++){
 let a=cut(src,0,48*r),dir=[-1,-1,1,1][r],side=r%2
 for(let k=0;k<8;k++){
 let b=blank(),lean=(side?[0,2,5,4,2,-1,-1,0]:[0,1,2,2,1,-1,0,0])[k],dip=(r===2?[0,1,3,4,3,2,1,0]:[0,0,-1,0,2,3,1,0])[k]
 let box=groups(a)[0];lean=Math.min(lean,dir<0?box.l-1:46-box.r)
 if(groups(a)[0].t<2)dip=Math.max(dip,0)
 for(let y=0;y<48;y++){
 let offset=dir*Math.round(lean*Math.min(1,Math.max(0,(42-y)/22)))
 if(i===0&&side)offset=dir*Math.round(lean*(42-Math.min(y,42))/40)
 let sy=y-Math.round(dip*Math.min(1,Math.max(0,(42-y)/10)))
 if(sy<0||sy>=48)continue
 for(let x=0;x<48;x++){
 let q=4*(sy*48+x)
 if(!a.data[q+3])continue
 assert(x+offset>0&&x+offset<47)
 let w=4*(48*y+x+offset)
 a.data.copy(b.data,w,q,q+4)
 if(k===1)for(let c=0;c<3;c++)b.data[w+c]=Math.round(.57*a.data[q+c]+.43*[255,184,122][c])
 }}
 let g=groups(b)
 if(g.length!==1||g[0].t===0||g[0].b>=47)throw Error([n,r,k].join(" "))
 for(let j=42*192+3;j<a.data.length;j+=4)assert.equal(a.data[j],b.data[j])
 if(!k||k===7)assert(a.data.equals(b.data))
 put(sheet,b,k*48,r*48);if(k===2)put(board,b,i*48,r*48)
 }}
 write(sheet,'sheets/'+n+'.png')
}
write(board,'Recoil.png')
