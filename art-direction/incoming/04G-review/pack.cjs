const fs=require('fs'),{read,cut,names}=require('../04G-directions/common.cjs'),assert=require('assert')
let defs={},data={},count=0
for(let id of ['directions','brace','hit','attack','collapse','rise','front']){
let base='../04G-'+id+'/',m=id==='front'?{rows:['idle','march','brace'],cell:[48,48],anchor:[24,47],used:[16,8,8],fps:8,braceFps:6}:JSON.parse(fs.readFileSync(base+'manifest.json'))
delete m.files;defs[id]=m
fs.mkdirSync('sprites/'+id,{recursive:true})
for(let [i,n] of names.entries()){
let path=(id==='front'?'../04G-motion'+(i<5?'':'-B')+'/':base+(id==='rise'?'rise/':'sheets/'))+n+'.png',a=read(path)
let [w,h]=m.cell||m.frame
assert.equal(a.height,h*m.rows.length);assert.equal(a.width,w*({directions:9,front:16,brace:8,hit:8}[id]||10))
for(let j=0;j<m.rows.length;j++)for(let k=0;k<(m.used?.[j]||a.width/w);k++){assert(cut(a,k*w,j*h,w,h).data.some((x,p)=>p%4===3&&x));count++}
let f='sprites/'+id+'/'+n+'.png';fs.copyFileSync(path,f);data[id+n]=fs.readFileSync(f).toString('base64')
}}
fs.writeFileSync('manifest.json',JSON.stringify({names,defs},null,2))
fs.writeFileSync('SCYLD-Review.html',fs.readFileSync('viewer.in','utf8').replace('/*PACK*/',JSON.stringify({names,defs,data})))
console.log(count)
