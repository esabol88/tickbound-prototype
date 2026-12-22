const {PNG}=require('pngjs'),fs=require('fs')
const read=p=>PNG.sync.read(fs.readFileSync(p)),write=(a,p)=>fs.writeFileSync(p,PNG.sync.write(a)),blank=(w=48,h=48)=>new PNG({width:w,height:h}),names='Spear-Watch Captain Beorn Osric Clan-Sword-Guard Wenna Hrefna Brand Halvar Garmund'.split(' ')
function groups(a,threshold=127){
 let w=a.width,h=a.height,used=new Uint8Array(w*h),all=[]
 for(let k=0;k<w*h;k++){
 if(used[k]||a.data[k*4+3]<=threshold)continue
 let q=[k],ps=[],l=w,r=0,t=h,b=0;used[k]=1
 while(q.length){let j=q.pop(),x=j%w,y=j/w|0;ps.push(j);l=Math.min(x,l);r=Math.max(x,r);t=Math.min(y,t);b=Math.max(y,b)
 for(let d of [-w-1,-w,-w+1,-1,1,w-1,w,w+1])if(!used[j+d]&&a.data[(j+d)*4+3]>threshold&&Math.abs((j+d)%w-x)<=1){used[j+d]=1;q.push(j+d)}
 }
 all.push({l,t,r,b,ps})
 }
 return all.sort((a,b)=>b.ps.length-a.ps.length)
}
const cut=(a,x,y,w=48,h=48)=>{let b=blank(w,h);PNG.bitblt(a,b,x,y,w,h,0,0);return b}
const put=(a,b,x,y)=>PNG.bitblt(b,a,0,0,b.width,b.height,x,y)
module.exports={read,write,blank,names,groups,cut,put}
if(require.main===module)for(let p of process.argv.slice(2)){let a=read(p);console.log(a.width,a.height,groups(a).filter(o=>o.ps.length>800).map(({l,t,r,b})=>[l,t,r,b].join(',')).join(' '))}
