const {names,read,blank,write,get,cut}=require('../04G-directions/common.cjs'),{execFileSync:run}=require('child_process')
const sheets=names.map(n=>read('sheets/'+n+'.png'))
const fs=require('fs'),root=fs.mkdtempSync('/tmp/turn-')
for(let scale of [1,2,3]){
let W=360*scale,H=148*scale
run('convert',['../../../art/painted/Scenes/town_square/base_sound.png','-crop',W+'x'+H+'+'+(2150-W/2)+'+'+(486-H/2),'+repage','PNG32:'+root+'/base.png'])
let scene=read(root+'/base.png'),file=fs.openSync(root+'/raw','w')
for(let t=0;t<80;t++){
 let f=blank(W,H);scene.data.copy(f.data)
 let row=t/20|0,k=[0,0,0,0,1,2,2,3,4,5,5,6,7,7,7,7,7,7,7,7][t%20]
 for(let [i,a] of sheets.entries()){
  let cx=40+i%5*70,cy=61+(i/5|0)*65
  for(let v=-3;v<=3;v++)for(let u=-16;u<=16;u++)if(u*u/256+v*v/9<=1)
   for(let j=0;j<scale;j++)for(let l=0;l<scale;l++){let p=((scale*(cy+v)+j)*W+scale*(cx+u)+l)*4;for(let c=0;c<3;c++)f.data[p+c]>>=1}
  for(let v=0;v<48;v++)for(let u=0;u<48;u++){
   let color=a.data.readUInt32BE(4*((row*48+v)*384+k*48+u));if(!(color&255))continue
   for(let j=0;j<scale;j++)for(let l=0;l<scale;l++)f.data.writeUInt32BE(color,4*((scale*(cy-47+v)+j)*W+scale*(cx-24+u)+l))
  }
 }
 if(t===26&&scale===2)write(f,root+'/right.png')
 fs.writeSync(file,f.data)
}
fs.closeSync(file)
let args=['-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgba','-s',W+'x'+H,'-r','12','-i',root+'/raw']
if(scale===3)run('ffmpeg',args.concat(['-pix_fmt','yuv420p','-r','24','-crf','14','-movflags','+faststart','SCYLD-Hit.mp4']))
else run('ffmpeg',args.concat(['-filter_complex','split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle','-loop','0',scale===1?'Gameplay-1x.gif':'SCYLD-Hit.gif']))
}
fs.rmSync(root,{recursive:true})
