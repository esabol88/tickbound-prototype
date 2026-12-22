const {PNG}=require('pngjs'),fs=require('fs'),assert=require('assert'),crypto=require('crypto')
const cast=[
// eyes, neck, toe intervals, free wrist interiors, lower edge of coat
['Wenna',[[26,29],[31,33]],23,[[16,24],[27,36]],[[15,19],[34,36]],41],
['Hrefna',[[25,28],[30,32]],22,[[16,24],[26,35]],[[15,19],null],41],
['Brand',[[25,28],[31,32]],23,[[15,23],[26,35]],[[15,19],[34,36]],41],
['Halvar',[[24,27],[29,31]],22,[[15,23],[25,35]],[[15,19],[33,35]],41],
['Garmund',[[23,25],[28,30]],23,[[14,22],[25,33]],[[14,17],null],42]]
const hash=a=>crypto.createHash('sha256').update(a).digest('hex')
for(const [i,[name,eyes,neck,feet,wrists,hem]] of cast.entries()){
 const src=fs.readFileSync('../04G-roster/'+name+'.png')
 assert(fs.readFileSync('stands.sha256','utf8').includes(hash(src)+'  '+name+'.png'))
 const a=PNG.sync.read(src),sheet=new PNG({width:768,height:144})
 const start=(x,y)=>4*(y*48+x),get=(x,y)=>a.data.readUInt32BE(start(x,y))
 for(let row=0;row<3;row++)for(let k=0;k<(row?8:16);k++){
 const f=new PNG({width:48,height:48});a.data.copy(f.data)
 const set=(x,y,c)=>f.data.writeUInt32BE(c,start(x,y))
 const lift=row===1?[0,1,2,1,0,-1,-2,-1][k]:0
 const nod=row===0?+(k>=4&&k<=9):row===1?+([1,2,5,6].includes(k)):+(k===3||k===4)
 // Replace the head above its collar, excluding arrow feathers and longbow.
 if(nod)for(let x=0;x<48;x++){
 let edge=neck
 if(i===1&&x<=16)edge=15+Math.max(0,x-11)
 if(i===1&&x>=35)edge=18
 if(i===0&&x<19)edge=20
 for(let y=1;y<=edge;y++)set(x,y,get(x,y-1))
 }
 if(row===0&&k===12){
 for(let [l,r] of eyes)for(let x=l;x<=r;x++){
 let line=i===2?17:17-+(x===r)
 for(let y=16;y<=18;y++)if(get(x,y)&255)set(x,y,y===line?0x301619ff:get(i===4?24:27,19))
 }}
 if(lift){
 const [l,r]=feet[+(lift<0)],h=Math.abs(lift)
 for(let x=l;x<r;x++)for(let y=43-h;y<=46;y++){
 // Keep shield, bow and cloak pixels attached.
 if((i===4&&x>=30&&y<=42)||(i===1&&x>=33&&y<=42))continue
 set(x,y,y+h<=46?get(x,y+h):0)
 }
 const hand=wrists[+(lift<0)]
 if(hand)for(let x=hand[0];x<hand[1];x++)for(let y=32;y<37;y++)if((get(x,y)&255)&&(get(x,y+1)&255))set(x,y,get(x,y+1))
 }
 // Sink into a planted guard. Upper body, belt and held gear travel together.
 const dip=row===2?[0,1,2,2,2,2,1,0][k]:0
 if(dip)for(let x=0;x<48;x++){
 let end=hem
 if(i===4&&x>=29)end=43
 if(i===1&&x>=33)end=43
 for(let y=end+dip;y>=dip;y--)set(x,y,f.data.readUInt32BE(start(x,y-dip)))
 }
 if(k===0||row===2&&k===7||row===0&&k===15)assert(a.data.equals(f.data))
 if(row===1)for(let y=25;y<=40;y++)for(let x=0;x<48;x++)if(!wrists.some(w=>w&&x>=w[0]&&x<w[1]&&y>=32&&y<37))assert.equal(f.data.readUInt32BE(start(x,y)),get(x,y))
 let s=new Set
 for(let p=0;p<2304;p++){let v=f.data[p*4+3];assert(v===0||v===255);if(v)s.add(p)}
 assert(Math.floor(Math.max(...s)/48)===46&&Math.min(...s)>=48)
 let q=[Math.min(...s)];while(q.length){let p=q.pop();if(s.delete(p))for(let j of [-49,-48,-47,-1,1,47,48,49])q.push(p+j)}
 if(s.size)throw Error([name,row,k,...s])
 PNG.bitblt(f,sheet,0,0,48,48,k*48,row*48)
 }
 const out=PNG.sync.write(sheet);fs.writeFileSync(name+'.png',out);console.log(hash(out),name)
}
