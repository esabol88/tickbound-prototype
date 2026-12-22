const {read,write,blank,names,groups,cut,put}=require('./common.cjs')
const {execFileSync:exec}=require('child_process'),{PNG}=require('pngjs')
let all=blank(480,144)
for(let batch of [0,1]){
let a=read('sources/'+(batch?'B':'A')+'.png')
for(let {l,t,r,b,ps} of groups(a).slice(0,15)){
let i=Math.floor((l+r)/640)+batch*5,j=Math.floor((t+b)/648)
let c=blank(r-l+1,b-t+1)
for(let p of ps)c.data.writeUInt32BE(a.data.readUInt32BE(p*4),4*((Math.floor(p/a.width)-t)*c.width+p%a.width-l))
let f=PNG.sync.read(exec('convert',['png:-','-filter','Lanczos','-resize','x44','-unsharp','0x0.7+0.85+0','-channel','A','-threshold','45%','+channel','-gravity','south','-background','none','-extent','48x47','-gravity','north','-extent','48x48','PNG32:-'],{input:PNG.sync.write(c)}))
put(all,f,i*48,j*48)
}}
write(all,'sources/turns.png')
