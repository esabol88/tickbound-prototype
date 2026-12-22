const {read,write,blank,put,cut,names,groups}=require('../04G-directions/common.cjs'),assert=require('assert')
let board=blank(480,256)
const types=['spear','sword','axe','staff','sword','push','bow','push','sword','spear']
for(let [i,n] of names.entries()){
 let source=read('../04G-directions/sheets/'+n+'.png'),sheet=blank(960,128),type=types[i]
 for(let r=0;r<2;r++)for(let k=0;k<10;k++){
 let s=r?-1:1,a=cut(source,0,48*(r?3:1)),b=blank(96,64),D='140e19',G='ffc860',B='914526',L='fff3cb',M='b9bdcf',S='625569',H='ffb669'
 function dot(x,y,c){x=48+s*Math.round(x);y=16+Math.round(y);assert(x>0&&x<95&&y>0&&y<63,[n,k,x,y].join(' '));b.data.writeUInt32BE(parseInt(c+'ff',16),4*(96*y+x))}
 function line(x,y,u,v,w,c){let steps=Math.max(1,Math.ceil(Math.hypot(x-u,y-v)*2));for(let j=0;j<=steps;j++)for(let h=-w;h<=w;h++)for(let l=-w;l<=w;l++)if(h*h+l*l<=w*w+.3)dot(x+(u-x)*j/steps+h,y+(v-y)*j/steps+l,c)}
 let lean=[0,-1,-3,-3,0,5,6,4,1,0][k],dip=[0,1,2,1,0,1,3,3,1,0][k]
 for(let y=0;y<48;y++)for(let x=0;x<48;x++){
 let Y=y-Math.round(dip*Math.min(1,Math.max(0,(42-y)/10))),X=x,u=s*(x-24)
 if(Y<0)continue
 if(i===0&&Y<45&&Math.abs(u)<(Y<15?4:2))X=Y<6?0:24+s*(u<0?-4:4)
 if(i===2&&Y<25&&u< -10&&Y>6)continue
 if(i===4&&Y>=33&&Y<=40&&u>(r?6:4)+(Y-33)*.85)continue
 if(i===8&&r&&Y>=29&&Y<=36&&u>6)continue
 if(i===4&&Y>=33&&Y<=41&&u>0&&u>=(Y-33)*0.9)continue
 let c=a.data.readUInt32BE(4*(Y*48+X));if(Y>=31&&Y<=38&&u>=-7&&u<6&&(c>>>24)>165&&((c>>>16)&255)>82)c=0x563126ff;if(c&255)dot(u+Math.round(lean*Math.min(1,Math.max(0,(42-y)/19))),y,c.toString(16).padStart(8,'0').slice(0,6))
 }
 const arm=(x,y,far=false)=>{
 let tx=lean+1,ty=27+dip,ex=(x+tx)/2-2,ey=(y+ty)/2+3
 if((type==="axe"||type==="sword")&&k>=5&&k<9){ex=tx+(x-tx)*.42-1;ey=y-[1,2,2,1,0][k-5]}
 let cloth=['675860','992534','733c29','933128','48323a','635535','55472d','a7602d','653c32','992534'][i]
 for(let [w,c] of [[3,D],[2,cloth],[1,far?B:'a87653']]){line(tx,ty,ex,ey,w,c);line(ex,ey,x,y,w,c)}
 }
 function fist(x,y){line(x-1,y,x+1,y,2,D);line(x-1,y,x+1,y,1,B);line(x-1,y-1,x+1,y-1,1,H);dot(x-1,y-2,L)}
 let x=[3,2,0,1,6,17,17,13,6,3][k],y=[33,31,27,23,25,31,31,30,30,33][k]
 if(type==='spear'){
 x=[0,-1,-3,-3,0,10,12,8,2,0][k];y=[33,32,31,30,29,31,31,30,32,33][k]
 let t=[-90,-75,-43,-17,-6,0,1,-9,-46,-90][k]*Math.PI/180,dx=Math.cos(t),dy=Math.sin(t)
 function rod(p,q,w,c){line(x+p*dx,y+p*dy,x+q*dx,y+q*dy,w,c)}
 if(k>1&&k<8)arm(x+9*dx,y+9*dy,true)
 arm(x,y);rod(-11,30,1,D);rod(-10,28,0,B);rod(20,22,0,G);rod(24,27,3,D);rod(27,29,2,D);rod(24,27,2,M);rod(28,29,1,M);rod(24,30,0,L)
 if(k>1&&k<8)fist(x+9*dx,y+9*dy)
 fist(x,y)
 }else if(type==='push'){
 let p=[3,5,6,5,8,19,19,12,7,3][k]
 for(let j of [1,0]){let X=p+j*3,Y=y-j*4;arm(X,Y,j);fist(X,Y);if(k>=4&&k<=7){line(X+1,Y,X+1,Y-5,1,D);line(X+1,Y,X+1,Y-4,0,H)}}
 }else if(type==='bow'){
 let X=[9,10,12,13,14,16,17,15,12,9][k],Y=[31,28,25,23,24,26,26,26,29,31][k],pull=[4,6,11,16,18,4,4,4,4,4][k]
 arm(X,Y,true)
 for(let j of [-1,1]){
 line(X-pull,Y,X-5,Y+12*j,0,M)
 for(let [w,c] of [[1,D],[0,G]]){line(X,Y,X-1,Y+j*7,w,c);line(X-1,Y+j*7,X-5,Y+j*12,w,c)}
 }
 fist(X,Y);arm(X-pull-(k===5?13:0),Y);fist(X-pull-(k===5?13:0),Y)
 if(k<6||k===9){let z=k===5?20:X-pull;line(z,Y,z+23,Y,1,D);line(z,Y,z+23,Y,0,L);line(z+21,Y-1,z+21,Y+1,0,M)}
 }else{
 const blade=type==="sword"||type==="axe"
 if(blade){x=[3,2,0,1,6,17,16,11,6,3][k];y=[33,31,27,23,25,31,33,34,34,33][k]}
 const angles=type==="staff"?[-80,-76,-62,-44,-30,-8,4,15,-40,-80]:type==="axe"?[14,-28,-102,-128,-68,-10,7,13,14,14]:[24,-28,-102,-128,-68,-10,12,21,24,24]
 let t=angles[k]*Math.PI/180
 let dx=Math.cos(t),dy=Math.sin(t)
 function stroke(p,q,a,b,w,c){line(x+p*dx-a*dy,y+p*dy+a*dx,x+q*dx-b*dy,y+q*dy+b*dx,w,c)}
 arm(x,y)
 if(type==='sword'){
 stroke(-4,20,0,0,2,D);stroke(5,18,0,0,1,M);stroke(5,20,-1,0,0,L);stroke(4,4,-4,4,1,D);stroke(4,4,-4,4,0,G);stroke(-4,2,0,0,0,B)
 }else{
 stroke(-8,20,0,0,1,D);stroke(-7,19,0,0,0,B);stroke(16,18,0,0,0,G)
 if(type==='axe'){stroke(14,18,-2,1,3,D);stroke(12,20,5,5,2,D);stroke(14,18,0,1,2,S);stroke(12,20,5,5,1,M);stroke(13,19,6,6,0,L)}
 }
 fist(x,y)
 }
 let g=groups(b)
 if(g.length>1)for(let o of g.slice(1)){if(i===6&&k===5&&o.l+o.r!==96&&o.ps.length>20)continue;assert(o.ps.length<=12);for(let j of o.ps)b.data.writeUInt32BE(0,j*4)}
 put(sheet,b,k*96,r*64)
 if(k===5)put(board,b,i%5*96,(Math.floor(i/5)+2*r)*64)
 }
 for(let r=0;r<2;r++)assert(cut(sheet,0,64*r,96,64).data.equals(cut(sheet,864,64*r,96,64).data))
 write(sheet,'sheets/'+n+'.png')
}
write(board,'Contact.png')
