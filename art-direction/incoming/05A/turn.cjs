const {groups,read,write,put,blank}=require('./common.cjs')
let a=read('Source.png'),out=blank(240,192)
for(let {l,r,t,b} of groups(a).slice(0,20)){
let i=Math.floor((l+r)/560),row=Math.floor((b+t)/560),f=blank(),scale=[44,42,41,43,45][i]/(b-t+1)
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
if(i===0&&row%2){
 let d=row===1?1:-1
 function p(x,y,c){f.data.writeUInt32BE(c?parseInt(c+'ff',16):0,4*(48*y+24+d*x))}
 for(let y=2;y<=46;y++)for(let x=(y<10?6:y<23?9:y<38?8:6);x<18;x++)p(x,y,0)
 for(let y=10;y<23;y++)p(9,y,"1a0c12")
 for(let y=2;y<46;y++)for(let x=-1;x<=1;x++)p(x,y,x||y===45?'120b10':'ac6228')
 for(let [r,line] of ['   0','  010','  010',' 01230',' 01230','0212330',' 02330','  000','  040','  050'].entries())for(let x=0;x<line.length;x++)if(line[x]!==' ')p(x-3,r+2,['160e16','fff3dc','b8a6a6','625561','f6bb55','854518'][line[x]])
 for(let y=30;y<36;y++)for(let x=-3;x<=3;x++)p(x,y,Math.abs(x)===3||y===30||y===35?'1c1015':y===31?'ffd093':y===34?'a55230':'ea9054')
}
if(row===2&&i<3)for(let y=0;y<48;y++)for(let x=0;x<24;x++){let j=4*(y*48+x),k=4*(y*48+47-x),v=f.data.readUInt32BE(j);f.data.writeUInt32BE(f.data.readUInt32BE(k),j);f.data.writeUInt32BE(v,k)}
for(let g of groups(f).slice(1)){if(g.ps.length>6)console.log(i,row,g.ps.length);for(let p of g.ps)f.data.writeUInt32BE(0,4*p)}
if(i>=3){for(let y=34;y<=46;y++)for(let x=0;x<48;x++){let q=4*(48*y+x),v=f.data[q];if(f.data[q+3]&&v>92&&f.data[q+2]>70&&Math.abs(v-f.data[q+2])<70)f.data.writeUInt32BE(0x522a1bff,q)}}
put(out,f,i*48,row*48)
}
write(out,'Base.png')
