const {names,blank,read,write,put,cut,groups}=require('../04G-directions/common.cjs'),assert=require('assert')
const board=blank(480,512),rad=Math.PI/180
for(let [i,n] of names.entries()){
 const src=read('../04G-directions/sheets/'+n+'.png'),sheet=blank(960,128)
 for(let r=0;r<2;r++)for(let k=0;k<10;k++){
 let s=r?-1:1,a=cut(src,0,r?144:48),b=blank(96,64),D='160f18',leather='532d20',trim='95603c',skin=i===9?'aa5d35':'f3a960',cloth=['514451','8d2133','663621','882527','453533','62572a','635831','955627','6a3924','922032'][i]
 let get=(x,y)=>x<0||x>=48||y<0||y>=48?0:a.data.readUInt32BE((y*48+x)*4)
 function dot(x,y,c){let X=48+s*Math.round(x),Y=16+Math.round(y);assert(X>0&&X<95&&Y>0&&Y<63,[i,r,k,X,Y].join());b.data.writeUInt32BE(typeof c==='string'?parseInt(c+'ff',16):c,4*(96*Y+X))}
 function line(x,y,u,v,w,c){let m=Math.ceil(Math.hypot(x-u,y-v)*2)||1;for(let j=0;j<=m;j++)for(let h=-w;h<=w;h++)for(let l=-w;l<=w;l++)if(h*h+l*l<=w*w+.25)dot(x+(u-x)*j/m+h,y+(v-y)*j/m+l,c)}
 let t=[0,7,15,18,16,25,40,60,78,87][k]*rad,h=[0,15,25,32,33,40,53,68,80,91][k]*rad
 let px=[0,0,-1,-2,-2,-2,-1,0,0,0][k],py=[35,36,38,40,41,41,40,38,37,37][k]
 let hx=px+11*Math.sin(t),hy=py-11*Math.cos(t)
 let art=[],low=-100
 for(let head of [false,true]){
 let theta=head?h:t,c=Math.cos(theta),d=Math.sin(theta)
 for(let y=-10;y<65;y++)for(let x=-40;x<45;x++){
 let u=x-(head?hx:px),v=y-(head?hy:py),X=Math.round(24+s*(u*c+v*d)),Y=Math.round((head?24:35)-u*d+v*c)
 if(head?Y>(k>=6?28-Math.max(0,Math.abs(X-24)-5):24):Y<23||Y>38+Math.max(0,Math.min(5,k-4)-Math.floor(Math.abs(X-24)/3)))continue
 let q=s*(X-24)
 if(!i&&Math.abs(q)<(Y<14?4:2))X=Y<6?-1:24+s*(q<0?-4:4)
 if(i===4&&Y>32&&q>4)continue
 if(k>=6&&!head&&q< -7&&Y>31&&-q>14-(Y-31)*.83)continue
 let z=get(X,Y)
 if(!(z&255))continue
 if(!head&&Y>=31&&q>=-7&&q<6&&(z>>>24)>165&&((z>>>16)&255)>82)z=0x583324ff
 art.push([x,y,z,head]);low=Math.max(low,y)
 }}
 let shift=Math.min(0,46-low)
 if(k>=8)shift=46-low
 py+=shift;hy+=shift
 if(k===0)put(b,a,24,16)
 else{
 if(k<6){
 // The trailing boot plants on the kneel and stays there as the torso falls forward.
 const rear=[0,-5,-8,-10,-12,-12,-12,-12,-12,-12][k]
 const knee=[0,5,6,6,6,5,3,1,-1,-2][k]
 function leg(x,y,u,v){for(let [w,col] of [[3,D],[2,leather],[1,trim]])line(x,y,u,v,w,col)}
 if(k<5){leg(px,py,knee,40);leg(knee,40,7,43)}
 else{leg(px,Math.max(py,38),knee,42);leg(knee,42,knee-5,43)}
 let joint=[0,-4,-4,-5,-5,-5,-5,-6,-6,-6][k]
 for(let [w,col] of [[4,D],[3,cloth],[1,leather]])line(px,Math.min(42,Math.max(37,py)),joint,42,w,col)
 line(joint,43,rear,43,3,D);line(joint,43,rear,43,2,leather)
 line(joint-1,42,rear,42,0,trim)
 let toe=[0,1,0,-1,-1,-1,-1,-2,-2,-2][k]
 line(rear,43,rear+toe,40,2,D);line(rear,43,rear+toe,40,1,leather)
 line(rear+toe,40,rear+toe,41,0,trim)
 line(rear-1,45,joint,45,0,'362028')
 }else require("../04G-collapse/fold.cjs")(i,k,dot)
 if(k<6)for(let [x,y,c] of art)dot(x,y+shift,c)
 else {
 // Profile from the rear hem to the collar. Lower one row at a time on landing.
 const edge=[42,41,39,38,37,36,35,34,33,32,32,31,30,30,29,29,29,29,29,30,30,31,32]
 const highlight=['88737a','cf393c','985534','bf4533','805140','877343','756945','b97338','915032','bf322c'][i]
 for(let x=-15;x<=7;x++){
 let y=edge[x+15]-Math.round([3,2,1,0][k-6]*Math.min(1,(x+15)/13))
 for(let j=y;j<=41;j++){
 const q=4*((j+16)*96+48+s*x)
 if(j===y)dot(x,j,D)
 else if(j===y+1&&x>=-9)dot(x,j,highlight)
 else if(!b.data[q+3]||j<=y+2)dot(x,j,cloth)
 }
 }
 for(let x=-3;x<=8;x++){const top=25+Math.round((x-6)**2/15)+k-6;for(let y=top;y<=36;y++){if(!b.data[4*((y+16)*96+48+s*x)+3])dot(x,y,y===top?D:cloth)}}
 for(let [x,y,c,head] of art)if(head||x>7)dot(x,y+shift,c)
 }
 if(k>=6){for(let x=-12;x<=5;x++){let top=([39,38,37,36,35,34,33,32,32,31,30,30,29,29,29,29,29,29][x+12])-Math.round((9-k)*Math.min(1,(x+12)/10));for(let y=-15;y<top;y++)dot(x,y,0);dot(x,top,D);for(let y=top+1;y<=35;y++)if(!b.data[4*((y+16)*96+48+s*x)+3])dot(x,y,cloth)}}
 if(k>=6)for(let x=6;x<=10;x++){let top=20+k-x+5-Math.floor((x-5)**2/3);for(let y=-15;y<top;y++)dot(x,y,0);if(b.data[4*((top+16)*96+48+s*x)+3])dot(x,top,D)}
 let ax=px+8*Math.sin(t),ay=py-8*Math.cos(t)+(k>=7?3:0),hand=[0,3,6,7,6,10,12,13,15,18][k],bottom=[0,35,37,40,43,43,43,43,43,43][k],ex=k>=6?hand-5:hand-6,ey=Math.min(43,ay+7)
 if(i===4&&k<=3){hand=[0,r?4:-1,r?6:2,6][k];bottom=[0,34,37,40][k];ex=hand-3}
 if(!i){let angle=[0,12,30,52,68,78,86,90,90,90][k]*rad,dx=Math.sin(angle),dy=-Math.cos(angle),yy=Math.min(bottom,45-10*Math.cos(angle)),xx=hand-Math.min(8,Math.max(0,k-4)*2)
 line(xx-10*dx,yy-10*dy,xx+30*dx,yy+30*dy,1,D);line(xx-10*dx,yy-10*dy,xx+30*dx,yy+30*dy,0,trim)
 line(xx+24*dx,yy+24*dy,xx+27*dx,yy+27*dy,2,D);line(xx+24*dx,yy+24*dy,xx+28*dx,yy+28*dy,1,'d8c7ae');bottom=Math.round(yy)}
 for(let [w,col] of [[3,D],[2,cloth],[1,trim]]){line(ax,ay,ex,ey,w,col);line(ex,ey,hand,bottom,w,col)}
 if(i===4&&k<=3){let tip=[0,r?18:12,14,12][k];for(let [w,c] of [[2,D],[1,"bdb4ba"],[0,"fff0d5"]])line(hand+1,bottom,tip,42,w,c)}
 line(hand-1,bottom,hand+2,bottom,2,D);line(hand-1,bottom,hand+2,bottom,1,skin);dot(hand,bottom-1,'ffe3ad')
 }
 if([0,4,9].includes(k))b=cut(read('../04G-collapse/sheets/'+n+'.png'),k*96,r*64,96,64);let g=groups(b);for(let z of g.slice(1)){assert(z.ps.length<9,[n,k,z.ps.length].join());for(let j of z.ps)b.data.writeUInt32BE(0,j*4)}
 assert(groups(b)[0].b===62,[n,k].join())
 put(sheet,b,(9-k)*96,r*64)
 if([4,9].includes(k))put(board,b,i%5*96,(Math.floor(i/5)+2*(k===9)+4*r)*64)
 }
 write(sheet,'rise/'+n+'.png')
}
write(board,'Rise-poses.png')
