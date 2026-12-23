const {names,read,blank,write,put,cut}=require('./common.cjs'),fs=require('fs'),run=require('child_process').execFileSync
let set=['walk','hit','collapse'].map(dir=>names.map(n=>read(dir+'/'+n+'.png')))
let W=384,H=88
run('convert',['../../../art/painted/Scenes/town_square/base_sound.png','-crop','384x88+1958+442','+repage','PNG32:/tmp/sq.png'])
let bg=read('/tmp/sq.png'),file=fs.openSync('/tmp/05raw','w')
for(let r of [0,1,2,3]){
let side=r%2
for(let t=0;t<(side?56:28);t++){
 let f=blank(W,H);bg.data.copy(f.data)
 let id=t<28?0:t<38?1:2,k=id===0?(t<3||t>=27?0:1+Math.floor((t-3)*2/3)%8):id===1?[1,2,2,3,4,5,5,6,7,7][t-28]:[0,1,2,3,4,4,4,5,6,7,8,9][t-38]??9
 for(let i=0;i<5;i++){
 let a=set[id][i],w=id===2?96:48,h=id===2?64:48,x=48+i*72+(side?(2-r)*Math.min(12,Math.max(-12,t-15)):0),y=68+(side?0:(1-r)*Math.round(Math.min(12,Math.max(-12,t-15))*.7))
 for(let u=-15;u<=15;u++)for(let v=-2;v<=2;v++)if(u*u+v*v*40<=225)for(let c=0;c<3;c++)f.data[((y+v)*W+x+u)*4+c]>>=1
 for(let j=0;j<h;j++)for(let l=0;l<w;l++){
 let p=a.data.readUInt32BE(4*(((id===2?r>>1:r)*h+j)*a.width+k*w+l))
 if(p&255)f.data.writeUInt32BE(p,4*((y-h+1+j)*W+x-w/2+l))
 }}
 fs.writeSync(file,f.data)
}}
fs.closeSync(file)
run('ffmpeg',['-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgba','-s','384x88','-r','12','-i','/tmp/05raw','-filter_complex','scale=1152:264:flags=neighbor,split[a][b];[a]palettegen[p];[b][p]paletteuse=dither=none','-loop','0','SCYLD-05A.gif'])
