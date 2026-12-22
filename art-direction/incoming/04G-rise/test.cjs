const {names,read,cut,groups}=require('../04G-directions/common.cjs'),assert=require('assert')
for(let n of names)for(let r=0;r<2;r++){
 const get=(dir,k)=>cut(read(dir+'/'+n+'.png'),96*k,64*r,96,64)
 for(let dir of ['rise'])for(let k=0;k<10;k++){
 let a=get(dir,k),g=groups(a)
 assert(g.length===1&&g[0].b===62&&g[0].t>0&&g[0].l>0&&g[0].r<95,[n,r,dir,k].join())
 if(dir==='rise'&&[0,5,9].includes(k))assert(a.data.equals(get('../04G-collapse/sheets',9-k).data))
 }}
console.log('200 bounds and silhouette checks, 60 pose matches')
