const {groups,read,write,put,blank}=require('./common.cjs')
let a=read('Source.png'),out=blank(240,192)
for(let {l,r,t,b} of groups(a).slice(0,20)){
let i=Math.floor((l+r)*2.5/a.width),row=Math.floor((b+t)*2/a.height),f=blank(),scale=[42,41,43,45,41][i]/(b-t+1)
for(let y=1;y<=46;y++)for(let x=1;x<=46;x++){
let X=(x-23.5)/scale+(l+r)/2,Y=b+(y-46.5)/scale
if(Y<t-1||X<l-1||X>r+1)continue
let v=[0,0,0],weight=0
for(let u=-1;u<=1;u++)for(let j=-1;j<=1;j++){
let q=4*(Math.round(Y+j)*a.width+Math.round(X+u)),w=a.data[q+3]/255
weight+=w;for(let c=0;c<3;c++)v[c]+=w*a.data[q+c]}
if(weight<4)continue
let q=4*(48*y+x)
for(let c=0;c<3;c++)f.data[q+c]=Math.min(255,Math.round(Math.max(0,v[c]/weight*1.14-12)/8)*8)
f.data[q+3]=255
}
// finish
for(let g of groups(f).slice(1)){if(g.ps.length>6)console.log(i,row,g.ps.length);for(let p of g.ps)f.data.writeUInt32BE(0,4*p)}
if(row===2&&(i===1||i===2))for(let y=0;y<48;y++)for(let x=0;x<24;x++){let j=4*(y*48+x),k=4*(y*48+47-x),v=f.data.readUInt32BE(j);f.data.writeUInt32BE(f.data.readUInt32BE(k),j);f.data.writeUInt32BE(v,k)}
put(out,f,i*48,row*48)
}
write(out,'Base.png')
