// Captain 04G attack sheet blade geometry with a 16 px guard-to-tip span.
module.exports=function(dot,x,y,angle,skin='f4ae69'){
const dx=Math.cos(angle),dy=Math.sin(angle),D='140e19',M='b9bdcf',G='ffc860',L='fff3cb',B='914526'
function stroke(p,q,a,b,w,c){let m=2*Math.ceil(Math.hypot(q-p,b-a))||1;for(let j=0;j<=m;j++){let u=p+(q-p)*j/m,v=a+(b-a)*j/m;for(let h=-w;h<=w;h++)for(let l=-w;l<=w;l++)if(h*h+l*l<=w*w+.3)dot(x+u*dx-v*dy+h,y+u*dy+v*dx+l,c)}}
 stroke(-4,20,0,0,2,D);stroke(5,18,0,0,1,M);stroke(5,20,-1,0,0,L);stroke(4,4,-4,4,1,D);stroke(4,4,-4,4,0,G);stroke(-4,2,0,0,0,B)
for(let h=-2;h<=2;h++)for(let u=-3;u<=3;u++)if(Math.abs(u)+Math.abs(h)<5)dot(x+u,y+h,Math.abs(u)===3||Math.abs(h)===2?D:h===1?'924828':h===-1?'ffdc9d':skin)
}
