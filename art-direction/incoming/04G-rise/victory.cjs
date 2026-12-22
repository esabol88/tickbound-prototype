const {names,blank,read,write,put,cut,groups}=require('../04G-directions/common.cjs'),assert=require('assert')
let proof=blank(480,256)
for(let [i,n] of names.entries()){
 let sheet=blank(960,128),base=read('../04G-collapse/sheets/'+n+'.png')
 for(let r=0;r<2;r++)for(let k=0;k<10;k++){
 let b=cut(base,0,r*64,96,64),s=r?-1:1,D='130d17',cloth=['584b55','a31f31','633420','933126','503634','65512c','65522d','a6612b','6a3924','932035'][i],skin=i===9?'b3693d':'f2ac64'
 function pos(x,y){return ((16+Math.round(y))*96+48+s*Math.round(x))*4}
 function dot(x,y,c){b.data.writeUInt32BE(parseInt(c+'ff',16),pos(x,y))}
 function line(x,y,u,v,w,c){let l=Math.ceil(Math.hypot(x-u,y-v)*2)||1;for(let j=0;j<=l;j++)for(let a=-w;a<=w;a++)for(let h=-w;h<=w;h++)if(a*a+h*h<=w*w)dot(x+(u-x)*j/l+a,y+(v-y)*j/l+h,c)}
 let m=[0,1,2,3,4,5,4,3,1,0][k]
 if(m){
 if(i===0){
 const lift=[0,1,3,6,8,9][m]
 for(let y=1;y<=44;y++)for(let x=-3;x<=3;x++)if(y<=14||Math.abs(x)<=1||y>=30&&y<=35){
 let q=pos(x,y),c=y<7||y>=40?0:b.data.readUInt32BE(pos(x<0?-4:4,y));b.data.writeUInt32BE(c,q)}
 line(0,12-lift,0,44-lift,1,D);line(0,12-lift,0,43-lift,0,'b86b32')
 line(0,6-lift,0,9-lift,3,D);line(0,2-lift,0,6-lift,1,D);line(0,4-lift,0,9-lift,1,'d4c8cc');line(0,4-lift,0,8-lift,0,'fff3ce');line(-1,12-lift,1,12-lift,0,'ffc960')
 }else{
 for(let y=30;y<=39;y++)for(let x=-10;x<8;x++){let q=pos(x,y);if(b.data[q]>140&&b.data[q+1]>70)dot(x,y,y<35?'53291c':'352022')}
 }
 let quiet=[5,7,8].includes(i),blade=i===4
 let x=i===0?0:(quiet?[0,4,6,8,9,9]:[0,4,9,13,15,15])[m],y=i===0?[0,32,30,27,25,24][m]:(quiet?[0,34,33,31,29,28]:[0,34,31,26,19,14])[m]
 let ex=i===0?-4:quiet?1:[0,-1,2,6,9,9][m],ey=i===0?31:quiet?34:[0,32,33,31,28,24][m]
 if(blade){
 for(let v=32;v<42;v++)for(let u=r?6:5;u<=21;u++)if(u>=(v-32)*.9)b.data.writeUInt32BE(0,pos(u,v))
 let t=[0,20,2,-22,-51,-69][m]*Math.PI/180,dx=Math.cos(t),dy=Math.sin(t)
 for(let [w,c] of [[2,D],[1,'bcb1b7'],[0,'fff1d7']])line(x+dx*4,y+dy*4,x+dx*20,y+dy*20,w,c)
 line(x+dx*4-dy*4,y+dy*4+dx*4,x+dx*4+dy*4,y+dy*4-dx*4,1,'bc783a')
 }
 for(let [w,c] of [[3,D],[2,cloth],[1,'925136']]){line(0,27,ex,ey,w,c);line(ex,ey,x,y,w,c)}
 line(x-1,y,x+1,y,2,D);line(x-1,y,x+1,y,1,skin);line(x-1,y-1,x+1,y-1,0,'ffdb9a');line(x-1,y+1,x+1,y+1,0,'9c5030')
 }
 let gs=groups(b);for(let g of gs.slice(1)){assert(g.ps.length<10);for(let p of g.ps)b.data.writeUInt32BE(0,p*4)}
 put(sheet,b,96*k,r*64)
 if(k===5)put(proof,b,i%5*96,((i/5|0)+r*2)*64)
 }
 write(sheet,'victory/'+n+'.png')
}
write(proof,'Victory.png')
