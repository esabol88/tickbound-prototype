module.exports=(b,i,r,k=0)=>{
let side=r%2,d=r>=2?-1:1
if(r===2)d=1;let x=side?24+2*d:r===2?34:15,y=(r===2?27:33)-k
if(r===2)for(let v=31;v<=36;v++)for(let u=30;u<=38;u++){let q=4*(v*48+u);if(b.data[q]>150&&b.data[q+1]>80)b.data.writeUInt32BE(0x532621ff,q)}
function dot(u,v,c){let X=Math.round(u),Y=Math.round(v);if(X<1||X>46||Y<1||Y>46)throw Error('sword border');b.data.writeUInt32BE(parseInt(c+'ff',16),4*(Y*48+X))}
for(let j=0;j<6;j++)for(let u=-2;u<=2;u++)dot(x+u-d*Math.floor((5-j)*.5),y+j-6,Math.abs(u)===2?'20151b':j<3?'7e6864':'683434')
require('./blade.cjs')((X,Y,c)=>dot(x+d*X,y+Y,c),0,0,(r===2?60:24)*Math.PI/180,i===4?'a96035':'f4ae69')
}
