module.exports=(b,i,r,k=0)=>{
let side=r%2,d=r>=2?-1:1
 let x=side?24+2*d:15,y=33-k
function dot(u,v,c){let X=Math.round(u),Y=Math.round(v);if(X<1||X>46||Y<1||Y>46)throw Error('sword border');b.data.writeUInt32BE(parseInt(c+'ff',16),4*(Y*48+X))}
if(i===0||i===4){
let center=side?24:r===0?13:34
for(let v=12;v<=45;v++)for(let u=-1;u<=1;u++)dot(center+u,v-k,u||v===45?'130f16':'a66739')
let pal=['100d15','ffe8c8','ced4cc','62606a','d29b52','865226']
for(let [v,s] of ['   0','  010','  010',' 01230',' 01230','0212330',' 02330','  000','  040','  050','  040'].entries())for(let u=0;u<s.length;u++)if(s[u]!==' ')dot(center+u-3,v+2-k,pal[+s[u]])
for(let v=-3;v<=2;v++)for(let u=-3;u<=3;u++)if(Math.abs(u)+Math.abs(v)<6)dot(center+u,33+v-k,Math.abs(u)===3||v===-3||v===2?'140e12':v===1?'894825':v===-2?'ffcf93':u===-2||u===1&&v===0?'be643d':'e3945a')
return
}
if(r===2){
 // Forward carry in projection. Preserve the original sleeve and the near edge of the cape.
 const grip=i===3?33:34
 const saved=Buffer.from(b.data)
 require('./blade.cjs')((X,Y,c)=>dot(grip+X,y+Y,c),0,0,-60*Math.PI/180,i===3?'a96035':'f4ae69')
 for(let v=0;v<48;v++)for(let u=0;u<48;u++){
 let off=(v*48+u)*4
 if(saved[off+3]&&v<y-1&&u<=grip+2)saved.copy(b.data,off,off,off+4)
 }
 return
}
for(let j=0;j<6;j++)for(let u=-2;u<=2;u++)dot(x+u-d*Math.floor((5-j)*.5),y+j-6,Math.abs(u)===2?'20151b':j<3?'7e6864':'234639')
require('./blade.cjs')((X,Y,c)=>dot(x+d*X,y+Y,c),0,0,24*Math.PI/180,i===3?'a96035':'f4ae69')
}
