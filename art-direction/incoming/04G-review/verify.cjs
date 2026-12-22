const fs=require('fs'),vm=require('vm'),{PNG}=require('pngjs'),assert=require('assert')
let controls={},count=0,frames=[]
class Image{decode(){this.png=PNG.sync.read(Buffer.from(this.src.split(',')[1],'base64'))}}
let g={fillRect(){},scale(){},drawImage(a,x,y,w,h,X,Y){let p=a.png;assert(x>=0&&y>=0&&x+w<=p.width&&y+h<=p.height&&X>=0&&Y>=0&&X+w<=112&&Y+h<=80);count++
if(this.record){let f=new PNG({width:112,height:80});PNG.bitblt(p,f,x,y,w,h,X,Y);frames.push(f)}}}
let document={getElementById(id){return controls[id]??={add(){},value:id==='zoom'?'3×':id==='actor'?'Captain':'Right',selectedIndex:0,getContext:()=>g}}}
let src=fs.readFileSync('SCYLD-Review.html','utf8').split('<script>')[1].split('</script>')[0]
vm.runInNewContext(src+'\n'+`for(let n of names)for(let face of ['Left','Right'])for(let j=0;j<10;j++){$('actor').value=n;$('side').value=face;$('mode').selectedIndex=j;setup();g.record=j===0&&((n==='Captain'&&face==='Right')||(n==='Beorn'&&face==='Left')||(n==='Garmund'&&face==='Right'));for(let i=0;i<seq.length;i++){tick=i;draw()}g.record=false}`,{document,g,Image,Option:class{},requestAnimationFrame(){}})
console.log(count,frames.length)
let len=frames.length/3
for(let i=0;i<len;i++){
let a=new PNG({width:336,height:80});for(let j=0;j<3;j++)PNG.bitblt(frames[i+j*len],a,0,0,112,80,112*j,0)
fs.writeFileSync('/tmp/reel'+String(i).padStart(3,'0')+'.png',PNG.sync.write(a))}
